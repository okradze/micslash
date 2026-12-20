import AppKit
import ServiceManagement

@MainActor
final class SettingsWindow: NSWindow, NSWindowDelegate {
    private let preferences: Preferences
    private let shortcuts: ShortcutControls
    private let microphone: MicrophoneController

    private let login = NSButton(checkboxWithTitle: "Launch at login", target: nil, action: nil)
    private let microphones = MicrophoneList()

    var onClose: (() -> Void)?

    init(preferences: Preferences, hotkey: Hotkey, microphone: MicrophoneController) {
        self.preferences = preferences
        shortcuts = ShortcutControls(preferences: preferences, hotkey: hotkey)
        self.microphone = microphone

        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 424, height: 432),
            styleMask: [.titled, .closable], backing: .buffered, defer: false)

        isReleasedWhenClosed = false
        title = "MicSlash Settings"
        delegate = self

        shortcuts.onChange = { [weak microphone] in microphone?.onChange?() }
        configure()
        center()
    }

    func present() {
        shortcuts.reset()
        refreshInputs(force: true)

        NSApp.activate(ignoringOtherApps: true)
        makeKeyAndOrderFront(nil)
    }

    private func configure() {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false

        guard let contentView else { return }

        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
        ])

        shortcuts.add(to: stack)
        addPreferences(to: stack)
        addMicrophones(to: stack)
    }

    private func addPreferences(to stack: NSStackView) {
        login.target = self
        login.action = #selector(toggleLogin)

        stack.addArrangedSubview(login)
        stack.addArrangedSubview(
            option("Mute on startup", preferences.muteOnStartup, #selector(startupChanged)))
        stack.addArrangedSubview(
            option("Show on-screen status", preferences.showHUD, #selector(displayChanged)))
        stack.addArrangedSubview(option("Play sound on toggle", preferences.sound, #selector(soundChanged)))
    }

    private func addMicrophones(to stack: NSStackView) {
        let separator = NSBox()
        separator.boxType = .separator
        separator.widthAnchor.constraint(equalToConstant: 376).isActive = true
        stack.addArrangedSubview(separator)

        let title = NSTextField(labelWithString: "Microphones")
        title.font = .boldSystemFont(ofSize: 13)
        stack.addArrangedSubview(title)

        let note = NSTextField(
            wrappingLabelWithString:
                "MicSlash controls checked inputs across apps. Check each device’s status below."
        )
        note.font = .systemFont(ofSize: 12)
        note.textColor = .secondaryLabelColor
        note.widthAnchor.constraint(equalToConstant: 374).isActive = true
        stack.addArrangedSubview(note)

        microphones.onSelection = { [weak self] input, enabled in
            guard let self else { return }

            microphone.setManaged(enabled, for: input)
            preferences.excluded = microphone.excluded
            preferences.includedVirtual = microphone.included
        }

        stack.addArrangedSubview(microphones)
    }

    private func option(_ name: String, _ checked: Bool, _ action: Selector) -> NSButton {
        let button = NSButton(checkboxWithTitle: name, target: self, action: action)
        button.state = checked ? .on : .off
        return button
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

    @objc private func startupChanged(_ sender: NSButton) { preferences.muteOnStartup = sender.state == .on }
    @objc private func soundChanged(_ sender: NSButton) { preferences.sound = sender.state == .on }
    @objc private func displayChanged(_ sender: NSButton) {
        preferences.showHUD = sender.state == .on
    }
}
