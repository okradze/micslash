#if canImport(Testing) && !MICSLASH_STANDALONE
    @testable import MicSlash
#endif

func input(_ id: UInt32, _ muted: Bool?, uid: String? = nil) -> MicDevice {
    MicDevice(id: id, uid: uid ?? "uid-\(id)", name: "Input \(id)", muted: muted)
}

struct Write: Equatable {
    let id: UInt32
    let muted: Bool

    init(_ id: UInt32, _ muted: Bool) {
        self.id = id
        self.muted = muted
    }
}

@MainActor
final class TestAudio: AudioBackend {
    enum Failure: Error {
        case snapshot, write
    }

    var inputs: [MicDevice]
    var failReads = false
    var rejected = Set<UInt32>()
    var ignored = Set<UInt32>()
    var writes: [Write] = []
    private(set) var reads = 0
    private(set) var registrations = 0
    private(set) var stops = 0
    private(set) var listener: (@MainActor () -> Void)?

    init(_ inputs: [MicDevice]) {
        self.inputs = inputs
    }

    func snapshot() throws -> [MicDevice] {
        reads += 1
        if failReads { throw Failure.snapshot }
        return inputs
    }

    func setMuted(_ muted: Bool, id: UInt32) throws {
        writes.append(Write(id, muted))
        guard !rejected.contains(id), let index = inputs.firstIndex(where: { $0.id == id }),
            inputs[index].muted != nil
        else { throw Failure.write }
        if ignored.contains(id) { return }
        let old = inputs[index]
        inputs[index] = MicDevice(
            id: id, uid: old.uid, name: old.name, muted: muted)
    }

    func observe(_ changed: @escaping @MainActor () -> Void) {
        registrations += 1
        listener = changed
    }

    func stop() {
        stops += 1
        listener = nil
    }

    func publish(_ devices: [MicDevice]) {
        inputs = devices
        listener?()
    }
}
