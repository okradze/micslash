import AppKit

extension MuteState {
    var microphoneStatus: String {
        switch self {
        case .live: "Microphone live"
        case .muted: "Microphone muted"
        case .partial: "Some microphones may be live"
        case .unavailable: "Microphone unavailable"
        }
    }
}

@MainActor
final class StatusMenu: NSObject, NSMenuDelegate {
    private let hotkey: Hotkey
    private let item = NSStatusBar.system.statusItem(withLength: 18)
    private var renderedState: MuteState?

    private let status = NSMenuItem()
    private let toggleItem = NSMenuItem()
    private let retry = NSMenuItem()

    private let toggle: (Bool) -> Void
    private let settings: () -> Void
    private let quit: () -> Void

    init(
        hotkey: Hotkey, toggle: @escaping (Bool) -> Void, settings: @escaping () -> Void,
        quit: @escaping () -> Void
    ) {
        self.hotkey = hotkey
        self.toggle = toggle
        self.settings = settings
        self.quit = quit
        super.init()

        item.autosaveName = "MicSlash"
        item.button?.imageScaling = .scaleNone

        let menu = NSMenu(title: "MicSlash")
        menu.delegate = self
        menu.autoenablesItems = false

        status.isEnabled = false
        menu.addItem(status)

        toggleItem.target = self
        toggleItem.action = #selector(toggleMicrophone)
        menu.addItem(toggleItem)

        retry.title = "Retry Mute All"
        retry.target = self
        retry.action = #selector(retryMute)
        menu.addItem(retry)
        menu.addItem(.separator())

        let preferences = menu.addItem(
            withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        preferences.target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit MicSlash", action: #selector(quitApp), keyEquivalent: "q").target = self

        item.menu = menu

        item.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        update(.unavailable)
    }

    func update(
        _ state: MuteState, willUnmute: Bool = false, canToggle: Bool = false,
        warning: String? = nil
    ) {
        status.title = warning ?? state.microphoneStatus
        status.isHidden = warning == nil

        toggleItem.title = "Mute Microphone"
        toggleItem.state = willUnmute ? (state == .muted ? .on : .mixed) : .off
        toggleItem.isEnabled = canToggle
        retry.isHidden = state != .partial || !willUnmute

        toggleItem.keyEquivalent = hotkey.active?.key.lowercased() ?? ""
        toggleItem.keyEquivalentModifierMask = hotkey.active?.flags ?? []

        guard let button = item.button else { return }

        if renderedState != state {
            button.image = StatusIcon.menuBar(state)
            renderedState = state
        }

        button.toolTip = "MicSlash: \(status.title)"
        button.setAccessibilityLabel(button.toolTip)
    }

    func menuWillOpen(_ menu: NSMenu) {
        // AppKit tracks the menu in a separate run loop.
        hotkey.pauseForMenu()
    }

    func menuDidClose(_ menu: NSMenu) {
        if let shortcut = hotkey.active, !hotkey.rebind(shortcut) {
            toggleItem.keyEquivalent = ""
            settings()
        }
    }

    @objc private func toggleMicrophone() { toggle(false) }
    @objc private func retryMute() { toggle(true) }
    @objc private func openSettings() { settings() }
    @objc private func quitApp() { quit() }
}
