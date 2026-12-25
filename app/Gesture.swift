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
    var deadZone: ClosedRange<Float> = 0.45...0.55   // 가운데 빈 구역

    private enum State {
        case idle                                          // 대기
        case waiting(Target, startX: Float, startY: Float) // 두 손가락이 닿음, 아직 안 움직임
        case active(Target, lastY: Float)                  // 조절 중
        case blocked                                       // 손을 다 뗄 때까지 무시
    }
    private var state = State.idle

    // 두 손가락을 이 제스처로 보고 있는지 (스크롤을 막을지 정할 때 사용)
    var isCapturing: Bool {
        switch state {
        case .waiting, .active: return true
        case .idle, .blocked: return false
        }
    }

    mutating func update(fingers: [Finger], command: Bool) -> GestureEvent? {
        // 손을 모두 떼면 처음으로
        if fingers.isEmpty { return finish(.idle) }

        // 두 손가락 + 커맨드가 아니면 시작하지 않고, 조절 중이었다면 끝낸다
        guard fingers.count == 2, command else {
            if case .idle = state, fingers.count == 1 { return nil }  // 두 번째 손가락을 기다림
            return finish(.blocked)
        }

        let x = (fingers[0].x + fingers[1].x) / 2
        let y = (fingers[0].y + fingers[1].y) / 2

        switch state {
        case .idle:
            if deadZone.contains(x) {
                state = .blocked
            } else {
                state = .waiting(x < 0.5 ? .brightness : .volume, startX: x, startY: y)
            }
            return nil

        case let .waiting(target, startX, startY):
            let dx = abs(x - startX), dy = abs(y - startY)
            if max(dx, dy) < startDistance { return nil }
            if dx > dy {            // 가로로 움직이면 이 제스처가 아님
                state = .blocked
                return nil
            }
            state = .active(target, lastY: y)
            return .began(target)

        case let .active(target, lastY):
            state = .active(target, lastY: y)
            return y == lastY ? nil : .moved(target, y - lastY)

        case .blocked:
            return nil
        }
    }

    private mutating func finish(_ next: State) -> GestureEvent? {
        defer { state = next }
        if case let .active(target, _) = state { return .ended(target) }
        return nil
    }
}
