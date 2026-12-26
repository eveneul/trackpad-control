import AppKit
import os

// 트랙패드, 제스처 판정, 커서와 스크롤 멈추기를 연결하고 화면에 보여 줄 상태를 알린다
final class Engine: ObservableObject {
    static let shared = Engine()

    @Published var brightness: Float?
    @Published var volume: Float?
    @Published var trackpadConnected = true
    @Published var canBlockScroll = false   // 두 손가락과 탭에 필요한 손쉬운 사용 권한이 있는지

    let settings: Settings

    private var recognizer = GestureRecognizer()
    private var taps = TapRecognizer()
    private let controller = Controller()
    private let log = Logger(subsystem: "com.eveneul.trackpad-control", category: "gesture")
    private var activity: NSObjectProtocol?
    private var lastFrame: TimeInterval = 0
    private var watchdog: Timer?

    init(settings: Settings = Settings()) { self.settings = settings }

    func start() {
        // 화면에 보이지 않아도 macOS가 이 앱을 재우지 않게 한다 (맥 자체의 잠자기는 막지 않음)
        activity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep, reason: "트랙패드 제스처 감지")
        controller.onChange = { [weak self] in self?.refresh() }
        refresh()
        trackpadConnected = Trackpad.start { [weak self] in self?.handle($0) }
        startScrollBlocker()
        if !canBlockScroll {   // 권한이 생기면 시작한다
            Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] timer in
                self?.startScrollBlocker()
                if self?.canBlockScroll ?? true { timer.invalidate() }
            }
        }
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            self?.handle([])   // 조절 중이었다면 끝내고 커서를 놓아준다
        }
        center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.reconnect(after: 1, retry: true)
        }
        log.notice("시작: 트랙패드 연결 \(self.trackpadConnected), 스크롤 막기 \(self.canBlockScroll)")
    }

    // 깨어난 직후에는 트랙패드가 준비되지 않았을 수 있어 잠시 기다렸다가 연결한다
    private func reconnect(after delay: TimeInterval, retry: Bool) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self else { return }
            self.handle([])
            self.trackpadConnected = Trackpad.reconnect()
            ScrollBlocker.resume()
            self.refresh()
            let connectedAt = ProcessInfo.processInfo.systemUptime
            self.log.notice("깨어남: 트랙패드 다시 연결 \(self.trackpadConnected)")
            guard retry else { return }
            // 5초 동안 손가락 신호가 없었다면 한 번 더 연결한다
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
                guard let self, self.lastFrame <= connectedAt else { return }
                self.reconnect(after: 0, retry: false)
            }
        }
    }

    private func startScrollBlocker() {
        canBlockScroll = ScrollBlocker.hasPermission
            && ScrollBlocker.start(
                isCapturing: { [weak self] in self?.recognizer.holdsScroll ?? false },
                shouldBlockClick: { [weak self] in
                    guard let self, self.settings.enabled, self.settings.usesTaps else { return false }
                    return self.taps.shouldBlockClick(time: ProcessInfo.processInfo.systemUptime)
                })
    }

    func handle(_ fingers: [Finger]) {
        lastFrame = ProcessInfo.processInfo.systemUptime
        // 설정한 보조키만 눌렀는지 확인. 클릭 중이면 커맨드+클릭 같은 다른 동작이므로 제외
        let flags = CGEventSource.flagsState(.combinedSessionState)
        let modifiers = settings.enabled && ModifierKey.matches(flags, keys: settings.keys)
        let keysHeld = modifiers && NSEvent.pressedMouseButtons == 0
        handleTap(fingers, keysHeld: modifiers)

        recognizer.mode = settings.fingers
        controller.sensitivity = Float(settings.sensitivity)
        if let event = recognizer.update(fingers: fingers, keysHeld: keysHeld) {
            switch event {
            case .began(let target): log.notice("시작 \(String(describing: target), privacy: .public)")
            case .ended(let target):
                // 끊기는 문제를 추적할 수 있게 끝난 이유를 남긴다
                let reason = keysHeld ? "손가락 뗌" : (NSEvent.pressedMouseButtons != 0 ? "클릭" : "보조키 뗌")
                log.notice("끝 \(String(describing: target), privacy: .public): \(reason, privacy: .public), 닿은 손가락 \(fingers.count)")
            case .moved: break
            }
            controller.handle(event)
        }
        updateCursor()
    }

    private func handleTap(_ fingers: [Finger], keysHeld: Bool) {
        guard settings.usesTaps else { return taps = TapRecognizer() }
        taps.waitsForDouble = settings.twoTaps.action != .none
        // 클릭을 가로챌 권한이 없으면 버튼 상태로 실제 클릭을 구별한다
        if !canBlockScroll && !fingers.isEmpty && NSEvent.pressedMouseButtons != 0 { taps.cancel() }
        let wasWaiting = taps.isWaiting
        runTap(taps.update(fingers: fingers, keysHeld: keysHeld, time: lastFrame))
        guard taps.isWaiting, !wasWaiting else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + taps.doubleGap + 0.01) { [weak self] in
            guard let self else { return }
            self.runTap(self.taps.expire(time: ProcessInfo.processInfo.systemUptime))
        }
    }

    private func runTap(_ count: Int?) {
        guard let count else { return }
        let setting = count == 1 ? settings.oneTap : settings.twoTaps
        log.notice("탭 \(count)번: \(setting.action.rawValue, privacy: .public)")
        TapRunner.run(setting)
        refresh()
    }

    private func updateCursor() {
        guard recognizer.holdsCursor else {
            CursorLock.unlock()
            watchdog?.invalidate()
            watchdog = nil
            return
        }
        CursorLock.lock()
        CursorLock.hold()
        // 손을 뗐다는 신호를 놓쳐도 커서가 계속 묶여 있지 않게 한다
        if watchdog == nil {
            watchdog = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
                guard let self, ProcessInfo.processInfo.systemUptime - self.lastFrame > 0.5 else { return }
                self.handle([])
            }
        }
    }

    // 키보드 등 다른 곳에서 바꾼 값도 반영한다
    func refresh() {
        let newBrightness = Brightness.get(), newVolume = Volume.get()
        if brightness != newBrightness { brightness = newBrightness }
        if volume != newVolume { volume = newVolume }
    }
}
