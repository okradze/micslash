# Controller and shortcut tests

Run from the repository root on macOS 13 or later with Swift 6.

```sh
./scripts/test.sh
```

With full Xcode selected, the script runs `swift test` and forwards SwiftPM arguments. With Command Line Tools alone, it uses `swiftc` to build a temporary executable from `Models.swift`, `Controller.swift`, `Hotkey.swift` and the test files. The module cache and temporary executable stay under `.build`. To exercise that path on a Mac with Xcode, run `MICSLASH_STANDALONE=1 ./scripts/test.sh`.

Both runners use the same throwing checks on the main actor. Audio checks use an in-memory backend. The tests never launch MicSlash, access audio hardware or change preferences. Shortcut checks replace global registration and send in-process Carbon events through the app’s handler. They verify the default modifiers, conflict handling, menu pause, re-registration and stale events. Real device drivers, menu actions and system permissions are outside this suite.

## Stress checks

```sh
MICSLASH_STRESS=1 ./scripts/test.sh
```

This adds 100,000 toggles with one excluded input and 100,000 controller start and stop cycles. The second check keeps a queued callback alive while verifying that the controller is released and the listener is removed. Weak references detect retention of these objects. They do not measure total memory use.

## Reading failures

A failed check reports the source line, expected value and actual value. The standalone runner continues through the remaining checks and exits with a nonzero status on failure. The fake records every attempted write, including rejected writes. Device snapshots determine what the controller can report as muted.

| Scenario | Expected behavior |
| --- | --- |
| Exclusions | Excluded UIDs remain visible and receive no writes, even when the numeric device ID changes. Observers receive updated toggle actions even if the state stays partial. |
| Reconnect | While muted, a returning input or a newly controllable input is muted once. A live input stays live after unmuting and reconnecting. |
| Mixed support | Unsupported inputs receive no writes. The warning stays visible when a supported input is muted, and a second toggle can unmute it. |
| Partial failure | Other writes continue after a rejection. A retry targets only inputs still live. Delayed changes appear on the next snapshot. |
| Lifecycle | Duplicate starts register one listener. Stopping prevents further writes, including during a change callback. Restarting observes devices again. |
| Lifetime | A retained callback allows the controller and backend to deallocate. Invoking it after release has no effect. |

Regression cases cover a muted built-in mic with a live Teams loopback, a saved Teams selection, opting into another virtual microphone, and failures to verify another input.

## Native panel and Settings

Run `./scripts/check-hud.sh` on macOS. The harness cycles four states through 10,000 offscreen layouts. It checks panel reuse, square geometry, padding, template icons, accessibility labels, placement, focus and release of the HUD owner. It samples its own physical memory footprint after allowing the main run loop to process queued work. It excludes real window compositing.

The same process refreshes three simulated microphone rows 5,000 times. It checks that the first row keeps its identity and reflects each mute change, then verifies removal and window release. Compare runs with the same build settings and hardware. Memory readings include AppKit caches and the preceding panel test.

## Before a public release

- In Settings, click Test. Press Command + Shift + M in Settings, in another app and with the menu open. Verify one count per press with no audio changes. Click Done and check shortcut conflict handling.
- Verify audio in a separate call or recording with a built-in mic, a USB input and a Bluetooth headset. Include a device without native mute.
- Check settings persistence, reconnects, sleep and wake, startup mute and login registration.
- Check rapid toggles, full screen, multiple displays, light and dark appearances and Reduce Motion.
- Profile a Release build with Instruments Allocations and Leaks. Compare idle footprint after warm-up, repeated HUD use, device changes and an extended soak. Investigate sustained growth.
- Install from the DMG on clean Intel and Apple silicon systems. Include Ventura and the latest macOS on compatible hardware.
