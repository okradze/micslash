import AppKit
import Carbon.HIToolbox

#if canImport(Testing) && !MICSLASH_STANDALONE
    @testable import MicSlash
#endif

@MainActor
enum HotkeyTests {
    static func standard() throws {
        let shortcut = Shortcut.standard

        try check(shortcut.title, "⇧⌘M")
        try check(shortcut.code, UInt32(kVK_ANSI_M))
        try check(shortcut.modifiers, UInt32(cmdKey | shiftKey))
        try check(shortcut.flags, [.command, .shift])
        try check(shortcut.matches(press([.command, .shift, .capsLock])), true)
        try check(shortcut.matches(press([.control, .option])), false)
        try check(shortcut.matches(press([.command, .shift, .option])), false)
    }

    static func dispatch() throws {
        _ = NSApplication.shared
        var registrations: [EventHotKeyID] = []
        var cancellations = 0
        let hotkey = Hotkey { shortcut, id in
            guard shortcut == .standard else { return nil }

            registrations.append(id)
            return { cancellations += 1 }
        }
        defer { hotkey.stop() }
        let audio = TestAudio([input(1, false), input(2, false)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)
        defer { controller.stop() }
        hotkey.onPress = { _ in controller.toggle() }

        try check(hotkey.bind(.standard), true)
        try check(hotkey.bind(.standard), true)
        try check(registrations.count, 1)
        try check(hotkey.bind(Shortcut(code: 0, modifiers: UInt32(cmdKey), key: "A")), false)
        try check(hotkey.active, .standard)

        try send(registrations[0])

        try check(controller.state, .muted)

        hotkey.pauseForMenu()
        try send(registrations[0])

        try check(controller.state, .muted)
        try check(hotkey.rebind(.standard), true)
        try check(registrations.count, 2)

        try send(registrations[0])

        try check(controller.state, .muted)

        try send(registrations[1])

        try check(controller.state, .live)

        hotkey.stop()
        try send(registrations[1])

        try check(cancellations, 2)
        try check(audio.writes, [Write(1, true), Write(2, true), Write(1, false), Write(2, false)])
    }

    private static func press(_ flags: NSEvent.ModifierFlags) throws -> NSEvent {
        guard
            let event = NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0,
                context: nil, characters: "M", charactersIgnoringModifiers: "M", isARepeat: false,
                keyCode: UInt16(kVK_ANSI_M))
        else { throw CheckFailure(description: "Missing key event") }
        return event
    }

    private static func send(_ identifier: EventHotKeyID) throws {
        var event: EventRef?

        try check(
            CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed), 0, 0, &event), noErr)
        guard let event else { throw CheckFailure(description: "Missing hotkey event") }

        defer { ReleaseEvent(event) }
        var id = identifier

        try check(
            SetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                MemoryLayout<EventHotKeyID>.size, &id), noErr)
        SendEventToEventTarget(event, GetEventDispatcherTarget())
    }
}
