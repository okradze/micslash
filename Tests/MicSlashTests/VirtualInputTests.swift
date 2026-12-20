#if canImport(Testing) && !MICSLASH_STANDALONE
    @testable import MicSlash
#endif

extension ControllerTests {
    private static let teams = MicDevice(
        id: 2, uid: "MSLoopbackDriverDevice_UID", name: "Microsoft Teams Audio", muted: false,
        isVirtual: true)

    static func macBookWithTeams() throws {
        let audio = TestAudio([input(1, false), teams])
        audio.ignored = [2]
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)

        try check(controller.devices, [input(1, false)])

        controller.toggle()

        try check(controller.state, .muted)
        try check(controller.warning, nil)
        try check(audio.writes, [Write(1, true)])

        controller.toggle()

        try check(controller.state, .live)
    }

    static func teamsReconnect() throws {
        let audio = TestAudio([input(1, true)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)
        audio.publish([input(1, true), teams])

        try check(controller.state, .muted)

        audio.publish([])
        audio.publish([input(3, false), teams])

        try check(controller.state, .muted)
        try check(audio.writes, [Write(3, true)])
    }

    static func virtualInputsHidden() throws {
        let virtual = MicDevice(id: 2, uid: "virtual", name: "Virtual Mic", muted: false, isVirtual: true)
        let audio = TestAudio([input(1, false), virtual])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)

        try check(controller.devices, [input(1, false)])

        controller.toggle()

        try check(controller.state, .muted)
        try check(controller.warning, nil)
        try check(audio.writes, [Write(1, true)])

        audio.publish([input(1, true), virtual, input(3, false)])

        try check(audio.writes.last, Write(3, true))
        try check(controller.devices, [input(1, true), input(3, true)])
    }
}
