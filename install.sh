#!/bin/sh
# Usage: curl -fsSL https://raw.githubusercontent.com/okradze/micslash/main/install.sh | sh
set -eu

REPO=okradze/micslash
APPS=${MICSLASH_APPDIR:-/Applications}
APP="$APPS/MicSlash.app"

fail() {
    echo "MicSlash: $1" >&2
    exit 1
}

[ "$(uname -s)" = Darwin ] || fail "MicSlash runs on macOS only."

major=$(sw_vers -productVersion | cut -d. -f1)
[ "$major" -ge 13 ] || fail "MicSlash needs macOS 13 or later."

work=$(mktemp -d)
mount="$work/mount"
cleanup() {
    [ -d "$mount" ] && hdiutil detach -quiet "$mount" 2>/dev/null || true
    rm -rf "$work"
}
trap cleanup EXIT INT TERM

base="https://github.com/$REPO/releases/latest/download"
echo "Downloading MicSlash..."
curl -fL --progress-bar -o "$work/MicSlash.dmg" "$base/MicSlash.dmg" || fail "the download failed."
curl -fsSL -o "$work/SHA256SUMS" "$base/SHA256SUMS" || fail "couldn't download SHA256SUMS."

expected=$(awk '$2 == "MicSlash.dmg" { print $1 }' "$work/SHA256SUMS")
actual=$(shasum -a 256 "$work/MicSlash.dmg" | cut -d' ' -f1)
[ -n "$expected" ] && [ "$expected" = "$actual" ] || fail "the checksum doesn't match. Nothing was installed."

mkdir "$mount"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$mount" "$work/MicSlash.dmg" || fail "couldn't open the disk image."
[ -d "$mount/MicSlash.app" ] || fail "the disk image has no MicSlash.app."

codesign --verify --deep --strict "$mount/MicSlash.app" || fail "the app's signature is invalid."
identifier=$(defaults read "$mount/MicSlash.app/Contents/Info" CFBundleIdentifier)
[ "$identifier" = com.okradze.micslash ] || fail "unexpected bundle identifier $identifier."
version=$(defaults read "$mount/MicSlash.app/Contents/Info" CFBundleShortVersionString)

# A normal quit unmutes the microphones MicSlash muted. Never force quit it.
if pgrep -x MicSlash >/dev/null; then
    echo "Quitting MicSlash..."
    osascript -e 'tell application id "com.okradze.micslash" to quit' >/dev/null 2>&1 || true

    tries=0
    while pgrep -x MicSlash >/dev/null; do
        tries=$((tries + 1))
        [ "$tries" -le 20 ] || fail "MicSlash is still running. Quit it from its menu and try again."
        sleep 0.5
    done
fi

mkdir -p "$APPS"
rm -rf "$APP"
ditto "$mount/MicSlash.app" "$APP" || fail "couldn't copy MicSlash to $APPS."

echo "Installed MicSlash $version in $APPS."
[ -n "${MICSLASH_NO_OPEN:-}" ] || open "$APP"
