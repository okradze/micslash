# Architecture

MicSlash runs as a menu bar accessory. The application delegate owns the hotkey registration, menu and audio controller. It creates the settings window and status panel on first use. Reopening the app from Spotlight opens Settings. The window releases on close. While open, the microphone list reuses its rows when devices change state.

## Audio

`AudioBackend` defines discovery, device writes and event delivery. `CoreAudioBackend` checks the input scope for a writable device mute or complete channel controls. Device mute applies across apps that use the input. An input without a mute switch falls back to its gain control when that control reaches -60 dB or lower: muting saves the gain and sets it to zero, and unmuting restores it. It never opens a recording stream. Device notifications arrive on the main queue. Each snapshot reconciles the device listeners. CoreAudioProperty.swift owns property access and listener cleanup.

`MicrophoneController` applies exclusions by persistent UID. It reads back the device snapshot after a write. The menu and panel use the same state.

| State | Meaning |
| --- | --- |
| Live | All managed inputs report live. |
| Muted | Every managed input confirms mute. |
| Partial | Inputs disagree or a device lacks a readable, writable mute control. |
| Unavailable | No managed inputs or discovery failed. |

The controller lists and manages only physical inputs. It drops virtual and aggregate devices, identified by Core Audio transport type, and the Teams computer audio driver by UID (`MSLoopbackDriverDevice_UID`) before computing mute status. Those devices relay app audio or other inputs, so muting the physical microphones silences them too.

A toggle first mutes live controllable inputs. If all controllable inputs are muted, the next toggle unmutes them. Unsupported devices keep the warning visible. While muted, a newly detected input gets a mute request. The hardware may start transmitting before that notification arrives.

Quitting unmutes the inputs MicSlash muted, including gain fallbacks, and leaves inputs muted elsewhere untouched. An input unmuted outside MicSlash is no longer restored. Excluding a device leaves its current mute state in place. A crash or Force Quit skips the restore.

## Interface

`Hotkey` uses a Carbon global shortcut and toggles once on key press. AppKit handles local key presses and uses the menu item’s key equivalent while the status menu is tracking. Global registration resumes when the menu closes and renews after wake. Registering a replacement first protects the previous binding if registration fails. The status panel appears immediately for one second and ignores mouse input. A single cancellable task handles dismissal. Preferences use local user defaults, and login registration uses `SMAppService.mainApp`.

## Builds

The Xcode project builds the app bundle for local development. The Swift package exposes the executable module to Swift Testing. The distribution script compiles the same sources for arm64 and x86_64, combines them with `lipo` and signs the local bundle ad hoc.
