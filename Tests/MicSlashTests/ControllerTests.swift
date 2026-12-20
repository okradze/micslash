#if canImport(Testing) && !MICSLASH_STANDALONE
    @testable import MicSlash
#endif

@MainActor
enum ControllerTests {
    static func unverifiedDevice() throws {
        let audio = TestAudio([input(1, true), input(2, nil)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)

        try check(controller.warning, "Cannot verify: Input 2")
        try check(controller.state, .partial)
    }

    static func startup() throws {
        let audio = TestAudio([input(1, false), input(2, true)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: true)

        try check(audio.writes, [Write(1, true)])
        try check(controller.state, .muted)

        controller.toggle()

        try check(audio.writes, [Write(1, true), Write(1, false), Write(2, false)])
        try check(controller.state, .live)
        try check(controller.devices, audio.inputs)
    }

    static func remembersMuteChoice() throws {
        let audio = TestAudio([input(1, false)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)

        try check(controller.isMuting, false)

        controller.toggle()
        controller.toggle()

        try check(controller.isMuting, false)

        controller.toggle()
        controller.restore()

        try check(audio.inputs, [input(1, false)])
        try check(controller.isMuting, true)
    }

    static func exclusion() throws {
        let audio = TestAudio([input(1, false), input(2, false, uid: "private")])
        let controller = MicrophoneController(backend: audio, excluded: ["private"])
        controller.start(muteOnStartup: true)

        try check(controller.state, .muted)
        try check(controller.devices, audio.inputs)

        audio.publish([input(1, true), input(3, false, uid: "private")])
        controller.toggle()
        controller.toggle()

        try check(audio.writes, [Write(1, true), Write(1, false), Write(1, true)])

        controller.setExcluded([])

        try check(controller.excluded, [])
        try check(audio.writes.last, Write(3, true))
        try check(controller.state, .muted)
    }

    static func allExcluded() throws {
        let audio = TestAudio([input(1, false)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)
        controller.setExcluded(["uid-1"])
        controller.toggle()

        try check(controller.state, .unavailable)
        try check(controller.devices, audio.inputs)
        try check(audio.writes, [])

        controller.setExcluded([])

        try check(controller.state, .live)
    }

    static func exclusionNotification() throws {
        let audio = TestAudio([input(1, false), input(2, true), input(3, nil)])
        let controller = MicrophoneController(backend: audio)
        var canToggle = false
        var willUnmute = false
        controller.onChange = { [weak controller] in
            canToggle = controller?.canToggle ?? false
            willUnmute = controller?.willUnmute ?? false
        }
        controller.start(muteOnStartup: false)

        try check(canToggle, true)
        try check(willUnmute, false)

        controller.setExcluded(["uid-1"])

        try check(controller.state, .partial)
        try check(controller.willUnmute, true)
        try check(willUnmute, true)

        controller.setExcluded(["uid-1", "uid-2"])

        try check(canToggle, false)
        try check(audio.writes, [])
    }

    static func reconnect() throws {
        let audio = TestAudio([])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: true)

        try check(controller.state, .unavailable)

        audio.publish([input(1, false)])

        try check(controller.state, .muted)

        audio.publish([])

        try check(controller.state, .unavailable)

        audio.publish([input(1, false)])
        audio.publish([input(2, false, uid: "uid-1")])
        audio.listener?()

        try check(audio.writes, [Write(1, true), Write(1, true), Write(2, true)])
        try check(controller.state, .muted)

        controller.toggle()
        audio.publish([])
        audio.publish([input(3, false)])

        try check(controller.state, .live)
        try check(audio.writes.last, Write(2, false))
    }

    static func externalChanges() throws {
        let audio = TestAudio([input(1, true)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)
        audio.publish([input(1, true), input(2, false)])

        try check(audio.writes, [Write(2, true)])

        audio.publish([input(1, false), input(2, false)])
        audio.publish([input(1, false), input(2, false), input(3, false)])

        try check(controller.state, .live)
        try check(audio.writes, [Write(2, true)])
    }

    static func gainsMute() throws {
        let audio = TestAudio([input(1, false), input(2, nil)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: true)

        try check(audio.writes, [Write(1, true)])
        try check(controller.state, .partial)

        audio.publish([input(1, true), input(2, false)])

        try check(audio.writes, [Write(1, true), Write(2, true)])
        try check(controller.state, .muted)
    }

    static func unsupportedOnly() throws {
        let audio = TestAudio([input(1, nil)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: true)
        controller.toggle()

        try check(controller.devices, [input(1, nil)])
        try check(controller.state == .muted, false)
        try check(controller.canToggle, false)
        try check(controller.willUnmute, false)
        try check(audio.writes, [])
    }

    static func mixedSupport() throws {
        let audio = TestAudio([input(1, false), input(2, nil)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)
        controller.toggle()

        try check(audio.writes, [Write(1, true)])
        try check(controller.state, .partial)

        controller.toggle()

        try check(audio.writes, [Write(1, true), Write(1, false)])
        try check(audio.inputs, [input(1, false), input(2, nil)])
    }

    static func partialFailure() throws {
        let audio = TestAudio([input(1, false), input(2, false), input(3, true)])
        audio.rejected = [1]
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)

        try check(controller.state, .partial)

        controller.toggle()

        try check(audio.writes, [Write(1, true), Write(2, true)])
        try check(controller.devices, [input(1, false), input(2, true), input(3, true)])
        try check(controller.state, .partial)

        audio.rejected = []
        controller.toggle(retryMute: true)

        try check(audio.writes, [Write(1, true), Write(2, true), Write(1, true)])
        try check(controller.state, .muted)
    }

    static func ignoredWrite() throws {
        let audio = TestAudio([input(1, true)])
        audio.ignored = [1]
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)
        controller.toggle()

        try check(audio.writes, [Write(1, false)])
        try check(controller.state, .muted)
        try check(controller.devices, [input(1, true)])
    }

    static func delayedWrite() throws {
        let audio = TestAudio([input(1, false)])
        audio.ignored = [1]
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)
        controller.toggle()

        try check(controller.state, .live)

        audio.publish([input(1, true)])

        try check(controller.state, .muted)
        try check(audio.writes, [Write(1, true)])
    }

    static func snapshotFailure() throws {
        let audio = TestAudio([input(1, true)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)
        audio.failReads = true
        controller.toggle()

        try check(controller.state, .unavailable)
        try check(controller.devices, [])
        try check(audio.writes, [])

        audio.failReads = false
        audio.publish([input(2, false)])

        try check(audio.writes, [Write(2, true)])
        try check(controller.state, .muted)
    }

    static func restoreOnQuit() throws {
        let audio = TestAudio([input(1, false), input(2, true)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)
        controller.toggle()

        try check(controller.state, .muted)

        controller.restore()

        try check(audio.writes, [Write(1, true), Write(1, false)])
        try check(audio.inputs, [input(1, false), input(2, true)])
    }

    static func restoreSkipsOutsideChanges() throws {
        let audio = TestAudio([input(1, false)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)
        controller.toggle()
        audio.publish([input(1, false)])
        audio.publish([input(1, true)])
        controller.restore()

        try check(audio.writes, [Write(1, true)])
        try check(audio.inputs, [input(1, true)])
    }

    static func restoreDelayedMute() throws {
        let audio = TestAudio([input(1, false)])
        audio.ignored = [1]
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: true)
        audio.publish([input(1, true)])
        audio.ignored = []
        controller.restore()

        try check(audio.writes, [Write(1, true), Write(1, false)])
        try check(audio.inputs, [input(1, false)])
    }
}
