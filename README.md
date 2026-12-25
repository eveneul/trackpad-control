# Trackpad Control

맥북 트랙패드로 화면 밝기와 볼륨을 조절하는 메뉴바 앱입니다.

**커맨드(⌘)를 누른 채** 트랙패드에서 손가락을 위아래로 움직입니다.

| 위치 | 조절 대상 |
|---|---|
| 왼쪽 | 내장 화면 밝기 (최소 5%) |
| 오른쪽 | 지금 소리가 나오는 기기의 볼륨 |
| 가운데 | 아무 일도 하지 않음 |

## 설치

macOS 14 이상과 Xcode(또는 Command Line Tools)가 필요합니다. macOS 15.7, Apple Silicon에서 만들고 확인했습니다.

```bash
./scripts/make-signing-cert.sh   # 처음 한 번만
./scripts/install.sh             # 빌드해서 /Applications 에 설치
open /Applications/TrackpadControl.app
```

`make-signing-cert.sh`는 이 맥에서만 쓰는 서명 인증서(`Trackpad Control Dev`)를 로그인 키체인에 만듭니다. 서명이 같아야 다시 빌드해도 손쉬운 사용 권한이 유지됩니다.

코드를 고친 뒤에는 `install.sh`를 다시 실행하고, 메뉴바에서 앱을 종료했다가 다시 엽니다.

## 설정

메뉴바 아이콘을 누르면 바꿀 수 있습니다.

- **⌘ 제스처 사용**: 앱을 끄지 않고 잠시 멈춥니다.
- **손가락 수**: 한 손가락, 두 손가락, 둘 다
- **감도**: 같은 거리를 움직였을 때 값이 바뀌는 정도
- **로그인할 때 자동 실행**: `/Applications`에 설치한 앱에서만 켤 수 있습니다.

두 손가락을 쓰려면 뒤의 화면이 스크롤되지 않도록 **시스템 설정 > 개인정보 보호 및 보안 > 손쉬운 사용** 권한이 필요합니다. 한 손가락만 쓰면 필요 없습니다.

## 코드 구조

| 파일 (`app/`) | 역할 |
|---|---|
| `Trackpad.swift` | 트랙패드에서 손가락 위치 읽기 |
| `Gesture.swift` | 제스처 판정 |
| `Controller.swift` | 제스처를 밝기·볼륨 값으로 바꾸기 |
| `Brightness.swift`, `Volume.swift` | 밝기·볼륨 읽고 쓰기 |
| `SystemOverlay.swift` | macOS 기본 볼륨·밝기 표시 띄우기 |
| `CursorLock.swift` | 조절 중 커서 고정 |
| `ScrollBlocker.swift`, `ScrollFilter.swift` | 조절 중 스크롤 막기 |
| `Engine.swift` | 위의 것들을 연결, 잠자기 뒤 다시 연결 |
| `Settings.swift`, `LoginItem.swift` | 설정 저장, 자동 실행 |
| `Panel.swift`, `Glass.swift`, `MenuBarIcon.swift` | 화면 |

자동 시험은 `./scripts/test.sh`로 실행합니다. 볼륨과 밝기가 잠깐 바뀌었다가 돌아옵니다.

## 문제가 생기면

제스처가 끊기면 끝난 이유를 기록에서 볼 수 있습니다.

```bash
/usr/bin/log show --last 5m --style compact --predicate 'subsystem == "com.eveneul.trackpad-control"'
```

## 제한

- Apple의 비공개 프레임워크(`MultitouchSupport`, `DisplayServices`, `OSD`)를 씁니다. macOS가 업데이트되면 동작하지 않을 수 있고, Mac App Store에는 올리기 어렵습니다.
- 외장 모니터의 밝기는 조절하지 않습니다.
- HDMI처럼 볼륨을 바꿀 수 없는 출력 기기에서는 볼륨이 조절되지 않습니다.
- 리퀴드 글래스 화면은 macOS 26 이상에서 나오며, 그 이전에는 반투명 재질로 대신합니다. macOS 26에서는 아직 시험하지 않았습니다.
