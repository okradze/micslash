#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
repo=${1:?Provide the GitHub owner/repository}
notarized=${2:-}
[[ $repo =~ ^[a-zA-Z0-9_.-]+/[a-zA-Z0-9_.-]+$ ]] || exit 2
version=$(plutil -extract CFBundleShortVersionString raw dist/MicSlash.app/Contents/Info.plist)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
hash=$(shasum -a 256 dist/MicSlash.dmg | cut -d ' ' -f1)
postflight=$(mktemp)
trap 'rm -f "$postflight"' EXIT

if [[ $notarized != --notarized ]]; then
    cat > "$postflight" <<'CASK'

  # Unnotarized builds need their quarantine flag cleared, or Gatekeeper refuses them.
  postflight_steps do
    run "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", "{{appdir}}/MicSlash.app"]
  end
CASK
fi

sed -e "s|@REPOSITORY@|$repo|g" -e "s/@VERSION@/$version/g" -e "s/@DMG_SHA256@/$hash/g" \
    -e "/@POSTFLIGHT@/{r $postflight" -e "d;}" packaging/micslash.rb.in | sed '$d' > dist/micslash.rb

if [[ $notarized != --notarized ]]; then
    printf '\n  caveats "%s"\n' "MicSlash isn't notarized. This cask clears its quarantine flag so macOS opens it." \
        >> dist/micslash.rb
fi

echo end >> dist/micslash.rb
