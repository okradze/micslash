<p align="center">
  <img src="docs/images/icon.png" width="128" height="128" alt="MicSlash">
</p>

<h1 align="center">MicSlash</h1>

<p align="center">
  <b>Mute every microphone on your Mac with one shortcut.</b><br>
  A lightweight, native menu bar app. No recording, no network, no tracking.
</p>

<p align="center">
  <a href="https://github.com/okradze/micslash/releases/latest">Download</a> · <a href="CHANGELOG.md">Changelog</a> · <a href="PRIVACY.md">Privacy</a> · <a href="SECURITY.md">Security</a>
</p>

---

### Why MicSlash?

- **One shortcut, every app.** Mute your built-in mic, USB or Bluetooth headset and audio interface together, in Zoom, Teams, Meet or anything else.
- **Verified mute.** MicSlash reads each microphone back after muting. If one is still live, the menu bar icon turns orange and tells you which.
- **Visual and sound feedback.** A microphone icon briefly appears on screen when you mute or unmute, with an optional sound.
- **Lightweight and native.** About 1 MB, built with Swift, AppKit and Core Audio. No Electron, no dependencies, no background polling.
- **Private.** It never records audio or connects to the internet.

---

## Install

**Homebrew:**

```sh
brew install --cask okradze/tap/micslash
```

**Install script:**

```sh
curl -fsSL https://raw.githubusercontent.com/okradze/micslash/main/install.sh | sh
```

**Manual:** download `MicSlash.dmg` from [Releases](https://github.com/okradze/micslash/releases/latest), open it and drag MicSlash to Applications. macOS blocks the first launch, so open **System Settings > Privacy & Security** and click **Open Anyway**.

MicSlash isn't notarized by Apple yet. Homebrew and the install script check the download's checksum, then clear its quarantine flag so it opens without the Gatekeeper prompt.

---

## Quick Start

1. Open MicSlash. A microphone appears in the menu bar.
2. Press **Command + Shift + M** (⇧⌘M) to mute. Press it again to unmute.
3. Click the microphone and choose **Settings** to pick microphones, feedback and launch at login.

---

<details>
<summary><b>Menu bar icon</b></summary>

| Icon | Meaning |
| --- | --- |
| Microphone | Your microphones are live. |
| Red slash | Every microphone confirmed mute. |
| Orange warning | A microphone may still be live. Open the menu to see which one. |
| Faded microphone | No microphone is available. |

</details>

<details>
<summary><b>Settings</b></summary>

| Setting | What it does | Default |
| --- | --- | --- |
| Keyboard shortcut | Change, reset or test the shortcut. Testing leaves your microphones alone. | ⇧⌘M |
| Launch at login | Open MicSlash when you sign in. | Off |
| Show on screen | Briefly show a microphone icon when you mute or unmute. | On |
| Play sound | Play a sound when you mute or unmute. | Off |
| Microphones | Turn off a microphone to leave it live in every app. | All on |

A microphone you turn off can still transmit audio. Virtual inputs such as Teams Audio, Zoom's audio device or BlackHole are hidden, because muting your physical microphones silences them too.

</details>

<details>
<summary><b>Build from source</b></summary>

You need Git and the Xcode Command Line Tools.

```sh
git clone https://github.com/okradze/micslash.git
cd micslash
./scripts/build.sh
open dist/MicSlash.app
```

Run `./scripts/test.sh` to test with simulated microphones. See [architecture](docs/architecture.md), [testing](docs/testing.md), [releasing](docs/releasing.md) and [contributing](CONTRIBUTING.md).

</details>

<details>
<summary><b>Uninstall</b></summary>

Turn off **Launch at login** in Settings, quit MicSlash from its menu, then move it from Applications to the Trash. Quitting unmutes the microphones MicSlash muted.

With Homebrew, run `brew uninstall --cask micslash`. Add `--zap` to remove its settings too.

</details>

---

## Requirements

macOS 13 Ventura or later, on Apple silicon or Intel.

## License

[MIT](LICENSE)
