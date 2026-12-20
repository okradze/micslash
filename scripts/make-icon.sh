#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
variant=${1:-dark}
if [[ $# -gt 1 || ! $variant =~ ^(light|dark|red|coral|silver|indigo)$ ]]; then
    echo "Usage: $0 [light | dark | red | coral | silver | indigo]" >&2
    exit 2
fi
export CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache"
mkdir -p "$CLANG_MODULE_CACHE_PATH"
work=$(mktemp -d "$PWD/.build/icon.XXXXXX")
trap 'rm -rf "$work"' EXIT
xcrun swiftc -O -swift-version 6 -warnings-as-errors -target "$(uname -m)-apple-macosx13.0" \
    scripts/AppIcon.swift -o "$work/app-icon"
"$work/app-icon" "$variant" "$work"
cp "$work/AppIcon.icns" Sources/MicSlash/Resources/AppIcon.icns
cp "$work/icon.png" docs/images/icon.png
echo "Wrote Sources/MicSlash/Resources/AppIcon.icns and docs/images/icon.png"
