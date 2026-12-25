import CoreGraphics

// 제스처를 하는 동안 커서를 제자리에 붙잡아 둔다 (별도 권한이 필요 없다)
enum CursorLock {
    private static var saved: CGPoint?

    static func lock() {
        guard saved == nil, let position = CGEvent(source: nil)?.location else { return }
        saved = position
        CGAssociateMouseAndMouseCursorPosition(0)   // 손가락과 커서의 연결을 끊는다
    }

    // 그래도 커서가 움직였다면 되돌린다
    static func hold() {
        guard let saved, let now = CGEvent(source: nil)?.location,
              abs(now.x - saved.x) > 0.5 || abs(now.y - saved.y) > 0.5 else { return }
        CGWarpMouseCursorPosition(saved)
    }

    static func unlock() {
        guard saved != nil else { return }
        hold()
        saved = nil
        CGAssociateMouseAndMouseCursorPosition(1)
    }
}
