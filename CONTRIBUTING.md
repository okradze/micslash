# Contributing to MicSlash

Use Xcode with Swift 6. Open `MicSlash.xcodeproj` for the app and `Package.swift` for the tests. Keep the app native to macOS 13 and later, with no third-party dependencies. The bundle identifier is `com.okradze.micslash`.

## Check your changes

Format the Swift files you edit with `swift format`. From the project root, run the following checks.

```sh
swift format lint --recursive Sources Tests
./scripts/test.sh
./scripts/build.sh
```

The build produces `dist/MicSlash.app`. Use `./scripts/package.sh` to package it locally.

Use simulated inputs in tests so they leave real microphones and system settings untouched. For mute changes, cover supported, unsupported, and excluded inputs.

When sharing a change, describe the user-visible effect and how you tested it. Follow the [security reporting guidance](SECURITY.md) for sensitive issues.
