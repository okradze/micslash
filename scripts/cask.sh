#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
repo=${1:?Provide the GitHub owner/repository}
[[ $repo =~ ^[a-zA-Z0-9_.-]+/[a-zA-Z0-9_.-]+$ ]] || exit 2
version=$(plutil -extract CFBundleShortVersionString raw dist/MicSlash.app/Contents/Info.plist)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
hash=$(shasum -a 256 dist/MicSlash.dmg | cut -d ' ' -f1)
sed -e "s|@REPOSITORY@|$repo|g" -e "s/@VERSION@/$version/g" -e "s/@DMG_SHA256@/$hash/g" \
    packaging/micslash.rb.in > dist/micslash.rb
