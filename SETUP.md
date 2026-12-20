# Installing MicSlash with an AI agent

These instructions are for a coding agent, such as Claude Code or Codex, that installs MicSlash on the user's Mac. People can follow them too; the [README](README.md#installation) has the short version.

## Rules

- Install only from this repository's [releases](https://github.com/okradze/micslash/releases) or from its source. Never use mirrors or other download links.
- Verify the checksum before copying anything into Applications. Stop if it doesn't match.
- Never remove the quarantine attribute, run `spctl`, or change Gatekeeper or other security settings. If macOS blocks the app, the user approves it in System Settings.
- Don't change MicSlash settings, the shortcut, launch at login or mute on startup unless the user asks.
- Quit a running MicSlash normally. Don't use `kill` or `pkill`: a forced quit skips the cleanup that unmutes microphones.
- Ask the user before replacing an existing copy in `/Applications`.

## 1. Check the Mac

```sh
sw_vers -productVersion
uname -m
```

MicSlash needs macOS 13 or later. It runs on Apple silicon (`arm64`) and Intel (`x86_64`).

## 2. Download and verify the release

```sh
work=$(mktemp -d)
cd "$work"
curl -fLO https://github.com/okradze/micslash/releases/latest/download/MicSlash.dmg
curl -fLO https://github.com/okradze/micslash/releases/latest/download/SHA256SUMS
shasum -a 256 -c SHA256SUMS --ignore-missing
```

The last command must print `MicSlash.dmg: OK`. If the download fails because the repository is private or has no published release, use `gh release download --repo okradze/micslash --pattern MicSlash.dmg --pattern SHA256SUMS` when the GitHub CLI is signed in, or build from source in step 5.

## 3. Install

If MicSlash is running, quit it first. macOS may ask the user to let the terminal control MicSlash.

```sh
osascript -e 'tell application id "com.okradze.micslash" to quit' 2>/dev/null || true
```

Then copy the app from the disk image. Remove an existing copy only after the user agrees, so no files from an older version stay behind.

```sh
mount=$(mktemp -d)
hdiutil attach -nobrowse -readonly -mountpoint "$mount" MicSlash.dmg
rm -rf /Applications/MicSlash.app
ditto "$mount/MicSlash.app" /Applications/MicSlash.app
hdiutil detach "$mount"
plutil -extract CFBundleShortVersionString raw /Applications/MicSlash.app/Contents/Info.plist
```

## 4. Open MicSlash

```sh
open /Applications/MicSlash.app
```

Preview releases are ad hoc signed and not notarized, so macOS may block the first launch. Tell the user to open **System Settings > Privacy & Security**, scroll to the message about MicSlash, click **Open Anyway** and confirm. Then open the app again.

When MicSlash runs, a microphone appears in the menu bar. Settings open on first launch if the shortcut can't be registered.

## 5. Build from source instead

Use this when there is no published release or the user prefers a local build. It needs Git and the Xcode Command Line Tools with Swift 6 (`xcode-select --install`). Quit a running MicSlash as in step 3 before you copy the new build.

```sh
git clone https://github.com/okradze/micslash.git
cd micslash
./scripts/build.sh
rm -rf /Applications/MicSlash.app
ditto dist/MicSlash.app /Applications/MicSlash.app
open /Applications/MicSlash.app
```

A local build isn't quarantined, so Gatekeeper doesn't block it.

## 6. Report back

Tell the user which version you installed, where it came from (release or source), whether the checksum matched, and whether they still need to approve the app in System Settings. Mention that the default shortcut is **Command + Shift + M** and that Settings are in the menu bar menu.

## Uninstall

Quit MicSlash from its menu so it unmutes the microphones it muted, then delete `/Applications/MicSlash.app`. To remove its preferences as well, run `defaults delete com.okradze.micslash`. If **Launch at login** was on, turn it off in Settings before deleting the app.
