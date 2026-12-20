#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
repo=${1:?Provide the GitHub owner/repository}
notarized=${2:-}
[[ $repo =~ ^[a-zA-Z0-9_.-]+/[a-zA-Z0-9_.-]+$ ]] || exit 2
version=$(plutil -extract CFBundleShortVersionString raw dist/MicSlash.app/Contents/Info.plist)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
hash=$(shasum -a 256 dist/MicSlash.dmg | cut -d ' ' -f1)
sed -e "s|@REPOSITORY@|$repo|g" -e "s/@VERSION@/$version/g" -e "s/@DMG_SHA256@/$hash/g" \
    packaging/micslash.rb.in | sed '$d' > dist/micslash.rb

if [[ $notarized != --notarized ]]; then
    caveat="MicSlash isn't notarized yet. If macOS blocks it, open System Settings > Privacy & Security"
    printf '\n  caveats "%s and click Open Anyway."\n' "$caveat" >> dist/micslash.rb
fi

echo end >> dist/micslash.rb
