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
RunLoop.main.run()
