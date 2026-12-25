import Foundation

var failures = 0
func check(_ ok: Bool, _ name: String) {
    print(ok ? "통과  \(name)" : "실패  \(name)")
    if !ok { failures += 1 }
}

func one(_ x: Float, _ y: Float) -> [Finger] { [Finger(x: x, y: y)] }
func two(_ x: Float, _ y: Float) -> [Finger] { [Finger(x: x - 0.08, y: y), Finger(x: x + 0.08, y: y)] }
func run(_ frames: [([Finger], Bool)], _ mode: FingerMode = .one) -> [GestureEvent] {
    var r = GestureRecognizer()
    r.mode = mode
    return frames.compactMap { r.update(fingers: $0.0, command: $0.1) }
}
func targets(_ events: [GestureEvent]) -> String {
    events.map { switch $0 { case .began(let t): "시작\(t)"; case .moved(_, let d): d > 0 ? "+" : "-"; case .ended: "끝" } }.joined(separator: " ")
}

// 제스처 판정
check(targets(run([(one(0.2, 0.2), true), (one(0.2, 0.3), true), (one(0.2, 0.4), true), ([], true)])) == "시작brightness + 끝", "왼쪽 위로: 밝기 올리기")
check(targets(run([(one(0.8, 0.6), true), (one(0.8, 0.5), true), (one(0.8, 0.4), true), ([], true)])) == "시작volume - 끝", "오른쪽 아래로: 볼륨 내리기")
check(targets(run([(one(0.3, 0.2), true), (one(0.3, 0.3), true), (one(0.8, 0.4), true), ([], true)])) == "시작brightness + 끝", "반대쪽으로 넘어가도 대상 유지")
check(run([(one(0.2, 0.2), false), (one(0.2, 0.4), false), (one(0.2, 0.6), true)]).isEmpty, "커맨드 없이 시작한 커서 이동은 무시")
check(run([(one(0.5, 0.2), true), (one(0.5, 0.5), true)]).isEmpty, "가운데는 무시")
check(run([(one(0.2, 0.2), true), (one(0.3, 0.21), true), (one(0.3, 0.5), true)]).isEmpty, "가로 움직임은 무시")
check(run([(one(0.2, 0.2), true), (one(0.2, 0.22), true), ([], true)]).isEmpty, "아주 작은 움직임은 무시")
check(targets(run([(one(0.2, 0.2), true), (one(0.2, 0.3), true), (one(0.2, 0.4), false), (one(0.2, 0.5), true), (one(0.2, 0.6), true)])) == "시작brightness 끝", "커맨드를 떼면 종료, 손을 떼기 전엔 재시작 안 함")
check(run([(one(0.2, 0.2) + one(0.4, 0.2), true), (one(0.2, 0.3), true), (one(0.2, 0.5), true)]).isEmpty, "두 손가락은 무시")

// 손가락 수 설정
let up2: [([Finger], Bool)] = [(one(0.2, 0.2), true), (two(0.2, 0.2), true), (two(0.2, 0.3), true), (two(0.2, 0.4), true), (one(0.2, 0.4), true), (one(0.2, 0.6), true), ([], true)]
let up1: [([Finger], Bool)] = [(one(0.8, 0.2), true), (one(0.8, 0.3), true), (one(0.8, 0.4), true), ([], true)]
check(targets(run(up2, .two)) == "시작brightness + 끝", "두 손가락 설정: 두 손가락으로 조절")
check(run(up1, .two).isEmpty, "두 손가락 설정: 한 손가락은 무시")
check(targets(run(up2, .both)) == "시작brightness + 끝", "둘 다: 두 손가락, 한 손가락을 먼저 떼도 재시작 안 함")
check(targets(run(up1, .both)) == "시작volume + 끝", "둘 다: 한 손가락")
check(run(up2, .one).isEmpty, "한 손가락 설정: 두 손가락은 무시")
check(run([(two(0.2, 0.2) + one(0.5, 0.2), true), (two(0.2, 0.5), true)], .both).isEmpty, "세 손가락은 무시")

// 설정 저장
let suite = "local.trackpad-control.tests"
UserDefaults().removePersistentDomain(forName: suite)
let store = UserDefaults(suiteName: suite)!
let fresh = Settings(defaults: store)
check(fresh.enabled && fresh.sensitivity == 1.2 && fresh.fingers == .both, "설정 기본값")
fresh.enabled = false; fresh.sensitivity = 0.8; fresh.fingers = .two
let reopened = Settings(defaults: store)
check(!reopened.enabled && reopened.sensitivity == 0.8 && reopened.fingers == .two, "다시 켜도 설정 유지")
UserDefaults().removePersistentDomain(forName: suite)

// 스크롤 막기 판정: (단계, 관성, 제스처 중인지)
func blocked(_ events: [(Int64, Int64, Bool)]) -> [Bool] {
    var f = ScrollFilter()
    return events.map { f.shouldBlock(phase: $0.0, momentum: $0.1, capturing: $0.2) }
}
check(blocked([(1, 0, false), (2, 0, false), (4, 0, false), (0, 1, false), (0, 3, false)]) == [false, false, false, false, false], "평소 스크롤과 관성은 통과")
check(blocked([(128, 0, true), (1, 0, true), (2, 0, true), (4, 0, false), (0, 1, false), (0, 2, false), (0, 3, false)]) == Array(repeating: true, count: 7), "제스처 스크롤은 관성까지 막음")
check(blocked([(1, 0, true), (4, 0, false), (0, 2, false), (1, 0, false), (2, 0, false)]) == [true, true, true, false, false], "제스처 뒤 새 스크롤은 통과")
check(blocked([(1, 0, true), (2, 0, true), (2, 0, false)]) == [true, true, true], "커맨드를 먼저 떼도 그 스크롤은 계속 막음")
check(blocked([(0, 0, true)]) == [false], "마우스 휠은 통과")
// 커서를 붙잡는 구간
var capture = GestureRecognizer()
_ = capture.update(fingers: one(0.2, 0.2), command: true)
check(capture.isCapturing, "손가락이 닿는 순간부터 잡음")
_ = capture.update(fingers: [], command: true)
check(!capture.isCapturing, "손을 떼면 해제")

check(SystemOverlay.show(.volume, value: Volume.get() ?? 0.5), "시스템 표시를 띄울 수 있음")

// 실제 장치에 적용 (끝나면 원래 값으로 복구)
let controller = Controller()
if let original = Volume.get() {
    let wasMuted = Volume.isMuted
    _ = Volume.set(0.2)
    if Volume.setMuted(true), Volume.isMuted {
        controller.handle(.began(.volume)); controller.handle(.moved(.volume, 0.05)); controller.handle(.ended(.volume))
        check(!Volume.isMuted, "볼륨을 올리면 음소거 해제")
        check(abs((Volume.get() ?? 0) - 0.26) < 0.02, "볼륨 20% → 26%")
    } else { print("건너뜀  이 장치는 음소거를 지원하지 않음") }
    _ = Volume.set(original); Volume.setMuted(wasMuted)
    check(abs((Volume.get() ?? -1) - original) < 0.02 && Volume.isMuted == wasMuted, "볼륨 복구")
}
if let original = Brightness.get() {
    controller.handle(.began(.brightness)); controller.handle(.moved(.brightness, -2))
    check(abs((Brightness.get() ?? 0) - 0.05) < 0.01, "밝기는 5%에서 멈춤")
    controller.handle(.moved(.brightness, 0.1)); controller.handle(.ended(.brightness))
    check(abs((Brightness.get() ?? 0) - 0.17) < 0.01, "끝에서 되돌리면 바로 반응")
    _ = Brightness.set(original)
    check(abs((Brightness.get() ?? -1) - max(original, 0.05)) < 0.01, "밝기 복구")
}
print(failures == 0 ? "모두 통과" : "\(failures)개 실패")
exit(failures == 0 ? 0 : 1)
