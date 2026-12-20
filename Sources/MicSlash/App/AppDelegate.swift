import AppKit

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()

        application.delegate = delegate
        application.setActivationPolicy(.accessory)

        withExtendedLifetime(delegate) { application.run() }
    }

    private let preferences = Preferences()
    private let hotkey = Hotkey()
    private lazy var microphone = MicrophoneController(
        backend: CoreAudioBackend(), excluded: preferences.excluded)

    private var settingsWindow: SettingsWindow?
    private var hud: HUD?

    private lazy var menu = StatusMenu(
        hotkey: hotkey,
        toggle: { [weak self] retry in self?.toggle(source: .menu, retryMute: retry) },
        settings: { [weak self] in self?.openSettings() },
        quit: { NSApp.terminate(nil) })

    func applicationDidFinishLaunching(_ notification: Notification) {
        hotkey.onPress = { [weak self] source in self?.toggle(source: source) }
        let registered = hotkey.bind(preferences.shortcut)

        microphone.onChange = { [weak self] in self?.refreshUI() }
        microphone.start(muteOnStartup: preferences.wasMuted)
        refreshUI()

        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(wokeUp), name: NSWorkspace.didWakeNotification, object: nil)

        // Menu bar apps show no window, so first launch points new users at the menu bar.
        let firstLaunch = !preferences.hasLaunched
        preferences.hasLaunched = true

        if !registered || firstLaunch { openSettings(welcome: firstLaunch) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        hotkey.stop()

        // Saved before restore, which unmutes but shouldn't change what the next launch does.
        preferences.wasMuted = microphone.isMuting
        microphone.restore()
        microphone.stop()
        hud?.hide()
    }

    @objc private func wokeUp() {
        microphone.refresh()

        if !hotkey.rebind(preferences.shortcut) { openSettings() }
        refreshUI()
    }

    private func refreshUI() {
        menu.update(
            microphone.state,
            willUnmute: microphone.willUnmute, canToggle: microphone.canToggle, warning: microphone.warning)

        settingsWindow?.refreshInputs()
        hud?.updateIfVisible(microphone.state, warning: microphone.warning)
    }

    private func toggle(source: Hotkey.Source, retryMute: Bool = false) {
        if settingsWindow?.handleShortcut(source) == true { return }

        microphone.toggle(retryMute: retryMute)
        preferences.wasMuted = microphone.isMuting

        if preferences.showHUD {
            if hud == nil { hud = HUD() }
            hud?.show(microphone.state, warning: microphone.warning)
        }

        if preferences.sound, let sound = NSSound(named: microphone.isMuting ? "Pop" : "Tink") {
            // A named sound is shared, and play() does nothing while it's still playing.
            sound.stop()
            sound.play()
        }
    }

    private func openSettings(welcome: Bool = false) {
        microphone.refresh()

        if settingsWindow == nil {
            let window = SettingsWindow(preferences: preferences, hotkey: hotkey, microphone: microphone)
            window.onClose = { [weak self] in self?.settingsWindow = nil }
            settingsWindow = window
        }

        settingsWindow?.present(welcome: welcome)
    }
}
