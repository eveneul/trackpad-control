import CoreGraphics
import Foundation

// 트랙패드, 제스처 판정, 스크롤 막기를 연결하고 화면에 보여 줄 상태를 알린다
final class Engine: ObservableObject {
    static let shared = Engine()

    @Published var brightness: Float?
    @Published var volume: Float?
    @Published var hasPermission = false
    @Published var trackpadConnected = true

    private var recognizer = GestureRecognizer()
    private let controller = Controller()

    func start() {
        controller.onChange = { [weak self] in self?.refresh() }
        refresh()

        trackpadConnected = Trackpad.start { [weak self] fingers in
            guard let self else { return }
            // 다른 보조키 없이 커맨드만 눌렀는지 확인
            let flags = CGEventSource.flagsState(.combinedSessionState)
            let command = flags.contains(.maskCommand)
                && flags.isDisjoint(with: [.maskShift, .maskControl, .maskAlternate])
            if let event = self.recognizer.update(fingers: fingers, command: command) {
                self.controller.handle(event)
            }
        }

        if startScrollBlocker() { return }
        // 권한이 생길 때까지 기다린다 (그동안에도 조절은 동작)
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] timer in
            if self?.startScrollBlocker() ?? true { timer.invalidate() }
        }
    }

    // 키보드 등 다른 곳에서 바꾼 값도 반영한다
    func refresh() {
        let newBrightness = Brightness.get(), newVolume = Volume.get()
        if brightness != newBrightness { brightness = newBrightness }
        if volume != newVolume { volume = newVolume }
    }

    private func startScrollBlocker() -> Bool {
        guard ScrollBlocker.hasPermission,
              ScrollBlocker.start(isCapturing: { [weak self] in self?.recognizer.isCapturing ?? false })
        else { return false }
        hasPermission = true
        return true
    }
}
