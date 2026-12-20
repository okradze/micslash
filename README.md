<p align="center">
  <img src="docs/images/icon.png" width="128" height="128" alt="MicSlash">
</p>

<h1 align="center">MicSlash</h1>

<p align="center">System-wide microphone mute for macOS.</p>
<p align="center">macOS 13 or later · Apple silicon and Intel · <a href="LICENSE">MIT license</a></p>

MicSlash lives in your menu bar so you can mute a call without switching apps. Control your built-in microphone and USB headset together, or choose which inputs to manage.

## Installation

MicSlash is in local preview. There’s no public release yet. Preview builds are ad hoc signed and haven’t been notarized by Apple.

### From a disk image

If you have a copy of `MicSlash.dmg`, open it and drag **MicSlash** into **Applications**. Launch MicSlash from there and look for the microphone in the menu bar.

### From source

With Swift 6 and the macOS SDK installed, run these commands from the repository root.

```sh
./scripts/build.sh
open dist/MicSlash.app
```

The build produces a universal app for Apple silicon and Intel. You can also open `MicSlash.xcodeproj` in Xcode.

## Using MicSlash

Click the microphone in the menu bar and choose **Mute Microphone**. Choose it again to unmute.

| Menu bar icon | What it means |
| --- | --- |
| Microphone | All managed microphones are live. |
| Red slash | Every managed microphone confirmed mute. |
| Orange warning | A microphone may still be live. Open the menu to see which input needs attention. |
| Faded microphone | No managed input is available, or MicSlash couldn’t read the device list. |

**Excluded microphones can still transmit audio.** If you connect a new microphone during a call, check its status before speaking. Quitting MicSlash unmutes the microphones it muted. Microphones muted by other apps stay muted. After a crash or Force Quit, open MicSlash and unmute from the menu.

## Settings

Open **Settings** from the menu bar or reopen MicSlash from Spotlight.

- Choose which microphones to control and check their current status.
- Set a global keyboard shortcut and test it without changing the microphone state.
- Show a one-second status indicator, play a sound, or use both.
- Enable **Launch at login** and **Mute on startup** to mute supported microphones when you sign in.

## Device support and privacy

MicSlash uses Core Audio to mute supported inputs. If a microphone has no mute switch, MicSlash can lower its input gain to zero and restore the saved level when you unmute. It reads the device state after each change to verify the result.

MicSlash skips Microsoft Teams Audio, the virtual device used to share computer sound. Other virtual and aggregate inputs are optional unless they’re the default input.

MicSlash runs locally. It never records or uploads audio. Read the [privacy notes](PRIVACY.md) for details.

## Development

MicSlash is built with Swift 6, AppKit, and Core Audio. It has no third-party dependencies.

Run `./scripts/test.sh` to check microphone control and shortcut handling with simulated inputs. See the [testing guide](docs/testing.md) for stress tests and UI checks.

[Architecture](docs/architecture.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Changelog](CHANGELOG.md)
