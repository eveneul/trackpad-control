import Foundation

// 보조키를 누른 채 한 번 또는 두 번 탭했는지 판정만 담당. 위치는 따지지 않는다
struct TapRecognizer {
    // 조절하고 싶으면 이 숫자를 바꾼다
    var maxDuration: TimeInterval = 0.25   // 이보다 오래 닿아 있으면 탭이 아님
    var maxMove: Float = 0.02              // 이보다 많이 움직이면 탭이 아님 (드래그는 0.03부터)
    var doubleGap: TimeInterval = 0.3      // 두 번째 탭을 기다리는 시간
    var clickDelay: TimeInterval = 0.6     // 탭한 뒤 macOS가 클릭을 보낼 수 있는 시간
    var waitsForDouble = true              // 두 번 탭을 안 쓰면 기다리지 않고 바로 알린다

    private var present: Set<Int32> = []
    private var candidate: (finger: Finger, start: TimeInterval, isSecond: Bool)?
    private var firstTap: TimeInterval?     // 두 번째를 기다리는 첫 탭
    private var lastTap: TimeInterval = -1
    private var owedClicks = 0              // 탭 때문에 곧 들어올 클릭 수

    var isWaiting: Bool { firstTap != nil }

    // 탭이 확정되면 횟수(1 또는 2)를 돌려준다
    mutating func update(fingers: [Finger], keysHeld: Bool, time: TimeInterval) -> Int? {
        // macOS는 손가락이 완전히 떨어지기 직전에 클릭을 보낸다. 그보다 먼저 탭을 확정하려고 떼는 중이면 뗀 것으로 본다
        let fingers = fingers.filter { !$0.lifting }
        let now = Set(fingers.map(\.id))
        let added = now.subtracting(present)
        present = now

        guard let tap = candidate else {
            // 먼저 닿아 있던 엄지는 괜찮지만, 두 손가락이 함께 닿으면 탭으로 보지 않는다
            if keysHeld, added.count == 1, let finger = fingers.first(where: { added.contains($0.id) }) {
                candidate = (finger, time, firstTap.map { time - $0 <= doubleGap } ?? false)
            }
            return nil
        }
        let current = fingers.first { $0.id == tap.finger.id }
        let moved = current.map { max(abs($0.x - tap.finger.x), abs($0.y - tap.finger.y)) > maxMove } ?? false
        guard keysHeld, added.isEmpty, !moved, time - tap.start <= maxDuration else {
            cancel()
            return nil
        }
        guard current == nil else { return nil }   // 아직 닿아 있음

        candidate = nil
        if time - lastTap > clickDelay { owedClicks = 0 }
        owedClicks += 1
        lastTap = time
        if tap.isSecond { firstTap = nil; return 2 }
        if waitsForDouble { firstTap = time; return nil }
        return 1
    }

    // 기다려도 두 번째 탭이 없으면 한 번 탭으로 확정한다
    mutating func expire(time: TimeInterval) -> Int? {
        guard let first = firstTap, time - first >= doubleGap, candidate?.isSecond != true else { return nil }
        firstTap = nil
        return 1
    }

    // 클릭이 들어왔을 때 막을지. 손가락이 닿은 채 들어온 클릭은 트랙패드를 실제로 누른 것이므로 통과시킨다
    mutating func shouldBlockClick(time: TimeInterval) -> Bool {
        if owedClicks > 0, time - lastTap <= clickDelay {
            owedClicks -= 1
            return true
        }
        owedClicks = 0
        // 탭한 직후 다시 닿으면 macOS가 드래그를 준비하며 먼저 클릭을 보낸다
        if candidate?.isSecond == true { return true }
        cancel()
        return false
    }

    // 두 번째 탭이 드래그나 클릭으로 바뀌면 첫 탭도 없던 일로 한다
    mutating func cancel() {
        if candidate?.isSecond == true { firstTap = nil }
        candidate = nil
    }
}
