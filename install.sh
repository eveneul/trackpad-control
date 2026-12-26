#!/bin/bash
# Trackpad Control을 이 맥에서 빌드해 설치한다. 다시 실행하면 최신 버전으로 바뀐다
#   curl -fsSL https://raw.githubusercontent.com/eveneul/trackpad-control/main/install.sh | bash
# 내려받은 소스 폴더 안에서 실행하면 그 소스를 쓴다. --no-open: 설치한 뒤 앱을 열지 않는다
set -euo pipefail

fail() { echo "설치 중단: $1" >&2; exit 1; }

# 방금 종료한 앱은 macOS가 정리를 마칠 때까지 열리지 않을 수 있어 몇 번 더 시도한다
open_app() {
    for _ in 1 2 3 4 5; do
        open "$1" 2>/dev/null && return
        sleep 1
    done
    echo "앱을 열지 못했습니다. 직접 여세요: open $1" >&2
}

# 끝까지 내려받은 뒤에만 실행되도록 함수로 감싼다
main() {
    local app=/Applications/TrackpadControl.app id=com.eveneul.trackpad-control
    local source="" script="${BASH_SOURCE[0]:-}"

    [ "$(uname -s)" = Darwin ] || fail "macOS에서만 쓸 수 있습니다"
    [ "$(uname -m)" = arm64 ] || fail "Apple Silicon 맥이 필요합니다"
    [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 14 ] || fail "macOS 14 이상이 필요합니다"
    xcode-select -p >/dev/null 2>&1 \
        || fail "Command Line Tools가 필요합니다. xcode-select --install 로 설치한 뒤 다시 실행하세요"

    if [ -n "$script" ] && [ -f "$(dirname "$script")/scripts/build-app.sh" ]; then
        source="$(cd "$(dirname "$script")" && pwd)"
    else
        TMP="$(mktemp -d)"
        trap 'rm -rf "$TMP"' EXIT
        source="$TMP/trackpad-control"
        echo "소스를 내려받는 중"
        git clone --quiet --depth 1 https://github.com/eveneul/trackpad-control.git "$source"
    fi

    "$source/scripts/make-signing-cert.sh" </dev/null
    echo "빌드하는 중 (1분쯤 걸릴 수 있음)"
    "$source/scripts/install.sh" </dev/null

    # 이전 버전이 켜져 있으면 끄고 새 버전으로 바꾼다
    if pgrep -x TrackpadControl >/dev/null; then
        osascript -e "tell application id \"$id\" to quit" >/dev/null 2>&1 || true
        for _ in {1..20}; do pgrep -x TrackpadControl >/dev/null || break; sleep 0.25; done
        open_app "$app"
    elif [ "${1:-}" != --no-open ]; then
        open_app "$app"
    fi
    echo "완료: 메뉴바에서 Trackpad Control 아이콘을 누르세요"
}

main "$@"
