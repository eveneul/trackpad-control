#!/bin/bash
# 앱을 빌드해 응용 프로그램 폴더에 설치한다
set -euo pipefail
cd "$(dirname "$0")/.."
ID=com.eveneul.trackpad-control
DEST=/Applications/TrackpadControl.app

# 이름만 같은 다른 앱을 덮어쓰지 않는다
if [ -e "$DEST" ] && [ "$(defaults read "$DEST/Contents/Info" CFBundleIdentifier 2>/dev/null)" != "$ID" ]; then
    echo "중단: $DEST 는 다른 앱입니다"
    exit 1
fi
./scripts/build-app.sh
rm -rf "$DEST"
ditto build/TrackpadControl.app "$DEST"
codesign --verify --strict "$DEST"
echo "설치됨: $DEST"
