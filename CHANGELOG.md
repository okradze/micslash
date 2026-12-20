# Changelog

## 0.1.5

- On first launch, open Settings with a welcome note that MicSlash runs in the menu bar.
- Size the Settings window to its content every time it opens.
- Install with `curl -fsSL https://raw.githubusercontent.com/okradze/micslash/main/install.sh | sh`. The script checks the checksum and signature.
- The Homebrew cask clears the quarantine flag so unnotarized builds open without a Gatekeeper prompt.

## 0.1.4

- Show and mute physical microphones only. Hide virtual and aggregate inputs.
- Redesign Settings as one window with grouped switches and a Feedback section.
- Remember whether you were muted and mute again on the next launch. Remove **Mute on startup**.
- Play the toggle sound on every press, even when toggling quickly.
- Draw the menu bar microphone 5% smaller.
- Install with Homebrew: `brew install --cask okradze/tap/micslash`. Replace the agent setup guide with simpler README steps.

## 0.1.3 (local preview)

- Unmute the microphones MicSlash muted when it quits.
- Use **Command + Shift + M** (⇧⌘M) on first launch and after Reset. Keep saved shortcuts.
- Handle shortcut presses in Settings and the open status menu. Renew the global shortcut after wake.
- Test shortcuts without changing microphone state.
- Skip the Teams computer audio driver, including previously selected copies.
- Show a larger, static outline microphone for one second in a translucent square centered 20% above the bottom of the display.
- Use outline icons for the app and menu bar and support more input devices.

## 0.1.1 (local preview)

- Keep a secondary Teams computer-audio input from blocking microphone toggles.
- Name the live or unverified input when showing a warning.
- Toggle on key press. Ignore repeats until release.
- Dismiss the status panel on time even if an audio notification arrives.

## 0.1.0 (unreleased)

Planned for the first release on macOS 13 and later.

- Toggle native mute on supported inputs and exclude individual microphones.
- Customize the microphone shortcut.
- See the mute state in an on-screen indicator.
- Choose whether to mute on startup and whether to launch at login.
