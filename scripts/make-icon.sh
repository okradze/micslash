#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
variant=${1:-violet}
if [[ $# -gt 1 || ! $variant =~ ^(light|dark|red|coral|silver|indigo|iris|violet|plum)$ ]]; then
    echo "Usage: $0 [light | dark | red | coral | silver | indigo | iris | violet | plum]" >&2
    exit 2
fi
export CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache"
mkdir -p "$CLANG_MODULE_CACHE_PATH"
work=$(mktemp -d "$PWD/.build/icon.XXXXXX")
trap 'rm -rf "$work"' EXIT
cp scripts/AppIcon.swift "$work/main.swift"
xcrun swiftc -O -swift-version 6 -warnings-as-errors -target "$(uname -m)-apple-macosx13.0" \
    "$work/main.swift" Sources/MicSlash/UI/MicrophoneGlyph.swift -o "$work/app-icon"
"$work/app-icon" "$variant" "$work"
cp "$work/AppIcon.icns" Sources/MicSlash/Resources/AppIcon.icns
cp "$work/icon.png" docs/images/icon.png
echo "Wrote Sources/MicSlash/Resources/AppIcon.icns and docs/images/icon.png"
