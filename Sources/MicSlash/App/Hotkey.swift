import AppKit
import Carbon.HIToolbox

struct Shortcut: Codable, Equatable {
    let code: UInt32
    let modifiers: UInt32
    let key: String

    static let standard = Shortcut(
        code: UInt32(kVK_ANSI_M), modifiers: UInt32(cmdKey | shiftKey), key: "M")

    private static let modifiersList: [(Int, NSEvent.ModifierFlags, String, String)] = [
        (controlKey, .control, "⌃", "Control"),
        (optionKey, .option, "⌥", "Option"),
        (shiftKey, .shift, "⇧", "Shift"),
        (cmdKey, .command, "⌘", "Command"),
    ]

    private var parts: [(Int, NSEvent.ModifierFlags, String, String)] {
        Self.modifiersList.filter { modifiers & UInt32($0.0) != 0 }
    }

    var title: String { parts.map(\.2).joined() + key }

    var spokenTitle: String { (parts.map(\.3) + [key]).joined(separator: " + ") }

    var flags: NSEvent.ModifierFlags { parts.reduce([]) { $0.union($1.1) } }

    func matches(_ event: NSEvent) -> Bool {
        event.type == .keyDown && UInt32(event.keyCode) == code
            && event.modifierFlags.intersection([.control, .option, .shift, .command]) == flags
    }

    static func parse(_ event: NSEvent) -> Self? {
        let flags = event.modifierFlags
        guard flags.contains(.control) || flags.contains(.command),
            let key = event.characters(byApplyingModifiers: [])?.uppercased(),
            key.count == 1, key.rangeOfCharacter(from: .alphanumerics) != nil
        else { return nil }

        let bits = modifiersList.reduce(0) { flags.contains($1.1) ? $0 | $1.0 : $0 }
        return Shortcut(code: UInt32(event.keyCode), modifiers: UInt32(bits), key: key)
    }
}

@MainActor
final class Hotkey {
    enum Source: String {
        case global = "Global"
        case local = "Settings"
        case menu = "Menu"
    }

    private static let signature: OSType = 0x4D534C48
    typealias Register = @MainActor (Shortcut, EventHotKeyID) -> (() -> Void)?

    private let register: Register
    private var unregister: (() -> Void)?
    private var handler: EventHandlerRef?
    private var monitor: Any?
    private var serial: UInt32 = 0
    private(set) var active: Shortcut?

    var onPress: ((Source) -> Void)?

    init(register: @escaping Register = Hotkey.registerGlobal) {
        self.register = register
    }

    private static func registerGlobal(_ shortcut: Shortcut, id: EventHotKeyID) -> (() -> Void)? {
        var ref: EventHotKeyRef?
        guard
            RegisterEventHotKey(
                shortcut.code, shortcut.modifiers, id, GetEventDispatcherTarget(),
                OptionBits(kEventHotKeyExclusive), &ref) == noErr, let ref
        else { return nil }

        return { UnregisterEventHotKey(ref) }
    }

    func bind(_ shortcut: Shortcut) -> Bool {
        if shortcut == active, unregister != nil { return true }
        guard handler != nil || installHandler() else { return false }

        let id = EventHotKeyID(signature: Self.signature, id: serial &+ 1)
        guard let cancel = register(shortcut, id) else { return false }

        unregister?()
        unregister = cancel
        serial = id.id
        active = shortcut
        return true
    }

    private func installHandler() -> Bool {
        var pressed = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))

        let status = InstallEventHandler(
            GetEventDispatcherTarget(),
            { _, event, context in
                guard let context, let event else { return OSStatus(eventNotHandledErr) }

                return MainActor.assumeIsolated {
                    let hotkey = Unmanaged<Hotkey>.fromOpaque(context).takeUnretainedValue()
                    return hotkey.receive(event) ? noErr : OSStatus(eventNotHandledErr)
                }
            }, 1, &pressed, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard status == noErr else { return false }

        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .systemDefined]) {
            [weak self] event in
            guard let self else { return event }

            return self.handleLocal(event) ? nil : event
        }
        return true
    }

    private func receive(_ event: EventRef) -> Bool {
        var id = EventHotKeyID()
        guard unregister != nil,
            GetEventClass(event) == OSType(kEventClassKeyboard),
            GetEventKind(event) == UInt32(kEventHotKeyPressed),
            GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                nil, MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr,
            id.signature == Self.signature, id.id == serial
        else { return false }

        onPress?(.global)
        return true
    }

    private func handleLocal(_ event: NSEvent) -> Bool {
        if event.type == .systemDefined, let ref = event.eventRef {
            return receive(EventRef(ref))
        }

        guard unregister != nil, active?.matches(event) == true else { return false }

        if !event.isARepeat { onPress?(.local) }
        return true
    }

    func pauseForMenu() {
        unregister?()
        unregister = nil
    }

    func rebind(_ shortcut: Shortcut) -> Bool {
        pauseForMenu()
        active = nil
        return bind(shortcut)
    }

    func stop() {
        pauseForMenu()
        if let handler { RemoveEventHandler(handler) }
        if let monitor { NSEvent.removeMonitor(monitor) }

        monitor = nil
        handler = nil
        active = nil
    }
}
