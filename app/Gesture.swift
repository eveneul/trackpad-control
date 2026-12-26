// 제스처 판정만 담당. 트랙패드나 볼륨을 직접 건드리지 않아서 따로 시험할 수 있다.

struct Finger {
    let id: Int32  // 닿아 있는 동안 바뀌지 않는 손가락 번호
    let x: Float   // 0 = 왼쪽 끝, 1 = 오른쪽 끝
    let y: Float   // 0 = 아래 끝, 1 = 위 끝
    var lifting = false   // 막 떼는 중
}

enum Target { case brightness, volume }

enum GestureEvent: Equatable {
    case began(Target)
    case moved(Target, Float)   // 직전보다 y가 얼마나 움직였는지
    case ended(Target)
}

// 움직이는 손가락만 번호로 따라간다. 보조키를 누르는 엄지처럼 가만히 닿아 있는 손가락은 무시한다
struct GestureRecognizer {
    // 조절하고 싶으면 이 숫자를 바꾼다
    var startDistance: Float = 0.03    // 이만큼 움직여야 시작
    var mode = FingerMode.both
    // 가운데 빈 구역. 한 손가락은 커맨드+클릭하러 움직일 수 있게 더 넓다
    var oneFingerDeadZone: ClosedRange<Float> = 0.35...0.65
    var twoFingerDeadZone: ClosedRange<Float> = 0.45...0.55

    private var starts: [Int32: Finger] = [:]   // 보조키를 누른 뒤 닿은 손가락의 시작 위치
    private var ignored: Set<Int32> = []        // 뗄 때까지 무시할 손가락
    private var active: (target: Target, lastY: [Int32: Float])?
    private var farthest: Float = 0             // 시작 전 가장 많이 움직인 거리

    // 커서를 붙잡을지. 가만히 닿아만 있을 때는 붙잡지 않는다
    var holdsCursor: Bool {
        active != nil || (farthest >= 0.005 && !startsInDeadZone)
    }
    // 스크롤을 막을지. 두 손가락이 닿는 순간부터 막아야 화면이 움찔하지 않는다
    var holdsScroll: Bool {
        active != nil || (starts.count == 2 && mode.allows(2) && !startsInDeadZone)
    }

    mutating func update(fingers: [Finger], keysHeld: Bool) -> GestureEvent? {
        let present = Set(fingers.map(\.id))
        ignored.formIntersection(present)

        // 조절 중: 처음 잡은 손가락만 따라가고, 중간에 닿은 다른 손가락은 무시한다
        if let (target, lastY) = active {
            let mine = fingers.filter { lastY[$0.id] != nil }
            guard keysHeld, !mine.isEmpty else {
                active = nil
                ignore(present)
                return .ended(target)
            }
            active = (target, Dictionary(uniqueKeysWithValues: mine.map { ($0.id, $0.y) }))
            let delta = mine.map { $0.y - lastY[$0.id]! }.max { abs($0) < abs($1) }!
            return delta == 0 ? nil : .moved(target, delta)
        }

        // 보조키 없이 닿은 손가락은 뗄 때까지 제스처로 보지 않는다
        guard keysHeld else {
            ignore(present)
            return nil
        }
        let fresh = fingers.filter { !ignored.contains($0.id) }
        starts = starts.filter { present.contains($0.key) }
        for finger in fresh where starts[finger.id] == nil { starts[finger.id] = finger }

        let distance = { [starts] (f: Finger) -> Float in
            max(abs(f.x - starts[f.id]!.x), abs(f.y - starts[f.id]!.y))
        }
        farthest = fresh.map(distance).max() ?? 0
        guard farthest >= startDistance else { return nil }

        // 가장 많이 움직인 손가락의 절반 이상 움직인 것만 제스처에 쓴다
        let moving = fresh.filter { distance($0) >= farthest / 2 }
        let lead = moving.max { distance($0) < distance($1) }!
        let vertical = abs(lead.y - starts[lead.id]!.y) >= abs(lead.x - starts[lead.id]!.x)
        let x = moving.map { starts[$0.id]!.x }.reduce(0, +) / Float(moving.count)
        guard mode.allows(moving.count), vertical, !deadZone(moving.count).contains(x) else {
            ignore(present)
            return nil
        }
        let target: Target = x < 0.5 ? .brightness : .volume
        active = (target, Dictionary(uniqueKeysWithValues: moving.map { ($0.id, $0.y) }))
        starts = [:]
        return .began(target)
    }

    private func deadZone(_ count: Int) -> ClosedRange<Float> {
        count == 1 ? oneFingerDeadZone : twoFingerDeadZone
    }

    private var startsInDeadZone: Bool {
        guard !starts.isEmpty else { return true }
        let x = starts.values.map(\.x).reduce(0, +) / Float(starts.count)
        return deadZone(starts.count).contains(x)
    }

    private mutating func ignore(_ ids: Set<Int32>) {
        ignored = ids
        starts = [:]
        farthest = 0
    }
}
