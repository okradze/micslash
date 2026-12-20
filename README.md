<p align="center">
  <img src="docs/images/icon.png" width="100" alt="MicSlash icon">
</p>

<h1 align="center">MicSlash</h1>

<p align="center">Mute your microphone from any app with one keyboard shortcut.</p>
<p align="center">macOS 13+ · Apple silicon and Intel · Swift and AppKit · MIT</p>

<p align="center">
  <img src="docs/images/preview.png" width="780" alt="MicSlash status panels and settings with two example microphones">
</p>

Press **Command + Shift + M** (⇧⌘M) to toggle your microphones. A red slash in the menu bar confirms mute. Click the icon to open the menu, or reopen MicSlash from Spotlight to get to Settings.

- Customize the shortcut, on-screen feedback and sound.
- Choose which inputs to control. Turn on startup mute or launch at login if you want them.
- Keep audio local. MicSlash never records or uploads it.

MicSlash controls supported inputs across apps using Core Audio. It uses input gain when a suitable mute control is unavailable. Check Settings to see which inputs are managed and whether mute was confirmed. MicSlash skips Microsoft Teams Audio, the driver used for sharing computer sound.

**An orange warning means a microphone may still be live.** MicSlash uses native mute or gain controls. Excluded or unsupported inputs can transmit audio. Unmute before quitting to leave your inputs live.

## Install

For the local preview, open `MicSlash.dmg` and drag MicSlash to Applications. The development build is ad hoc signed and has no Apple notarization. There is no published release yet.

## Build from source

Open `MicSlash.xcodeproj` in Xcode or use Swift 6 on macOS.

```sh
./scripts/test.sh
./scripts/build.sh
open dist/MicSlash.app
```

[Contributing](CONTRIBUTING.md) · [Testing](docs/testing.md) · [Privacy](PRIVACY.md) · [Security](SECURITY.md) · [Changelog](CHANGELOG.md) · [License](LICENSE)
