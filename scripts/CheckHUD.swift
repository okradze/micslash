import AppKit

@main
@MainActor
enum CheckHUD {
    static func main() {
        // Line buffering keeps progress in CI logs when a hung job is killed.
        setvbuf(stdout, nil, _IOLBF, 0)
        _ = NSApplication.shared
        print("Checking HUD")
        let area = NSRect(x: 100, y: 80, width: 1440, height: 880)
        let states: [MuteState] = [.live, .muted, .partial, .unavailable]
        var hud: HUD? = HUD()
        let original = hud?.layout(.live, in: area)
        guard let alpha = original?.layer?.backgroundColor?.alpha else { fatalError("Missing background") }
        if NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency {
            precondition(alpha == 1)
        } else {
            precondition(abs(alpha - 0.84) < 0.001)
        }
        precondition(original?.layer?.cornerRadius == 17)
        for index in 0..<10_000 {
            autoreleasepool {
                let state = states[index % states.count]
                guard let view = hud?.layout(state, in: area), let panel = view.window else {
                    fatalError("Missing HUD")
                }
                precondition(view === original)
                precondition(!panel.canBecomeKey && panel.ignoresMouseEvents)
                precondition(abs(panel.frame.midX - area.midX) <= 1)
                precondition(abs(panel.frame.midY - area.minY - area.height * 0.2) <= 1)
                precondition(panel.frame.width == 173 && panel.frame.height == 173 && !panel.isOpaque)
                precondition(view.subviews.count == 1)
                guard let icon = view.subviews.first as? NSImageView else { fatalError("Missing icon") }
                precondition(icon.image?.isTemplate == true && icon.contentTintColor != nil)
                precondition(icon.frame == view.bounds.insetBy(dx: 43, dy: 43))
                precondition(icon.imageScaling == .scaleProportionallyUpOrDown)
                precondition(panel.animationBehavior == .none && view.layer?.animationKeys() == nil)
                precondition(icon.accessibilityLabel() == state.microphoneStatus)
            }
            if index.isMultiple(of: 100) {
                CATransaction.flush()
                RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.002))
            }
            if [999, 4999, 9999].contains(index) {
                print("Layouts: \(index + 1), physical footprint: \(footprint()) bytes")
            }
        }
        let released = { [weak hud] in hud == nil }
        hud?.hide()
        hud = nil
        precondition(released())
        print("PASS offscreen HUD")

        checkSettings()
    }

    private static func checkSettings() {
        let audio = TestAudio([input(1, false), input(2, false), input(3, false)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)
        defer { controller.stop() }

        print("Checking Settings")
        let preferences = Preferences(store: UserDefaults(suiteName: "MicSlash.Test")!)
        var window: SettingsWindow? = autoreleasepool {
            SettingsWindow(preferences: preferences, hotkey: Hotkey(), microphone: controller)
        }
        autoreleasepool { checkWelcome(window) }

        let released = { [weak window] in window == nil }
        var firstRow: ObjectIdentifier?

        for index in 1...5_000 {
            autoreleasepool {
                let mute = index.isMultiple(of: 2)
                audio.publish([input(1, mute), input(2, mute), input(3, mute)])
                window?.refreshInputs(force: true)
                window?.contentView?.layoutSubtreeIfNeeded()

                guard let row = window?.contentView?.viewWithIdentifier("uid-1") else {
                    fatalError("Missing microphone row")
                }

                if firstRow == nil { firstRow = ObjectIdentifier(row) }
                precondition(firstRow == ObjectIdentifier(row))
                precondition(row.detail == (mute ? "Muted" : "Live") && row.toggle.state == .on)
            }

            if index.isMultiple(of: 100) {
                RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.001))
            }

            if [100, 1_000, 5_000].contains(index) {
                print("Settings updates: \(index), physical footprint: \(footprint()) bytes")
            }
        }

        autoreleasepool {
            audio.publish([])
            window?.refreshInputs(force: true)
            precondition(window?.contentView?.viewWithIdentifier("uid-1") == nil)
            window?.close()
            window = nil
        }

        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
        precondition(released())
        print("PASS offscreen Settings")
    }

    private static func checkWelcome(_ window: SettingsWindow?) {
        guard let window else { fatalError("Missing Settings") }

        print("Checking Settings welcome")

        window.showWelcome(false)
        let plain = window.frame.height
        precondition(!window.showsWelcome)

        window.showWelcome(true)
        precondition(window.showsWelcome && window.frame.height > plain)

        window.showWelcome(false)
        precondition(!window.showsWelcome && window.frame.height == plain)
        print("PASS Settings welcome")
    }

    private static func footprint() -> UInt64 {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: info) / MemoryLayout<integer_t>.stride)
        let capacity = Int(count)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: capacity) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return result == KERN_SUCCESS ? info.phys_footprint : 0
    }
}

extension NSView {
    fileprivate func viewWithIdentifier(_ uid: String) -> MicrophoneRow? {
        if let row = self as? MicrophoneRow, row.identifier?.rawValue == uid { return row }

        for child in subviews {
            if let row = child.viewWithIdentifier(uid) { return row }
        }

        return nil
    }
}
