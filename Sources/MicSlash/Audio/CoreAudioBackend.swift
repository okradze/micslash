import CoreAudio
import Foundation

@MainActor
final class CoreAudioBackend: AudioBackend {
    private let system = AudioObjectID(kAudioObjectSystemObject)
    private var listeners: [Property: Listener] = [:]
    private var changed: (@MainActor () -> Void)?
    private let store: UserDefaults

    init(store: UserDefaults = .standard) {
        self.store = store
    }

    func snapshot() throws -> [MicDevice] {
        let defaultInput = Property(system, kAudioHardwarePropertyDefaultInputDevice).word

        return try inputs().map { input in
            let id = input.id
            let transport = Property(id, kAudioDevicePropertyTransportType).word

            return MicDevice(
                id: id,
                uid: uid(id),
                name: Property(id, kAudioObjectPropertyName).string ?? "Input \(id)",
                muted: input.isMuted,
                isVirtual: id != defaultInput
                    && (transport == kAudioDeviceTransportTypeVirtual
                        || transport == kAudioDeviceTransportTypeAggregate)
            )
        }
    }

    func setMuted(_ muted: Bool, id: UInt32) throws {
        guard let input = try Input(id) else { throw AudioError.unsupported }

        // HAL writes can complete asynchronously. Snapshots always read the hardware.
        if let controls = input.controls() {
            for control in controls where control.muted != muted {
                try control.property.writeMute(muted)
            }
        } else if let levels = input.levels() {
            try setLevels(levels, muted: muted, key: "inputVolume." + uid(id))
        } else {
            throw AudioError.unsupported
        }
    }

    /// Silences inputs without a mute switch by zeroing their gain, then restores the saved gain.
    private func setLevels(_ levels: [(property: Property, volume: Float32)], muted: Bool, key: String) throws
    {
        if muted, let loudest = levels.map(\.volume).max(), loudest > 0 {
            store.set(loudest, forKey: key)
        }

        let target: Float32 = muted ? 0 : max(0.05, min(1, store.object(forKey: key) as? Float ?? 0.75))

        for level in levels where level.volume != target {
            try level.property.writeVolume(target)
        }

        if !muted { store.removeObject(forKey: key) }
    }

    private func uid(_ id: AudioObjectID) -> String {
        Property(id, kAudioDevicePropertyDeviceUID).string ?? "coreaudio-\(id)"
    }

    func observe(_ changed: @escaping @MainActor () -> Void) {
        stop()
        self.changed = changed

        for selector in [
            kAudioHardwarePropertyDevices, kAudioHardwarePropertyDefaultInputDevice,
            kAudioHardwarePropertyDefaultOutputDevice, kAudioHardwarePropertyDefaultSystemOutputDevice,
            kAudioHardwarePropertyServiceRestarted,
        ] {
            listen(Property(system, selector))
        }
    }

    func stop() {
        changed = nil
        listeners.removeAll()
    }

    private func listen(_ property: Property) {
        guard listeners[property] == nil else { return }

        listeners[property] = Listener(property) { [weak self] in
            guard let self, let changed = self.changed else { return }

            if property.selector == kAudioHardwarePropertyServiceRestarted {
                self.observe(changed)
            }

            // The controller takes a fresh snapshot and reconciles listeners.
            changed()
        }
    }

    private func inputs() throws -> [Input] {
        do {
            return try enumerateInputs()
        } catch AudioError.status(let status)
            where status == kAudioHardwareBadPropertySizeError || status == kAudioHardwareBadObjectError
            || status == kAudioHardwareBadDeviceError
        {
            // The device list can change between the size and data reads.
            return try enumerateInputs()
        }
    }

    private func enumerateInputs() throws -> [Input] {
        let ids = try Property(system, kAudioHardwarePropertyDevices).deviceIDs()
        let inputs = try ids.compactMap { try Input($0) }

        if changed != nil {
            updateListeners(for: ids, inputs: inputs)
        }

        return inputs
    }

    private func updateListeners(for ids: [AudioDeviceID], inputs: [Input]) {
        let scope = kAudioDevicePropertyScopeInput
        var wanted = Set<Property>()

        for id in ids {
            let config = Property(id, kAudioDevicePropertyStreamConfiguration, scope: scope)
            wanted.insert(config.exists ? config : Property(id, kAudioDevicePropertyStreams, scope: scope))
        }

        for input in inputs {
            wanted.insert(Property(input.id, kAudioObjectPropertyControlList))
            wanted.insert(Property(input.id, kAudioObjectPropertyName))
            for property in input.mutes where property.exists { wanted.insert(property) }
            for property in input.volumes where property.exists { wanted.insert(property) }
        }

        let stale = listeners.keys.filter { $0.id != system && !wanted.contains($0) }
        for property in stale { listeners.removeValue(forKey: property) }
        for property in wanted { listen(property) }
    }
}

extension CoreAudioBackend {
    private struct Input {
        let id: AudioDeviceID
        let mutes: [Property]
        let volumes: [Property]

        init?(_ id: AudioDeviceID) throws {
            let scope = kAudioDevicePropertyScopeInput
            let config = Property(id, kAudioDevicePropertyStreamConfiguration, scope: scope)
            let channels: Int

            do {
                channels = try config.channelCount()
                guard channels > 0 else { return nil }
            } catch {
                // An input stream proves presence, but cannot prove channel coverage.
                let streams = Property(id, kAudioDevicePropertyStreams, scope: scope)
                if !config.exists && !streams.exists {
                    guard Property(id, kAudioObjectPropertyName).exists else { throw error }
                    return nil
                }

                guard try streams.size() > 0 else { return nil }
                channels = 0
            }

            self.id = id
            mutes = (0...channels).map {
                Property(id, kAudioDevicePropertyMute, scope: scope, element: UInt32($0))
            }
            volumes = (0...channels).map {
                Property(id, kAudioDevicePropertyVolumeScalar, scope: scope, element: UInt32($0))
            }
        }

        var isMuted: Bool? {
            if let controls = controls() { return controls.allSatisfy { $0.muted } }
            return levels()?.allSatisfy { $0.volume == 0 }
        }

        /// Gain controls that reach silence, for devices that lack a mute switch.
        func levels() -> [(property: Property, volume: Float32)]? {
            if let main = volumes.first, let volume = main.writableVolume, main.reachesSilence {
                return [(main, volume)]
            }

            var channels: [(Property, Float32)] = []
            for property in volumes.dropFirst() {
                guard let volume = property.writableVolume, property.reachesSilence else { return nil }
                channels.append((property, volume))
            }

            return channels.isEmpty ? nil : channels
        }

        func controls() -> [(property: Property, muted: Bool)]? {
            if let main = mutes.first, let muted = main.writableMute {
                return [(main, muted)]
            }

            var channels: [(Property, Bool)] = []
            for property in mutes.dropFirst() {
                guard let muted = property.writableMute else { return nil }
                channels.append((property, muted))
            }

            return channels.isEmpty ? nil : channels
        }
    }
}
