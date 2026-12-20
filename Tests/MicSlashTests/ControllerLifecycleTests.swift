#if canImport(Testing) && !MICSLASH_STANDALONE
    @testable import MicSlash
#endif

extension ControllerTests {
    static func notifications() throws {
        let audio = TestAudio([input(1, false)])
        let controller = MicrophoneController(backend: audio)
        var changes = 0
        controller.onChange = { changes += 1 }
        controller.start(muteOnStartup: false)
        audio.listener?()

        try check(changes, 1)

        audio.publish([input(2, false)])

        try check(changes, 2)

        controller.setExcluded(["uid-2"])

        try check(changes, 3)

        controller.refresh()

        try check(changes, 3)
    }

    static func restart() throws {
        let audio = TestAudio([input(1, false)])
        let controller = MicrophoneController(backend: audio)
        controller.refresh()
        controller.toggle()

        try check(audio.reads, 0)

        controller.start(muteOnStartup: false)
        controller.start(muteOnStartup: true)

        try check(audio.registrations, 1)
        try check(audio.writes, [])

        let queued = audio.listener
        controller.stop()

        try check(audio.stops, 1)
        try check(audio.listener == nil, true)

        let reads = audio.reads
        queued?()
        controller.refresh()

        try check(audio.reads, reads)

        controller.start(muteOnStartup: true)

        try check(audio.registrations, 2)
        try check(audio.writes, [Write(1, true)])
        try check(controller.state, .muted)
    }

    static func stoppedToggle() throws {
        let audio = TestAudio([input(1, false)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)
        controller.stop()
        let reads = audio.reads
        controller.toggle()

        try check(audio.writes, [])
        try check(audio.reads, reads)
    }

    static func stopDuringChange() throws {
        let audio = TestAudio([])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: true)
        controller.onChange = { [weak controller] in controller?.stop() }
        audio.publish([input(1, false)])

        try check(audio.listener == nil, true)
        try check(audio.writes, [])

        controller.onChange = nil
        controller.start(muteOnStartup: true)

        try check(audio.writes, [Write(1, true)])
    }

    static func stopDuringToggle() throws {
        let audio = TestAudio([input(1, false)])
        let controller = MicrophoneController(backend: audio)
        controller.start(muteOnStartup: false)
        controller.onChange = { [weak controller] in controller?.stop() }
        audio.inputs = [input(2, false)]
        controller.toggle()

        try check(audio.listener == nil, true)
        try check(audio.writes, [])
    }

    static func lifetime() throws {
        var audio: TestAudio? = TestAudio([])
        let backendReleased = { [weak audio] in audio == nil }
        var controller: MicrophoneController? = audio.map { MicrophoneController(backend: $0) }
        let ownerReleased = { [weak controller] in controller == nil }
        controller?.start(muteOnStartup: false)
        let queued = audio?.listener

        try check(queued != nil, true)

        controller = nil

        try check(ownerReleased(), true)

        let reads = audio?.reads
        queued?()

        try check(audio?.reads, reads)

        audio = nil

        try check(backendReleased(), true)
    }

    static func toggleStress() throws {
        let audio = TestAudio([input(1, false), input(2, false)])
        let controller = MicrophoneController(backend: audio, excluded: ["uid-2"])
        controller.start(muteOnStartup: false)
        for iteration in 0..<100_000 {
            let muted = iteration.isMultiple(of: 2)
            controller.toggle()

            try check(controller.state, muted ? .muted : .live)
            try check(audio.writes, [Write(1, muted)])

            audio.writes.removeAll(keepingCapacity: true)
        }
    }

    static func observerStress() throws {
        let audio = TestAudio([input(1, false)])
        for _ in 0..<100_000 {
            var controller: MicrophoneController? = MicrophoneController(backend: audio)
            let ownerReleased = { [weak controller] in controller == nil }
            controller?.start(muteOnStartup: false)
            let queued = audio.listener
            controller?.stop()
            controller = nil

            try check(ownerReleased(), true)
            try check(audio.listener == nil, true)

            queued?()
        }

        try check(audio.registrations, 100_000)
        try check(audio.stops, 100_000)
        try check(audio.writes, [])
    }
}
