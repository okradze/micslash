#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache"
mkdir -p "$CLANG_MODULE_CACHE_PATH" dist
work=$(mktemp -d "$PWD/.build/build.XXXXXX")
trap 'rm -rf "$work"' EXIT
app="$work/MicSlash.app"
contents="$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"
cp Sources/MicSlash/Resources/AppIcon.icns "$contents/Resources/"
cp Sources/MicSlash/Resources/Info.plist "$contents/"
plutil -replace CFBundleShortVersionString -string "${VERSION:-0.1.5}" "$contents/Info.plist"
plutil -replace CFBundleVersion -string "${BUILD_NUMBER:-6}" "$contents/Info.plist"

for arch in arm64 x86_64; do
    xcrun swiftc -O -whole-module-optimization -parse-as-library -swift-version 6 \
        -warnings-as-errors -module-name MicSlash -target "$arch-apple-macosx13.0" \
        Sources/MicSlash/{App,Audio,UI}/*.swift -o "$work/$arch"
done
binary="$contents/MacOS/MicSlash"
lipo -create "$work/arm64" "$work/x86_64" -output "$binary"
lipo "$binary" -verify_arch arm64 x86_64

minimum=$(plutil -extract LSMinimumSystemVersion raw "$contents/Info.plist")
if [[ "$minimum" != 13.0 ]]; then
    echo "Expected macOS 13.0 in Info.plist, found $minimum" >&2
    exit 1
fi

for arch in arm64 x86_64; do
    target=$(xcrun vtool -arch "$arch" -show-build "$binary" | awk '$1 == "minos" { print $2 }')
    if [[ "$target" != "$minimum" ]]; then
        echo "Expected macOS $minimum for $arch, found ${target:-no deployment target}" >&2
        exit 1
    fi
done

codesign --force --sign - "$app"
codesign --verify --strict "$app"
rm -rf dist/MicSlash.app
mv "$app" dist/
echo "Built dist/MicSlash.app"
