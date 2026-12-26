# Trackpad Control

맥북 트랙패드로 화면 밝기와 볼륨을 조절하고, 탭으로 자주 쓰는 기능을 실행하는 메뉴바 앱입니다.

## 사용법

단축키를 **누른 채** 트랙패드를 씁니다. 처음에는 커맨드(⌘)이고, 설정에서 바꿀 수 있습니다.

### 위아래로 움직이기

| 위치 | 조절 대상 |
|---|---|
| 왼쪽 | 내장 화면 밝기 (최소 5%) |
| 오른쪽 | 지금 소리가 나오는 기기의 볼륨 |
| 가운데 | 아무 일도 하지 않음 |

### 탭하기

한 손가락으로 가볍게 탭합니다. 위치는 상관없습니다. 한 번 탭과 두 번 탭에 다음 동작을 하나씩 지정할 수 있습니다.

| 동작 | 설명 |
|---|---|
| 음소거 | 켜고 끄기 |
| 영역 스크린샷 | ⇧⌘5의 옵션에서 고른 위치(클립보드 또는 폴더)에 저장 |
| 앱 열기 | 고른 앱 실행 |
| 화면 잠금 | 바로 잠금 |
| 잠자기 | 바로 잠자기 |
| 단축어 실행 | 단축어 앱에서 만든 단축어 실행 |
| 사용 안 함 | |

처음에는 한 번 탭은 사용 안 함, 두 번 탭은 영역 스크린샷입니다.

- 둘 다 쓰면 한 번 탭은 두 번째 탭을 기다리느라 0.3초쯤 늦게 실행됩니다.
- 탭 동작을 쓰는 동안에는 ⌘+탭으로 링크를 새 탭에 여는 것처럼 단축키+탭으로 하는 클릭이 막힙니다. 트랙패드를 꾹 눌러 클릭하면 그대로 됩니다.
- 영역 스크린샷에서 십자 커서가 나오면 단축키를 놓고 드래그합니다. 취소는 Esc입니다.

## 설치

Apple Silicon 맥, macOS 14 이상, Xcode Command Line Tools(`xcode-select --install`)가 필요합니다. macOS 15.7에서 만들고 확인했습니다.

완성된 앱을 내려받는 대신 소스를 받아 내 맥에서 빌드합니다. 두 방법 중 하나를 고릅니다.

### 설치 스크립트

```bash
curl -fsSL https://raw.githubusercontent.com/eveneul/trackpad-control/main/install.sh | bash
```

같은 명령을 다시 실행하면 최신 버전으로 업데이트됩니다. 삭제하려면 앱을 종료하고 `/Applications/TrackpadControl.app`을 지웁니다.

### Homebrew

```bash
brew tap eveneul/trackpad-control https://github.com/eveneul/trackpad-control && brew trust --cask eveneul/trackpad-control/trackpad-control && brew install --cask eveneul/trackpad-control/trackpad-control
open /Applications/TrackpadControl.app
```

`brew trust`는 외부 저장소의 앱을 허용하는 명령입니다. 이 명령이 없다고 나오면 `brew update`를 먼저 실행합니다.

- 업데이트: `brew update && brew upgrade --cask trackpad-control`
- 삭제: `brew uninstall --cask trackpad-control`

### 서명 인증서

설치할 때 이 맥에서만 쓰는 서명 인증서(`Trackpad Control Dev`)를 로그인 키체인에 만듭니다. 서명이 같아야 업데이트해도 손쉬운 사용 권한이 유지됩니다. `codesign`이 키체인 암호를 물으면 입력하고 **항상 허용**을 누릅니다.

### 소스에서 직접

```bash
git clone https://github.com/eveneul/trackpad-control.git
cd trackpad-control
./install.sh
```

코드를 고친 뒤에도 `./install.sh`를 실행하면 다시 빌드하고 앱을 새로 엽니다.

## 설정

메뉴바 아이콘을 누르면 바꿀 수 있습니다.

- **제스처 사용**: 앱을 끄지 않고 잠시 멈춥니다.
- **누를 키**: ⌃ ⌥ ⇧ ⌘ fn 중에서 고릅니다. 여러 개를 고르면 모두 함께 눌러야 합니다.
- **손가락 수**: 한 손가락, 두 손가락, 둘 다. 움직이기에만 적용됩니다.
- **감도**: 같은 거리를 움직였을 때 값이 바뀌는 정도
- **한 번 탭 / 두 번 탭**: 탭했을 때 실행할 동작
- **로그인할 때 자동 실행**: `/Applications`에 설치한 앱에서만 켤 수 있습니다.

## 권한

**시스템 설정 > 개인정보 보호 및 보안**에서 허용합니다. 한 손가락으로 밝기와 볼륨만 조절하면 필요 없습니다.

| 권한 | 필요한 경우 |
|---|---|
| 손쉬운 사용 | 두 손가락을 쓸 때 화면이 스크롤되지 않게, 탭이 클릭으로 처리되지 않게 막기 |
| 화면 기록 | 영역 스크린샷 |

화면 기록은 영역 스크린샷을 처음 실행할 때 안내가 나옵니다. 허용한 뒤 앱을 다시 열어야 할 수 있습니다.

## 코드 구조

| 파일 (`app/`) | 역할 |
|---|---|
| `Trackpad.swift` | 트랙패드에서 손가락 위치 읽기 |
| `Gesture.swift` | 제스처 판정 |
| `Tap.swift`, `TapAction.swift` | 탭 판정, 탭으로 실행할 동작 |
| `ModifierKey.swift` | 단축키로 쓸 보조키와 눌림 판정 |
| `Controller.swift` | 제스처를 밝기·볼륨 값으로 바꾸기 |
| `Brightness.swift`, `Volume.swift` | 밝기·볼륨 읽고 쓰기 |
| `SystemOverlay.swift` | macOS 기본 볼륨·밝기 표시 띄우기 |
| `CursorLock.swift` | 조절 중 커서 고정 |
| `ScrollBlocker.swift`, `ScrollFilter.swift` | 조절 중 스크롤과 탭으로 생긴 클릭 막기 |
| `Engine.swift` | 위의 것들을 연결, 잠자기 뒤 다시 연결 |
| `Settings.swift`, `LoginItem.swift` | 설정 저장, 자동 실행 |
| `Panel.swift`, `Style.swift`, `MenuBarIcon.swift` | 화면 |

자동 시험은 `./scripts/test.sh`로 실행합니다. 볼륨과 밝기가 잠깐 바뀌었다가 돌아오고, 스크린샷 십자 커서가 잠깐 나타납니다.

## 새 버전 내기

설치 스크립트는 `main`의 최신 코드를 받으므로 `main`에 올리기만 하면 됩니다. Homebrew에는 다음 순서로 반영합니다.

1. `scripts/build-app.sh`의 `CFBundleShortVersionString`과 `CFBundleVersion`을 올리고 커밋합니다.
2. 버전 태그를 만들어 올립니다.
   ```bash
   git tag v0.3 && git push origin main v0.3
   ```
3. 체크섬을 구합니다.
   ```bash
   curl -fsSL https://github.com/eveneul/trackpad-control/archive/refs/tags/v0.3.tar.gz | shasum -a 256
   ```
4. `Casks/trackpad-control.rb`의 `version`과 `sha256`을 바꿔 커밋하고 `main`에 올립니다.

## 문제가 생기면

제스처가 끝난 이유, 인식한 탭, 실행에 실패한 동작을 기록에서 볼 수 있습니다.

```bash
/usr/bin/log show --last 5m --style compact --predicate 'subsystem == "com.eveneul.trackpad-control"'
```

- **탭이 인식되지 않을 때**: 기록에 `탭 1번`, `탭 2번`이 없으면, 단축키를 누른 채 한 손가락으로 짧게(0.25초 이내) 탭했는지 확인합니다.
- **스크린샷 파일이 없을 때**: ⇧⌘5의 옵션에서 저장 위치가 클립보드인지 확인합니다. 클립보드라면 ⌘V로 붙여넣습니다.

## 제한

- Apple의 비공개 프레임워크(`MultitouchSupport`, `DisplayServices`, `OSD`, `login`)를 씁니다. macOS가 업데이트되면 동작하지 않을 수 있고, Mac App Store에는 올리기 어렵습니다.
- 외장 모니터의 밝기는 조절하지 않습니다.
- HDMI처럼 볼륨을 바꿀 수 없는 출력 기기에서는 볼륨이 조절되지 않습니다.
- macOS 26에서는 아직 시험하지 않았습니다.
