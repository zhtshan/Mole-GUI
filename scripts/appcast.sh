#!/bin/bash
# Writes the appcast for one architecture's Burrow-<arch>.zip, signed with the Sparkle key in the
# login Keychain (made once with generate_keys). Upload it with the release: every installed Burrow
# reads releases/latest/download/<its appcast> (arm64: appcast.xml, x86_64: appcast-x86_64.xml,
# universal: appcast-universal.xml; set in bundle.sh) and updates itself from it.
# Usage: scripts/appcast.sh [arm64|x86_64|universal] [build dir]   (defaults: arm64, build/)
set -euo pipefail

cd "$(dirname "$0")/.."
VERSION="$(cat VERSION)"
ARCH="${1:-arm64}"
OUT="${2:-build}"
ZIP="$OUT/Burrow-$ARCH.zip"
FEED="appcast-$ARCH.xml"
if [[ "$ARCH" == arm64 ]]; then FEED=appcast.xml; fi
SIGN="$(find .build/artifacts -path '*Sparkle/bin/sign_update' | head -1)"
# CI passes the exported private key (generate_keys -x) in SPARKLE_ED_KEY instead of the Keychain.
if [[ -n "${SPARKLE_ED_KEY:-}" ]]; then
    SIGNATURE="$(printf '%s' "$SPARKLE_ED_KEY" | "$SIGN" --ed-key-file - "$ZIP")"
else
    SIGNATURE="$("$SIGN" "$ZIP")"   # sparkle:edSignature="…" length="…"
fi

cat > "$OUT/$FEED" <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Burrow</title>
    <item>
      <title>Burrow $VERSION</title>
      <pubDate>$(LC_ALL=C date -u "+%a, %d %b %Y %H:%M:%S +0000")</pubDate>
      <sparkle:version>$VERSION</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>26.0</sparkle:minimumSystemVersion>
      <link>https://github.com/zhtshan/Mole-GUI/releases/tag/v$VERSION</link>
      <enclosure url="https://github.com/zhtshan/Mole-GUI/releases/download/v$VERSION/Burrow-$ARCH.zip"
                 type="application/octet-stream" $SIGNATURE />
    </item>
  </channel>
</rss>
XML
echo "Wrote $OUT/$FEED for $VERSION ($ARCH)"
