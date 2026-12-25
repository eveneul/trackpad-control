// 제스처 판정만 담당. 트랙패드나 볼륨을 직접 건드리지 않아서 따로 시험할 수 있다.

struct Finger {
    let x: Float   // 0 = 왼쪽 끝, 1 = 오른쪽 끝
    let y: Float   // 0 = 아래 끝, 1 = 위 끝
}

enum Target { case brightness, volume }

enum GestureEvent: Equatable {
    case began(Target)
    case moved(Target, Float)   // 직전보다 y가 얼마나 움직였는지
    case ended(Target)
}

struct GestureRecognizer {
    // 조절하고 싶으면 이 숫자를 바꾼다
    var startDistance: Float = 0.03    // 이만큼 움직여야 시작
    var mode = FingerMode.both
    // 가운데 빈 구역. 한 손가락은 커맨드+클릭하러 움직일 수 있게 더 넓다
    var oneFingerDeadZone: ClosedRange<Float> = 0.35...0.65
    var twoFingerDeadZone: ClosedRange<Float> = 0.45...0.55

    private enum State {
        case idle                                          // 대기
        case waiting(Target, count: Int, startX: Float, startY: Float) // 손가락이 닿음, 아직 안 움직임
        case active(Target, count: Int, lastY: Float)      // 조절 중
        case blocked                                       // 손을 다 뗄 때까지 무시
    }
    private var state = State.idle

    // 손가락을 이 제스처로 보고 있는지 (커서와 스크롤을 멈출지 정할 때 사용)
    var isCapturing: Bool {
        switch state {
        case .waiting, .active: return true
        case .idle, .blocked: return false
        }
    }

    mutating func update(fingers: [Finger], command: Bool) -> GestureEvent? {
        // 손을 모두 떼면 처음으로
        if fingers.isEmpty { return finish(.idle) }

        let count = fingers.count
        // 두 손가락만 쓰는 설정이면 첫 손가락이 닿았을 때 두 번째를 기다린다
        if case .idle = state, count == 1, !mode.allows(1) { return nil }
        // 정한 손가락 수 + 커맨드가 아니면 시작하지 않고, 조절 중이었다면 끝낸다
        guard mode.allows(count), command else { return finish(.blocked) }

        switch state {
        case .waiting(_, let old, _, _) where old < count: state = .idle   // 두 번째 손가락이 막 닿음
        case .waiting(_, let old, _, _) where old > count: return finish(.blocked)
        case .active(_, let old, _) where old != count: return finish(.blocked)
        default: break
        }
        let x = fingers.map(\.x).reduce(0, +) / Float(count)
        let y = fingers.map(\.y).reduce(0, +) / Float(count)

        switch state {
        case .idle:
            if (count == 1 ? oneFingerDeadZone : twoFingerDeadZone).contains(x) {
                state = .blocked
            } else {
                state = .waiting(x < 0.5 ? .brightness : .volume, count: count, startX: x, startY: y)
            }
            return nil

        case let .waiting(target, _, startX, startY):
            let dx = abs(x - startX), dy = abs(y - startY)
            if max(dx, dy) < startDistance { return nil }
            if dx > dy {            // 가로로 움직이면 이 제스처가 아님
                state = .blocked
                return nil
            }
            state = .active(target, count: count, lastY: y)
            return .began(target)

        case let .active(target, _, lastY):
            state = .active(target, count: count, lastY: y)
            return y == lastY ? nil : .moved(target, y - lastY)

        case .blocked:
            return nil
        }
    }

    private mutating func finish(_ next: State) -> GestureEvent? {
        defer { state = next }
        if case let .active(target, _, _) = state { return .ended(target) }
        return nil
    }
}
