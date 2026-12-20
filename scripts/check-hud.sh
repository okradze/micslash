#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache"
mkdir -p "$CLANG_MODULE_CACHE_PATH"
swiftc -O -parse-as-library -swift-version 6 -warnings-as-errors \
    -target "$(uname -m)-apple-macosx13.0" -D MICSLASH_STANDALONE \
    Sources/MicSlash/Audio/{Models,Controller}.swift Tests/MicSlashTests/TestAudio.swift \
    Sources/MicSlash/App/{Hotkey,Preferences}.swift Sources/MicSlash/UI/*.swift \
    scripts/CheckHUD.swift -o .build/check-hud
.build/check-hud
