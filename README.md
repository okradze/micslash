<p align="center">
  <img src="docs/images/icon.png" width="128" height="128" alt="MicSlash">
</p>

<h1 align="center">MicSlash</h1>

<p align="center">System-wide microphone mute for macOS.</p>
<p align="center">macOS 13 or later · Apple silicon and Intel · <a href="LICENSE">MIT license</a></p>

MicSlash lives in your menu bar so you can mute a call without switching apps. Control your built-in microphone and USB headset together, or choose which inputs to manage.

## Installation

### Download

1. Download `MicSlash.dmg` from the [latest release](https://github.com/okradze/micslash/releases/latest).
2. Open it and drag **MicSlash** into **Applications**.
3. Open MicSlash from Applications. A microphone appears in the menu bar.

Preview releases are ad hoc signed and not yet notarized by Apple, so macOS may block the first launch. Open **System Settings > Privacy & Security**, click **Open Anyway** next to the message about MicSlash, and confirm. You only need to do this once per download.

To check the download, put `SHA256SUMS` from the same release next to the disk image and run `shasum -a 256 -c SHA256SUMS --ignore-missing`.

### With an AI agent

Paste this into Claude Code, Codex or another coding agent running on your Mac:

```text
Install MicSlash on this Mac by following https://github.com/okradze/micslash/blob/main/SETUP.md exactly. Verify the checksum, don't change any security settings, and ask me before replacing an existing copy.
```

[SETUP.md](SETUP.md) tells the agent how to download and verify the release, install it, and when to hand the Gatekeeper approval back to you.

### From source

With Git and the Xcode Command Line Tools (Swift 6) installed:

```sh
git clone https://github.com/okradze/micslash.git
cd micslash
./scripts/build.sh
open dist/MicSlash.app
```

The build produces a universal app for Apple silicon and Intel. Copy `dist/MicSlash.app` to Applications to keep it, or open `MicSlash.xcodeproj` in Xcode.

### Uninstall

Quit MicSlash from its menu, which unmutes the microphones it muted, and move it from Applications to the Trash. Turn off **Launch at login** in Settings first if you enabled it.

## Using MicSlash

Press **Command + Shift + M** (⇧⌘M) in any app, or click the microphone in the menu bar and choose **Mute Microphone**. Do it again to unmute.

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
- Under **Feedback**, turn on **Show on screen** or **Play sound** to see or hear each mute change.
- Enable **Launch at login**. MicSlash remembers whether you were muted and mutes again when it opens.

## Device support and privacy

MicSlash uses Core Audio to mute supported inputs. If a microphone has no mute switch, MicSlash can lower its input gain to zero and restore the saved level when you unmute. It reads the device state after each change to verify the result.

MicSlash shows and mutes physical microphones only, such as your Mac’s built-in mic, a USB or Bluetooth headset, or an audio interface. Virtual inputs like Microsoft Teams Audio, Zoom’s audio device or BlackHole are hidden. They carry app sound or audio from another microphone, so muting your physical microphones silences them too.

MicSlash runs locally. It never records or uploads audio. Read the [privacy notes](PRIVACY.md) for details.

## Development

MicSlash is built with Swift 6, AppKit, and Core Audio. It has no third-party dependencies.

Run `./scripts/test.sh` to check microphone control and shortcut handling with simulated inputs. See the [testing guide](docs/testing.md) for stress tests and UI checks.

[Architecture](docs/architecture.md) · [Setup](SETUP.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Changelog](CHANGELOG.md)
