#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

export CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache"
mkdir -p "$CLANG_MODULE_CACHE_PATH"

if [[ ${MICSLASH_STANDALONE:-0} != 1 ]] && xcrun --find xctest >/dev/null 2>&1; then
    exec swift test -Xswiftc -warnings-as-errors "$@"
fi

if (( $# )); then
    echo "SwiftPM test arguments require full Xcode." >&2
    exit 2
fi

work=$(mktemp -d "$PWD/.build/controller-tests.XXXXXX")
trap 'rm -rf "$work"' EXIT
swiftc -parse-as-library -swift-version 6 -warnings-as-errors \
    -target "$(uname -m)-apple-macosx13.0" -D MICSLASH_STANDALONE \
    Sources/MicSlash/App/Hotkey.swift Sources/MicSlash/Audio/{Models,Controller}.swift Tests/MicSlashTests/*.swift \
    -o "$work/controller-tests"
"$work/controller-tests"
