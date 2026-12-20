import CoreAudio
import Foundation

private let wordSize = UInt32(MemoryLayout<UInt32>.size)

private func check(_ status: OSStatus) throws {
    guard status == noErr else { throw CoreAudioBackend.AudioError.status(status) }
}

extension CoreAudioBackend {
    enum AudioError: Error {
        case status(OSStatus)
        case invalidData
        case unsupported
    }

    struct Property: Hashable {
        let id: AudioObjectID
        let selector: AudioObjectPropertySelector
        let scope: AudioObjectPropertyScope
        let element: AudioObjectPropertyElement

        init(
            _ id: AudioObjectID, _ selector: AudioObjectPropertySelector,
            scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal,
            element: AudioObjectPropertyElement = kAudioObjectPropertyElementMain
        ) {
            self.id = id
            self.selector = selector
            self.scope = scope
            self.element = element
        }

        fileprivate var address: AudioObjectPropertyAddress {
            AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: element)
        }

        var exists: Bool {
            var address = address
            return AudioObjectHasProperty(id, &address)
        }

        func size() throws -> UInt32 {
            var address = address
            var size: UInt32 = 0

            try check(AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size))
            return size
        }

        private func read(into buffer: UnsafeMutableRawPointer, size: UInt32) throws -> UInt32 {
            var address = address
            var used = size

            try check(AudioObjectGetPropertyData(id, &address, 0, nil, &used, buffer))
            guard used <= size else { throw AudioError.invalidData }
            return used
        }

        func deviceIDs() throws -> [AudioDeviceID] {
            let bytes = try size()
            guard bytes > 0 else { return [] }
            guard bytes.isMultiple(of: wordSize) else { throw AudioError.invalidData }

            var ids = [AudioDeviceID](repeating: 0, count: Int(bytes / wordSize))
            let used = try read(into: &ids, size: bytes)
            guard used.isMultiple(of: wordSize) else { throw AudioError.invalidData }

            ids.removeLast(Int((bytes - used) / wordSize))
            return ids
        }

        var string: String? {
            var value: Unmanaged<CFString>?
            let size = UInt32(MemoryLayout.size(ofValue: value))

            guard (try? read(into: &value, size: size)) == size, let value else { return nil }

            return value.takeRetainedValue() as String
        }

        var word: UInt32? {
            var value: UInt32 = 0

            guard (try? read(into: &value, size: wordSize)) == wordSize else { return nil }

            return value
        }

        func writeMute(_ muted: Bool) throws {
            var value: UInt32 = muted ? 1 : 0
            try write(&value, size: wordSize)
        }

        func writeVolume(_ volume: Float32) throws {
            var value = volume
            try write(&value, size: UInt32(MemoryLayout<Float32>.size))
        }

        private func write(_ value: UnsafeMutableRawPointer, size: UInt32) throws {
            var address = address

            try check(AudioObjectSetPropertyData(id, &address, 0, nil, size, value))
        }

        var writableVolume: Float32? {
            var address = address
            var writable: DarwinBoolean = false
            var value: Float32 = -1
            let size = UInt32(MemoryLayout<Float32>.size)

            guard exists, AudioObjectIsPropertySettable(id, &address, &writable) == noErr,
                writable.boolValue, (try? read(into: &value, size: size)) == size, (0...1).contains(value)
            else { return nil }

            return value
        }

        var writableMute: Bool? {
            var address = address
            var writable: DarwinBoolean = false
            var value: UInt32 = 0

            guard exists, AudioObjectIsPropertySettable(id, &address, &writable) == noErr,
                writable.boolValue, (try? read(into: &value, size: wordSize)) == wordSize, value <= 1
            else { return nil }

            return value == 1
        }

        var reachesSilence: Bool {
            let range = Property(
                id, kAudioDevicePropertyVolumeRangeDecibels, scope: scope, element: element)
            var decibels = AudioValueRange()
            let size = UInt32(MemoryLayout<AudioValueRange>.size)

            guard range.exists, (try? range.read(into: &decibels, size: size)) == size else { return true }
            return decibels.mMinimum <= -60
        }

        func channelCount() throws -> Int {
            let capacity = try size()
            let header = MemoryLayout<AudioBufferList>.size - MemoryLayout<AudioBuffer>.stride
            guard capacity >= header else { throw AudioError.invalidData }

            let raw = UnsafeMutableRawPointer.allocate(
                byteCount: max(Int(capacity), MemoryLayout<AudioBufferList>.size),
                alignment: MemoryLayout<AudioBufferList>.alignment)
            defer { raw.deallocate() }

            let used = try read(into: raw, size: capacity)
            guard used >= header else { throw AudioError.invalidData }

            let buffers = UnsafeMutableAudioBufferListPointer(
                raw.assumingMemoryBound(to: AudioBufferList.self))
            guard buffers.count <= (Int(used) - header) / MemoryLayout<AudioBuffer>.stride else {
                throw AudioError.invalidData
            }

            let count = buffers.reduce(0) { $0 + Int($1.mNumberChannels) }
            guard count < kAudioObjectPropertyElementWildcard else { throw AudioError.invalidData }
            return count
        }
    }

    final class Listener {
        private let property: Property
        private let changed: @MainActor @Sendable () -> Void
        private var block: AudioObjectPropertyListenerBlock?

        init?(_ property: Property, changed: @escaping @MainActor @Sendable () -> Void) {
            self.property = property
            self.changed = changed

            let callback: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                guard let changed = self?.changed else { return }
                MainActor.assumeIsolated { changed() }
            }

            var address = property.address
            guard AudioObjectAddPropertyListenerBlock(property.id, &address, .main, callback) == noErr else {
                return nil
            }

            block = callback
        }

        deinit {
            guard let block else { return }

            var address = property.address
            AudioObjectRemovePropertyListenerBlock(property.id, &address, .main, block)
        }
    }
}
