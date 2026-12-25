// 제스처 결과를 실제 밝기·볼륨에 적용한다
final class Controller {
    var sensitivity: Float = 1.2   // 클수록 조금만 움직여도 많이 바뀜

    var onChange: (() -> Void)?    // 값을 실제로 바꾼 뒤 호출

    private var value: Float?      // 조절 중인 값
    private var applied: Float = 0 // 마지막으로 실제 적용한 값

    func handle(_ event: GestureEvent) {
        switch event {
        case .began(let target):
            value = target == .brightness ? Brightness.get() : Volume.get()
            applied = value ?? 0
            if let value { SystemOverlay.show(target, value: value) }
            print(value == nil ? "\(name(target)): 이 장치는 조절할 수 없음" : "\(name(target)) 조절 시작")

        case .moved(let target, let delta):
            guard let old = value else { return }
            let lowest = target == .brightness ? Brightness.minimum : 0
            let new = min(max(old + delta * sensitivity, lowest), 1)
            value = new

            // 볼륨을 올리면 음소거를 푼다
            if target == .volume, delta > 0, Volume.isMuted { Volume.setMuted(false) }

            // 너무 자주 바꾸지 않도록 0.5%p 이상 변했거나 끝에 닿았을 때만 적용
            guard new != applied, abs(new - applied) >= 0.005 || new == lowest || new == 1 else { return }
            let ok = target == .brightness ? Brightness.set(new) : Volume.set(new)
            if ok {
                applied = new
                SystemOverlay.show(target, value: new)
                onChange?()
            }
            print("\(name(target)) \(ok ? "\(Int((new * 100).rounded()))%" : "변경 실패")")

        case .ended(let target):
            value = nil
            print("\(name(target)) 조절 끝")
        }
    }

    private func name(_ target: Target) -> String {
        target == .brightness ? "밝기" : "볼륨"
    }
}
