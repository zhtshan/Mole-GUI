#!/bin/bash
# Builds Burrow.app: the release binary, the bundled Mole engine and the icon, signed with the
# "Burrow Self-Signed" certificate when a keychain has it (ad-hoc otherwise; scripts/sign-identity.sh).
# Usage: scripts/bundle.sh [arm64|x86_64|universal] [output dir]   (defaults: arm64, build/)
# Each architecture reads its own appcast, so an update keeps the architecture the user picked.
set -euo pipefail

cd "$(dirname "$0")/.."
ARCH="${1:-arm64}"
OUT="${2:-build}"
APP="$OUT/Burrow.app"
VERSION="$(cat VERSION 2>/dev/null || echo 0.1.0)"
MOLE_VERSION="$(cat Vendor/mole/VERSION)"

case "$ARCH" in
    arm64) ARCHS=(arm64); FEED=appcast.xml ;;   # what every copy before the split reads
    x86_64) ARCHS=(x86_64); FEED=appcast-x86_64.xml ;;
    universal) ARCHS=(arm64 x86_64); FEED=appcast-universal.xml ;;
    *) echo "Unknown architecture: $ARCH (arm64, x86_64 or universal)" >&2; exit 1 ;;
esac
# Copy each binary out right away: some SwiftPM versions build every architecture into the same folder.
BINS=()
TMPBIN="$(mktemp -d)"
for a in "${ARCHS[@]}"; do
    swift build -c release --arch "$a"
    BIN="$(swift build -c release --arch "$a" --show-bin-path)/Burrow"   # Sparkle.framework beside it is universal
    cp "$BIN" "$TMPBIN/Burrow-$a"
    BINS+=("$TMPBIN/Burrow-$a")
done

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
lipo -create "${BINS[@]}" -output "$APP/Contents/MacOS/Burrow"
rm -rf "$TMPBIN"
mkdir -p "$APP/Contents/Frameworks"
ditto "$(dirname "$BIN")/Sparkle.framework" "$APP/Contents/Frameworks/Sparkle.framework"
cp -R Vendor/mole "$APP/Contents/Resources/mole"
# Mole runs bin/analyze-go and bin/status-go: arm64 in Vendor/mole, Intel beside them as *-x86_64.
for go in "$APP/Contents/Resources/mole/bin/"{analyze,status}-go; do
    case "$ARCH" in
        x86_64) mv "$go-x86_64" "$go" ;;
        universal) lipo -create "$go" "$go-x86_64" -output "$go.fat"; mv "$go.fat" "$go"; rm "$go-x86_64" ;;
        arm64) rm "$go-x86_64" ;;
    esac
done
cp LICENSE "$APP/Contents/Resources/LICENSE"
# SwiftUI looks strings up in Bundle.main, so the translation table goes next to the app's resources.
mkdir -p "$APP/Contents/Resources/zh-Hans.lproj"
cp Localization/zh-Hans.lproj/*.strings "$APP/Contents/Resources/zh-Hans.lproj/"

# Icon: render once, then build the .icns with every size macOS asks for.
ICONSET="$(mktemp -d)/Burrow.iconset"
mkdir -p "$ICONSET"
swift scripts/make-icon.swift "$ICONSET/icon_1024.png"
swift scripts/make-icon.swift "$ICONSET/small_1024.png" small   # fewer rings for 16 and 32 px
for s in 16 32 128 256 512; do
    src="$ICONSET/icon_1024.png"; [ $s -le 32 ] && src="$ICONSET/small_1024.png"
    sips -z $s $s "$src" --out "$ICONSET/icon_${s}x${s}.png" > /dev/null
    src="$ICONSET/icon_1024.png"; [ $s -eq 16 ] && src="$ICONSET/small_1024.png"
    sips -z $((s * 2)) $((s * 2)) "$src" --out "$ICONSET/icon_${s}x${s}@2x.png" > /dev/null
done
rm "$ICONSET/icon_1024.png" "$ICONSET/small_1024.png"
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/Burrow.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Burrow</string>
    <key>CFBundleDisplayName</key><string>Burrow</string>
    <key>CFBundleIdentifier</key><string>uz.khan.burrow</string>
    <key>CFBundleExecutable</key><string>Burrow</string>
    <key>CFBundleIconFile</key><string>Burrow</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>MoleVersion</key><string>$MOLE_VERSION</string>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hans</string></array>
    <key>NSAppleEventsUsageDescription</key><string>Mole asks System Events for your login items to check them during Optimize.</string>
    <key>LSMinimumSystemVersion</key><string>26.0</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSHumanReadableCopyright</key><string>GPL-3.0. Engine: Mole by tw93.</string>
    <key>SUFeedURL</key><string>https://github.com/zhtshan/Mole-GUI/releases/latest/download/$FEED</string>
    <key>SUPublicEDKey</key><string>jd4Ug8REuy4i41WXfTmilps/llO+CTFmJk/lK5yFBuA=</string>
    <key>SUEnableAutomaticChecks</key><true/>
    <key>SUAutomaticallyUpdate</key><true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign "$(scripts/sign-identity.sh)" "$APP"
echo "Built $APP for $ARCH ($(du -sh "$APP" | cut -f1))"
