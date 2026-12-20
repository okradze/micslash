# MicSlash

A native macOS 13+ menu bar utility. Use Swift 6, AppKit and Core Audio. Keep the bundle identifier `com.okradze.micslash` and both Mac architectures.

## Changes

- Follow the Swift API Design Guidelines. Keep comments short and explain only non-obvious decisions.
- Use blank lines between methods and between logical steps within a method.
- Avoid em dashes in documentation and code comments.
- Keep UI state on the main actor. Keep Core Audio pointer handling inside the backend.
- Avoid new dependencies, polling, microphone capture and background networking.
- Add new Swift files to the Xcode target and the relevant build scripts. Keep the Swift package usable.
- Clicking the menu bar icon opens the menu. Only the shortcut or an explicit menu command toggles audio.
- Read back native mute state. Never display verified mute while any managed input is unverified.
- Do not change real audio devices, login settings or signing credentials during automated tests.

## Verification

Run these commands from the project root on macOS.

```sh
swift format lint --strict --recursive Sources Tests scripts/CheckHUD.swift
MICSLASH_STRESS=1 ./scripts/test.sh
./scripts/check-hud.sh
./scripts/build.sh
./scripts/package.sh
hdiutil verify dist/MicSlash.dmg
(cd dist && shasum -a 256 -c SHA256SUMS)
```

Use [architecture](docs/architecture.md), [testing](docs/testing.md) and [release instructions](docs/releasing.md) for context. Report skipped checks. Keep builds local unless publication is explicitly requested.
