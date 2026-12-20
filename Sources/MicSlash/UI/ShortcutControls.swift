import AppKit

@MainActor
final class ShortcutControls: NSObject {
    private let preferences: Preferences
    private let hotkey: Hotkey

    private let shortcut = NSButton()
    private let hintLabel = NSTextField(labelWithString: "")

    private(set) var recording = false
    private var testing = false
    private var received = 0
    private let testButton = NSButton()

    var onChange: (() -> Void)?

    init(preferences: Preferences, hotkey: Hotkey) {
        self.preferences = preferences
        self.hotkey = hotkey
    }

    /// A shortcut row with a one-line hint below, so changing hints never resizes it.
    func makeRow() -> NSView {
        hintLabel.font = .systemFont(ofSize: 11)
        hintLabel.textColor = .secondaryLabelColor
        hintLabel.lineBreakMode = .byTruncatingTail
        hintLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        hintLabel.translatesAutoresizingMaskIntoConstraints = false

        let row = SettingsRow(title: "Keyboard shortcut", accessory: makeAccessory())
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(row)
        container.addSubview(hintLabel)

        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            row.topAnchor.constraint(equalTo: container.topAnchor, constant: 2),
            hintLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            hintLabel.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -12),
            hintLabel.topAnchor.constraint(equalTo: row.bottomAnchor, constant: -6),
            hintLabel.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -10),
        ])

        return container
    }

    private func makeAccessory() -> NSView {
        shortcut.bezelStyle = .rounded
        shortcut.target = self
        shortcut.action = #selector(record)
        shortcut.widthAnchor.constraint(greaterThanOrEqualToConstant: 84).isActive = true

        let resetButton = NSButton(
            image: NSImage(systemSymbolName: "arrow.counterclockwise", accessibilityDescription: "Reset")
                ?? NSImage(),
            target: self, action: #selector(resetShortcut))
        resetButton.bezelStyle = .inline
        resetButton.isBordered = false
        resetButton.toolTip = "Reset to \(Shortcut.standard.title)"

        testButton.title = "Test"
        testButton.bezelStyle = .rounded
        testButton.target = self
        testButton.action = #selector(testShortcut)

        let stack = NSStackView(views: [shortcut, resetButton, testButton])
        stack.spacing = 6
        return stack
    }

    private var hint: String {
        get { hintLabel.stringValue }
        set {
            hintLabel.stringValue = newValue
            hintLabel.toolTip = newValue
        }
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
        hint = "Test mode. Press \(hotkey.active?.spokenTitle ?? ""). Audio stays unchanged."
    }

    func handleShortcut(_ source: Hotkey.Source) -> Bool {
        if recording {
            reset()
            return true
        }

        guard testing else { return false }

        received += 1
        hint = "\(source.rawValue) shortcut received (\(received)). Audio unchanged."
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
        hint = "Use Control or Command with a letter or number. Esc cancels."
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

        if !success { hint = "Shortcut unavailable. Choose a different combination." }

        onChange?()
    }

    func reset() {
        recording = false
        testing = false

        testButton.title = "Test"
        testButton.isEnabled = hotkey.active != nil

        shortcut.title = hotkey.active?.title ?? "Set shortcut"
        hint =
            hotkey.active == nil
            ? "Shortcut unavailable. Choose a different combination."
            : "\(hotkey.active?.spokenTitle ?? ""). Click the shortcut to change it."
    }
}
