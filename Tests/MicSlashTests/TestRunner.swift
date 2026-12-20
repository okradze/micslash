import Foundation

#if canImport(Testing) && !MICSLASH_STANDALONE
    import Testing
    @testable import MicSlash
#endif

struct CheckFailure: Error, CustomStringConvertible {
    let description: String
}

func check<T: Equatable>(
    _ actual: T, _ expected: T, file: StaticString = #fileID, line: UInt = #line
) throws {
    guard actual == expected else {
        throw CheckFailure(description: "\(file):\(line) expected \(expected), got \(actual)")
    }
}

struct ControllerCheck: Sendable, CustomStringConvertible {
    let description: String
    let run: @MainActor @Sendable () throws -> Void

    init(_ name: String, _ run: @escaping @MainActor @Sendable () throws -> Void) {
        description = name
        self.run = run
    }

    static let all: [ControllerCheck] = {
        var tests: [ControllerCheck] = [
            .init("Command Shift M default", HotkeyTests.standard),
            .init("Carbon dispatch and rebind", HotkeyTests.dispatch),
            .init("Teams loopback is hidden", ControllerTests.macBookWithTeams),
            .init("Teams connection is not managed", ControllerTests.teamsReconnect),
            .init("virtual inputs are hidden", ControllerTests.virtualInputsHidden),
            .init("identify unverified device", ControllerTests.unverifiedDevice),
            .init("startup and toggle", ControllerTests.startup),
            .init("exclusion by UID", ControllerTests.exclusion),
            .init("all excluded", ControllerTests.allExcluded),
            .init("exclusion updates toggle action", ControllerTests.exclusionNotification),
            .init("disconnect and reconnect", ControllerTests.reconnect),
            .init("external mute changes", ControllerTests.externalChanges),
            .init("unsupported input gains mute", ControllerTests.gainsMute),
            .init("unsupported inputs only", ControllerTests.unsupportedOnly),
            .init("toggle with unsupported input", ControllerTests.mixedSupport),
            .init("partial write failure and retry", ControllerTests.partialFailure),
            .init("ignored writes", ControllerTests.ignoredWrite),
            .init("delayed write notification", ControllerTests.delayedWrite),
            .init("snapshot failure and recovery", ControllerTests.snapshotFailure),
            .init("change notifications", ControllerTests.notifications),
            .init("stop and restart", ControllerTests.restart),
            .init("toggle after stop", ControllerTests.stoppedToggle),
            .init("stop during change callback", ControllerTests.stopDuringChange),
            .init("stop during toggle refresh", ControllerTests.stopDuringToggle),
            .init("observer lifetime", ControllerTests.lifetime),
            .init("restore mutes on quit", ControllerTests.restoreOnQuit),
            .init("restore skips outside changes", ControllerTests.restoreSkipsOutsideChanges),
            .init("restore delayed mute", ControllerTests.restoreDelayedMute),
            .init("mute choice is remembered", ControllerTests.remembersMuteChoice),
        ]
        if ProcessInfo.processInfo.environment["MICSLASH_STRESS"] == "1" {
            tests.append(.init("100k toggles", ControllerTests.toggleStress))
            tests.append(.init("100k observer cycles", ControllerTests.observerStress))
        }
        return tests
    }()
}

#if canImport(Testing) && !MICSLASH_STANDALONE
    @Test(arguments: ControllerCheck.all)
    @MainActor
    func controller(_ test: ControllerCheck) throws {
        try test.run()
    }
#else
    @main
    struct TestRunner {
        @MainActor
        static func main() {
            var failures = 0
            for test in ControllerCheck.all {
                do {
                    try test.run()
                    print("PASS \(test)")
                } catch {
                    print("FAIL \(test) | \(error)")
                    failures += 1
                }
            }
            print("\(ControllerCheck.all.count) checks, \(failures) failed")
            if failures > 0 { exit(EXIT_FAILURE) }
        }
    }
#endif
