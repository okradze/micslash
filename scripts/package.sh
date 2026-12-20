#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

mode=${1:-}
if [[ $# -gt 1 || ( -n $mode && $mode != --sign && $mode != --notarize ) ]]; then
    echo "Usage: $0 [--sign | --notarize]" >&2
    exit 2
fi
if [[ ! -d dist/MicSlash.app ]]; then
    echo "Missing dist/MicSlash.app. Run ./scripts/build.sh first." >&2
    exit 1
fi

work=$(mktemp -d dist/.package.XXXXXX)
trap 'rm -rf "$work"' EXIT
stage="$work/MicSlash"
app="$stage/MicSlash.app"
dmg="$work/MicSlash.dmg"

sign_artifact() {
    local target=$1
    shift
    codesign --force --timestamp --keychain "${SIGNING_KEYCHAIN:?}" \
        --sign "${SIGNING_IDENTITY:?}" "$@" "$target"
    codesign --verify --strict --verbose "$target"
    if [[ $mode == --notarize ]]; then
        ./scripts/notarize.sh "$target"
    fi
}

mkdir "$stage"
ditto dist/MicSlash.app "$app"
if [[ -n $mode ]]; then
    sign_artifact "$app" --options runtime
fi
ditto -c -k --keepParent "$app" "$work/MicSlash.zip"
ln -s /Applications "$stage/Applications"

if ! hdiutil create -volname MicSlash -srcfolder "$stage" -fs HFS+ -format UDZO \
    "$dmg" 2>"$work/create.log"; then
    cat "$work/create.log" >&2
    grep -Eqi 'no device available|device not configured' "$work/create.log" || exit 1
    echo "Retrying with an HFS+ image that needs no mount." >&2
    hdiutil makehybrid -hfs -hfs-volume-name MicSlash -o "$work/stage.dmg" "$stage"
    hdiutil convert "$work/stage.dmg" -format UDZO -ov -o "$dmg"
fi
if [[ -n $mode ]]; then
    sign_artifact "$dmg"
fi

(cd "$work" && shasum -a 256 MicSlash.dmg MicSlash.zip > SHA256SUMS)
mv "$dmg" "$work/MicSlash.zip" "$work/SHA256SUMS" dist/
