# Releasing MicSlash

## Local package

Use macOS with Swift 6 and Xcode. From the repository root, run

```sh
swift format lint --strict --recursive Sources Tests
./scripts/test.sh
VERSION=0.1.0 BUILD_NUMBER=1 ./scripts/build.sh
./scripts/package.sh
(cd dist && shasum -a 256 -c SHA256SUMS)
```

Packaging uses a copy of `dist/MicSlash.app` and preserves its ad hoc signature.
The DMG contains the app and a link to Applications. The ZIP contains only the app.
If `hdiutil create` reports no available or configured device, the script builds an HFS+ image
with `makehybrid` and converts it to a compressed DMG.

## Optional signing

Restrict the GitHub `release` environment to trusted version tags. Store secrets
there. With no secrets the workflow creates an ad hoc test build. Incomplete
credentials stop the release.

| Mode | Required secrets |
| --- | --- |
| Developer ID | `CERTIFICATE_BASE64` (PKCS#12 certificate and private key), `CERTIFICATE_PASSWORD`, `SIGNING_IDENTITY` (full Developer ID Application name) |
| Notarized | All signing secrets plus `APPLE_ID`, `APPLE_TEAM_ID` and `APPLE_APP_SPECIFIC_PASSWORD` |

The runner imports the identity into a temporary keychain for signing. With
notarization enabled, it submits the signed app to Apple and staples the ticket
before creating the ZIP and DMG. It then signs and notarizes the DMG and
generates checksums for the final files.

## Draft release

1. Update [the changelog](../CHANGELOG.md) and review the commit to release.
2. Push a new tag such as `v0.1.0`. Use three numeric components without leading
   zeros. The workflow derives `VERSION` from the tag and uses the workflow run
   number for `BUILD_NUMBER`.
3. The workflow runs lint, tests and the build, then checks the bundle ID,
   versions and both architectures. It creates a draft with generated notes,
   signing status, `MicSlash.dmg`, `MicSlash.zip` and `SHA256SUMS`.
4. Review the notes against the changelog and verify both downloaded files with
   `shasum -a 256 -c SHA256SUMS`. Check the DMG layout and signing status before
   public distribution. Publication is manual.

## Homebrew cask

Users install with `brew install --cask okradze/tap/micslash` from [okradze/homebrew-tap](https://github.com/okradze/homebrew-tap).

Each release draft includes a generated `micslash.rb`. Unless the release is notarized, the cask clears the app's quarantine flag in `postflight_steps` and explains why in a caveat. [`install.sh`](../install.sh) does the same for `curl` installs by verifying `SHA256SUMS` and the code signature. Drop both once releases are notarized. When you publish the release, the Update Homebrew tap workflow copies that file to `Casks/micslash.rb` in the tap.

The workflow needs a `HOMEBREW_TAP_TOKEN` secret: a fine-grained token with Contents read and write access to `okradze/homebrew-tap` only. Without it, the workflow skips the update with a warning, and you copy the file by hand.

To generate the cask locally after packaging, run `./scripts/cask.sh owner/repository`, adding `--notarized` for a notarized build.
