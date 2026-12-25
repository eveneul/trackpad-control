import CoreGraphics
import Foundation

setvbuf(stdout, nil, _IOLBF, 0)

var recognizer = GestureRecognizer()
let controller = Controller()

let started = Trackpad.start { fingers in
    // 다른 보조키 없이 커맨드만 눌렀는지 확인
    let flags = CGEventSource.flagsState(.combinedSessionState)
    let command = flags.contains(.maskCommand)
        && flags.isDisjoint(with: [.maskShift, .maskControl, .maskAlternate])
    if let event = recognizer.update(fingers: fingers, command: command) {
        controller.handle(event)
    }
}
guard started else {
    print("트랙패드에 연결할 수 없음")
    exit(1)
}
print("커맨드 + 두 손가락 위아래: 왼쪽은 밝기, 오른쪽은 볼륨. 종료: Ctrl+C")

// 스크롤 막기: 권한이 생길 때까지 기다렸다가 시작한다 (그동안에도 조절은 동작)
func startScrollBlocker() {
    if ScrollBlocker.start(isCapturing: { recognizer.isCapturing }) {
        print("스크롤 막기 켜짐")
    } else {
        print("스크롤 막기를 시작할 수 없음")
    }
}
if ScrollBlocker.hasPermission {
    startScrollBlocker()
} else {
    print("스크롤을 막으려면 시스템 설정 > 개인정보 보호 및 보안 > 손쉬운 사용에서 허용해 주세요")
    ScrollBlocker.requestPermission()
    Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { timer in
        guard ScrollBlocker.hasPermission else { return }
        timer.invalidate()
        startScrollBlocker()
    }
}
RunLoop.main.run()
