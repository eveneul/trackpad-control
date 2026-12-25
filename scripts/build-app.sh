#!/bin/bash
# build/TrackpadControl.app 을 만든다
set -euo pipefail
cd "$(dirname "$0")/.."
APP=build/TrackpadControl.app
rm -rf "$APP" build/AppIcon.iconset
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -O -target arm64-apple-macos14.0 app/*.swift -o "$APP/Contents/MacOS/TrackpadControl" &
compile=$!
swiftc scripts/make-icon.swift -o build/make-icon
build/make-icon build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
wait $compile

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>com.eveneul.trackpad-control</string>
    <key>CFBundleName</key><string>Trackpad Control</string>
    <key>CFBundleExecutable</key><string>TrackpadControl</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.1</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>LSMultipleInstancesProhibited</key><true/>
</dict>
</plist>
PLIST

# 전용 인증서가 있으면 그것으로, 없으면 임시 서명 (임시 서명은 빌드할 때마다 권한이 풀릴 수 있음)
IDENTITY="Trackpad Control Dev"
if ! security find-identity -p codesigning | grep -qF "\"$IDENTITY\""; then
    echo "전용 인증서가 없어 임시 서명을 사용합니다. scripts/make-signing-cert.sh 를 먼저 실행하세요"
    IDENTITY="-"
fi
codesign --force --sign "$IDENTITY" "$APP"
echo "완성: $APP"
