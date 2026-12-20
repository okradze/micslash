import AppKit
import ServiceManagement

@MainActor
final class SettingsWindow: NSWindow, NSWindowDelegate {
    private let preferences: Preferences
    private let shortcuts: ShortcutControls
    private let microphone: MicrophoneController

    private lazy var login = SettingsForm.toggle(false, target: self, action: #selector(toggleLogin))
    private let microphones = MicrophoneList()
    private let hotkey: Hotkey
    private let welcomeDetail = NSTextField(wrappingLabelWithString: "")
    private let stack = NSStackView()
    private var welcome: NSView?

    var onClose: (() -> Void)?

    init(preferences: Preferences, hotkey: Hotkey, microphone: MicrophoneController) {
        self.preferences = preferences
        shortcuts = ShortcutControls(preferences: preferences, hotkey: hotkey)
        self.hotkey = hotkey
        self.microphone = microphone

        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 480),
            styleMask: [.titled, .closable], backing: .buffered, defer: false)

        isReleasedWhenClosed = false
        title = "MicSlash Settings"
        delegate = self

        shortcuts.onChange = { [weak microphone] in microphone?.onChange?() }
        configure()
        center()
    }

    var showsWelcome: Bool { welcome?.isHidden == false }

    func present(welcome: Bool = false) {
        shortcuts.reset()
        refreshInputs(force: true)
        showWelcome(welcome)

        NSApp.activate(ignoringOtherApps: true)
        makeKeyAndOrderFront(nil)
    }

    private func configure() {
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 18
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 22, right: 20)
        stack.translatesAutoresizingMaskIntoConstraints = false

        guard let contentView else { return }

        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            stack.topAnchor.constraint(equalTo: contentView.topAnchor),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            stack.widthAnchor.constraint(equalToConstant: 460),
        ])

        let sections: [NSView] = [
            SettingsGroup([shortcuts.makeRow(), SettingsRow(title: "Launch at login", accessory: login)]),
            SettingsForm.header("Feedback"),
            SettingsGroup([
                row(
                    "Show on screen", "Briefly show a microphone icon when you mute or unmute.",
                    preferences.showHUD,
                    #selector(displayChanged)),
                row(
                    "Play sound", "Play a sound when you mute or unmute.", preferences.sound,
                    #selector(soundChanged)),
            ]),
            SettingsForm.header("Microphones", note: "Turn off a microphone to leave it live in every app."),
            microphones,
        ]

        for (index, view) in sections.enumerated() {
            stack.addArrangedSubview(view)
            view.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -40).isActive = true

            // Keep each header close to its group.
            if index == 1 || index == 3 { stack.setCustomSpacing(8, after: view) }
        }

        microphones.onSelection = { [weak self] input, enabled in
            guard let self else { return }

            microphone.setManaged(enabled, for: input)
            preferences.excluded = microphone.excluded
        }

        microphones.onRebuild = { [weak self] in self?.fitContent() }
        microphones.update(microphone)
    }

    func showWelcome(_ show: Bool) {
        if show {
            let shortcut = hotkey.active?.title ?? "your shortcut"
            welcomeDetail.stringValue =
                "Press \(shortcut) to mute or unmute in any app, or click the microphone at the top of your screen."
        }

        if show && welcome == nil {
            let banner = makeWelcome()
            stack.insertArrangedSubview(banner, at: 0)
            banner.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -40).isActive = true
            welcome = banner
        }

        welcome?.isHidden = !show
        fitContent()
    }

    private func makeWelcome() -> NSView {
        // Read the bundled icon directly. Asking the system for one can hang without a GPU.
        let icon = NSImageView(
            image: Bundle.main.image(forResource: "AppIcon") ?? StatusIcon.hud(.live) ?? NSImage())
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.contentTintColor = .controlAccentColor
        icon.widthAnchor.constraint(equalToConstant: 44).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 44).isActive = true

        let title = NSTextField(labelWithString: "MicSlash is running in your menu bar")
        title.font = .boldSystemFont(ofSize: 13)

        welcomeDetail.font = .systemFont(ofSize: 12)
        welcomeDetail.textColor = .secondaryLabelColor
        welcomeDetail.preferredMaxLayoutWidth = 320

        let text = NSStackView(views: [title, welcomeDetail])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = 3

        let row = NSStackView(views: [icon, text])
        row.alignment = .centerY
        row.spacing = 12
        row.edgeInsets = NSEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)

        return SettingsGroup([row])
    }

    private func row(_ title: String, _ detail: String, _ on: Bool, _ action: Selector) -> SettingsRow {
        SettingsRow(
            title: title, detail: detail, accessory: SettingsForm.toggle(on, target: self, action: action))
    }

    private func fitContent() {
        guard let contentView else { return }

        contentView.layoutSubtreeIfNeeded()
        let size = contentView.fittingSize
        var frame = frameRect(forContentRect: NSRect(origin: .zero, size: size))

        frame.origin = NSPoint(x: self.frame.minX, y: self.frame.maxY - frame.height)
        setFrame(frame, display: isVisible)
    }

    func refreshInputs(force: Bool = false) {
        guard force || isVisible else { return }

        microphones.update(microphone)
    }

    func handleShortcut(_ source: Hotkey.Source) -> Bool {
        shortcuts.handleShortcut(source)
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown {
            if shortcuts.recording {
                shortcuts.capture(event)
                return
            }

            let modifiers = event.modifierFlags.intersection([.control, .option, .shift, .command])

            if modifiers == .command && event.charactersIgnoringModifiers == "q" {
                NSApp.terminate(nil)
                return
            }
        }

        super.sendEvent(event)
    }

    func windowDidResignKey(_ notification: Notification) {
        if shortcuts.recording { shortcuts.reset() }
    }

    func windowWillClose(_ notification: Notification) {
        shortcuts.reset()
        onClose?()
    }

    func windowDidBecomeKey(_ notification: Notification) { refreshLogin() }

    private func refreshLogin() {
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp

        do {
            if login.state == .off {
                try service.unregister()
            } else if service.status != .requiresApproval {
                try service.register()
            }

            if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch {
            NSAlert(error: error).beginSheetModal(for: self)
        }

        refreshLogin()
    }

    @objc private func soundChanged(_ sender: NSSwitch) { preferences.sound = sender.state == .on }

    @objc private func displayChanged(_ sender: NSSwitch) { preferences.showHUD = sender.state == .on }
}
