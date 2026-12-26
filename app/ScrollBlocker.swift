import ApplicationServices

// 스크롤과 탭으로 생긴 클릭을 앱에 전달되기 전에 가로챈다. 손쉬운 사용 권한이 필요하다
enum ScrollBlocker {
    private static var filter = ScrollFilter()
    private static var isCapturing: () -> Bool = { false }
    private static var shouldBlockClick: () -> Bool = { false }
    private static var blockingClick = false
    private static var tap: CFMachPort?

    static var hasPermission: Bool { AXIsProcessTrusted() }

    // 권한이 없으면 macOS의 권한 안내 창을 띄운다
    static func requestPermission() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue()
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    // 잠자는 동안 macOS가 가로채기를 껐다면 다시 켠다
    static func resume() {
        if let tap, !CGEvent.tapIsEnabled(tap: tap) { CGEvent.tapEnable(tap: tap, enable: true) }
    }

    static func start(isCapturing: @escaping () -> Bool, shouldBlockClick: @escaping () -> Bool) -> Bool {
        self.isCapturing = isCapturing
        self.shouldBlockClick = shouldBlockClick
        let callback: CGEventTapCallBack = { _, type, event, _ in
            // 응답이 늦으면 macOS가 가로채기를 끄므로 다시 켠다
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let tap = ScrollBlocker.tap { CGEvent.tapEnable(tap: tap, enable: true) }
                return Unmanaged.passUnretained(event)
            }
            if type != .scrollWheel {
                // 누름을 막았으면 이어지는 드래그와 뗌도 막는다
                if type == .leftMouseDown { ScrollBlocker.blockingClick = ScrollBlocker.shouldBlockClick() }
                let block = ScrollBlocker.blockingClick
                if type == .leftMouseUp { ScrollBlocker.blockingClick = false }
                return block ? nil : Unmanaged.passUnretained(event)
            }
            let block = ScrollBlocker.filter.shouldBlock(
                phase: event.getIntegerValueField(.scrollWheelEventScrollPhase),
                momentum: event.getIntegerValueField(.scrollWheelEventMomentumPhase),
                capturing: ScrollBlocker.isCapturing())
            return block ? nil : Unmanaged.passUnretained(event)   // nil = 이벤트를 버림
        }
        let types: [CGEventType] = [.scrollWheel, .leftMouseDown, .leftMouseDragged, .leftMouseUp]
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: types.reduce(0) { $0 | CGEventMask(1) << $1.rawValue },
            callback: callback, userInfo: nil) else { return false }
        self.tap = tap
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }
}
