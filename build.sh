#!/bin/zsh
# Usage: ./build.sh            build "Space Recorder.app" here
#        ./build.sh install    build, then copy it to /Applications
# SIGN_ID picks the signing identity ("-" for ad-hoc).
set -e
cd "${0:A:h}"
APP="Space Recorder.app"
BUILD=$(mktemp -d)
trap 'rm -rf "$BUILD"' EXIT

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swift Tools/MakeIcon.swift "$BUILD/AppIcon.iconset"
iconutil -c icns "$BUILD/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>SpaceRecorder</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleIdentifier</key><string>local.spacerecorder</string>
    <key>CFBundleName</key><string>Space Recorder</string>
    <key>CFBundleDisplayName</key><string>Space Recorder</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.2</string>
    <key>CFBundleVersion</key><string>3</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>NSMicrophoneUsageDescription</key><string>Space Recorder uses the microphone only while you are recording.</string>
</dict>
</plist>
PLIST

swiftc -O -swift-version 5 -target "$(uname -m)-apple-macos13.0" Sources/*.swift \
    -o "$APP/Contents/MacOS/SpaceRecorder"

# A real certificate lets macOS remember the microphone permission across rebuilds.
if [[ -z "$SIGN_ID" ]]; then
    SIGN_ID=$(security find-identity -v -p codesigning | awk '/Apple Development/ {print $2; exit}')
fi
codesign --force --sign "${SIGN_ID:--}" "$APP"

if [[ "$1" == install ]]; then
    rm -rf "/Applications/$APP"
    ditto "$APP" "/Applications/$APP"
    echo "Installed /Applications/$APP"
else
    echo "Built $PWD/$APP"
fi
