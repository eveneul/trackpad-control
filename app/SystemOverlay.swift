import AppKit

// 볼륨·밝기 키를 눌렀을 때 macOS가 띄우는 표시를 그대로 띄운다 (비공개 프레임워크)
@objc private protocol OSDManaging {
    @objc(showImage:onDisplayID:priority:msecUntilFade:filledChiclets:totalChiclets:locked:)
    func show(image: Int64, display: CGDirectDisplayID, priority: UInt32, fadeAfter: UInt32,
              filled: UInt32, total: UInt32, locked: Bool)
}

enum SystemOverlay {
    private enum Picture: Int64 { case brightness = 1, volume = 3, muted = 4 }

    private static let manager: OSDManaging? = {
        guard PrivateFramework("OSD") != nil,
              let type = NSClassFromString("OSDManager") as? NSObject.Type,
              let shared = type.perform(NSSelectorFromString("sharedManager"))?.takeUnretainedValue() as? NSObject,
              shared.responds(to: #selector(OSDManaging.show)) else { return nil }
        return unsafeBitCast(shared, to: OSDManaging.self)
    }()

    // 이 macOS에서 쓸 수 없으면 아무것도 띄우지 않고 false를 돌려준다
    @discardableResult
    static func show(_ target: Target, value: Float) -> Bool {
        guard let manager else { return false }
        let picture: Picture = target == .brightness ? .brightness : (value <= 0 ? .muted : .volume)
        let display = target == .brightness ? (Brightness.display ?? CGMainDisplayID()) : CGMainDisplayID()
        manager.show(image: picture.rawValue, display: display, priority: 0x1f4, fadeAfter: 1000,
                     filled: UInt32((min(max(value, 0), 1) * 100).rounded()), total: 100, locked: false)
        return true
    }
}
