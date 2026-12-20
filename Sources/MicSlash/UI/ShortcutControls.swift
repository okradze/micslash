import AppKit

@MainActor
final class ShortcutControls: NSObject {
    private let preferences: Preferences
    private let hotkey: Hotkey

    private let shortcut = NSButton()
    private let hint = NSTextField(wrappingLabelWithString: "")

    private(set) var recording = false
    private var testing = false
    private var received = 0
    private let testButton = NSButton()

    var onChange: (() -> Void)?

    init(preferences: Preferences, hotkey: Hotkey) {
        self.preferences = preferences
        self.hotkey = hotkey
    }

    func add(to stack: NSStackView) {
        shortcut.bezelStyle = .rounded
        shortcut.target = self
        shortcut.action = #selector(record)
        shortcut.widthAnchor.constraint(greaterThanOrEqualToConstant: 88).isActive = true

        let resetButton = NSButton(title: "Reset", target: self, action: #selector(resetShortcut))
        let heading = NSTextField(labelWithString: "Mute shortcut")
        heading.font = .boldSystemFont(ofSize: 13)

        testButton.title = "Test"
        testButton.bezelStyle = .rounded
        testButton.target = self
        testButton.action = #selector(testShortcut)

        stack.addArrangedSubview(NSStackView(views: [heading, shortcut, resetButton, testButton]))

        hint.font = .systemFont(ofSize: 12)
        hint.textColor = .secondaryLabelColor
        hint.widthAnchor.constraint(equalToConstant: 370).isActive = true
        stack.addArrangedSubview(hint)
    }

    @objc private func testShortcut() {
        if testing {
            reset()
            return
        }

        reset()
        testing = true
        received = 0

        testButton.title = "Done"
        hint.stringValue = "Test mode. Press \(hotkey.active?.spokenTitle ?? ""). Audio stays unchanged."
    }

    func handleShortcut(_ source: Hotkey.Source) -> Bool {
        if recording {
            reset()
            return true
        }

        guard testing else { return false }

        received += 1
        hint.stringValue = "\(source.rawValue) shortcut received (\(received)). Audio unchanged."
        return true
    }

    @objc private func record() {
        if testing { reset() }

        if recording {
            reset()
            return
        }

        recording = true
        shortcut.title = "Press keys…"
        hint.stringValue = "Use Control or Command with a letter or number. Esc cancels."
    }

    func capture(_ event: NSEvent) {
        if event.keyCode == 53 {
            reset()
        } else if let value = Shortcut.parse(event) {
            save(value)
        } else {
            NSSound.beep()
        }
    }

    @objc private func resetShortcut() { save(.standard) }

    private func save(_ value: Shortcut) {
        let success = hotkey.bind(value)
        if success { preferences.shortcut = value }
        reset()

        if !success { hint.stringValue = "Shortcut unavailable. Choose a different combination." }

        onChange?()
    }

    func reset() {
        recording = false
        testing = false

        testButton.title = "Test"
        testButton.isEnabled = hotkey.active != nil

        shortcut.title = hotkey.active?.title ?? "Set shortcut"
        hint.stringValue =
            hotkey.active == nil
            ? "Shortcut unavailable. Choose a different combination."
            : "\(hotkey.active?.spokenTitle ?? ""). Click the shortcut to change it."
    }
}
