import Foundation

struct MicDevice: Equatable, Sendable {
    let id: UInt32
    let uid: String
    let name: String
    let muted: Bool?
    /// A virtual or aggregate input that relays other audio instead of a microphone.
    var isVirtual = false
}

enum MuteState: Equatable, Sendable {
    case live, muted, partial, unavailable
}

@MainActor
protocol AudioBackend: AnyObject {
    func snapshot() throws -> [MicDevice]
    func setMuted(_ muted: Bool, id: UInt32) throws
    func observe(_ changed: @escaping @MainActor () -> Void)
    func stop()
}
