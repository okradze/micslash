import Foundation

@MainActor
final class MicrophoneController {
    private let backend: any AudioBackend

    private(set) var devices: [MicDevice] = []
    private(set) var state: MuteState = .unavailable
    private(set) var excluded: Set<String>
    private(set) var included: Set<String>

    private var managed: [MicDevice] = []
    private var pendingMute = Set<String>()
    private var mutedByApp = Set<String>()
    private var muteNewDevices = false
    private var observed = [String: UInt32]()
    private var running = false

    var onChange: (() -> Void)?

    init(backend: any AudioBackend, excluded: Set<String> = [], included: Set<String> = []) {
        self.backend = backend
        self.excluded = excluded
        self.included = included
    }

    func start(muteOnStartup: Bool) {
        guard !running else { return }

        running = true
        muteNewDevices = muteOnStartup

        backend.observe { [weak self] in self?.refresh() }
        refresh()
    }

    func stop() {
        running = false
        backend.stop()
        pendingMute.removeAll()
        observed.removeAll()
    }

    /// Unmutes the inputs this controller muted, so quitting never leaves them silenced.
    func restore() {
        guard running, readBack() else { return }

        for input in devices where mutedByApp.contains(input.uid) && input.muted == true {
            try? backend.setMuted(false, id: input.id)
        }

        mutedByApp.removeAll()
        readBack(forceNotification: true)
    }

    func isManaged(_ input: MicDevice) -> Bool {
        input.isVirtual ? included.contains(input.uid) : !excluded.contains(input.uid)
    }

    func setExcluded(_ uids: Set<String>) {
        guard uids != excluded else { return }

        excluded = uids
        refresh(forceNotification: true)
    }

    func setIncluded(_ uids: Set<String>) {
        guard uids != included else { return }

        included = uids
        refresh(forceNotification: true)
    }

    func setManaged(_ managed: Bool, for input: MicDevice) {
        if input.isVirtual {
            setIncluded(managed ? included.union([input.uid]) : included.subtracting([input.uid]))
        } else {
            setExcluded(managed ? excluded.subtracting([input.uid]) : excluded.union([input.uid]))
        }
    }

    var warning: String? {
        guard state == .partial else { return nil }

        if let live = managed.first(where: { $0.muted == false }) {
            return "Still live: " + live.name
        }

        if let unknown = managed.first(where: { $0.muted == nil }) {
            return "Cannot verify: " + unknown.name
        }

        return nil
    }

    var canToggle: Bool { managed.contains { $0.muted != nil } }

    var willUnmute: Bool {
        return managed.contains { $0.muted == true }
            && !managed.contains { $0.muted == false && !pendingMute.contains($0.uid) }
    }

    func toggle(retryMute: Bool = false) {
        guard running else { return }

        let allowUnmute = !retryMute && willUnmute
        refresh()

        guard running, canToggle else { return }

        muteNewDevices = !(allowUnmute && willUnmute)
        if !muteNewDevices { pendingMute.removeAll() }

        apply(muteNewDevices, to: managed)
        readBack(forceNotification: true)
    }

    func refresh(forceNotification: Bool = false) {
        guard running, readBack(forceNotification: forceNotification) else { return }
        // A change callback can stop the controller.
        guard running else { return }

        let connected = managed.filter { observed[$0.uid] != $0.id && $0.muted != nil }

        observed.removeAll(keepingCapacity: true)
        for input in managed where input.muted != nil { observed[input.uid] = input.id }

        if muteNewDevices && !connected.isEmpty {
            apply(true, to: connected)
            readBack(forceNotification: true)
        }

        if willUnmute { muteNewDevices = true }
        if canToggle && !managed.contains(where: { $0.muted == true }) { muteNewDevices = false }
    }

    private func apply(_ muted: Bool, to inputs: [MicDevice]) {
        for input in inputs where input.muted != nil && input.muted != muted {
            if muted { pendingMute.insert(input.uid) }

            do {
                try backend.setMuted(muted, id: input.id)
                if muted { mutedByApp.insert(input.uid) } else { mutedByApp.remove(input.uid) }
            } catch {}
        }
    }

    @discardableResult
    private func readBack(forceNotification: Bool = false) -> Bool {
        let oldDevices = devices
        let oldState = state

        defer {
            if forceNotification || oldState != state || oldDevices != devices { onChange?() }
        }

        do {
            // Teams shares computer audio through this loopback device.
            devices = try backend.snapshot().filter { $0.uid != "MSLoopbackDriverDevice_UID" }
        } catch {
            devices = []
            managed = []
            state = .unavailable
            return false
        }

        managed = devices.filter { isManaged($0) }

        // Keep ignored writes distinct from inputs that became live later.
        if !pendingMute.isEmpty {
            pendingMute.formIntersection(managed.compactMap { $0.muted == false ? $0.uid : nil })
        }

        // An input unmuted elsewhere is no longer ours to restore. Pending writes may still land.
        mutedByApp.subtract(
            devices.compactMap { $0.muted == false && !pendingMute.contains($0.uid) ? $0.uid : nil })

        if managed.isEmpty {
            state = .unavailable
        } else if managed.allSatisfy({ $0.muted == true }) {
            state = .muted
        } else if managed.allSatisfy({ $0.muted == false }) {
            state = .live
        } else {
            state = .partial
        }
        return true
    }
}
