#!/bin/bash
set -euo pipefail

if [[ $# -ne 1 || ! -e $1 || ( $1 != *.app && $1 != *.dmg ) ]]; then
    echo "Usage: $0 path/to/MicSlash.app|path/to/MicSlash.dmg" >&2
    exit 2
fi
target=$1
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

upload=$target
if [[ $target == *.app ]]; then
    upload="$work/MicSlash.zip"
    ditto -c -k --keepParent "$target" "$upload"
fi

xcrun notarytool submit "$upload" --wait --output-format json \
    --apple-id "${APPLE_ID:?}" --team-id "${APPLE_TEAM_ID:?}" \
    --password "${APPLE_APP_SPECIFIC_PASSWORD:?}" | tee "$work/result.json"
[[ $(plutil -extract status raw "$work/result.json") == Accepted ]]
xcrun stapler staple "$target"
xcrun stapler validate "$target"
