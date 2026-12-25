// 스크롤 이벤트를 막을지 판정만 담당 (제스처 판정처럼 따로 시험할 수 있다)
struct ScrollFilter {
    // macOS가 스크롤 이벤트에 붙이는 단계 번호
    static let began: Int64 = 1, changed: Int64 = 2, ended: Int64 = 4, mayBegin: Int64 = 128

    private var blocking = false

    // capturing: 지금 제스처가 두 손가락을 잡고 있는지
    mutating func shouldBlock(phase: Int64, momentum: Int64, capturing: Bool) -> Bool {
        // 단계가 없으면 일반 마우스 휠이므로 막지 않는다
        if phase == 0 && momentum == 0 { return false }

        if phase == Self.began || phase == Self.mayBegin {
            blocking = capturing        // 새 스크롤이 시작될 때 새로 판단
        } else if capturing {
            blocking = true
        }
        // 한번 막은 스크롤은 손을 뗀 뒤의 관성까지 끝까지 막는다
        return blocking
    }
}
