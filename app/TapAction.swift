import AppKit
import os

enum TapAction: String, CaseIterable, Codable {
    case mute, screenshot, app, lock, sleep, shortcut, none

    var title: String {
        switch self {
        case .mute: return "음소거"
        case .screenshot: return "영역 스크린샷"
        case .app: return "앱 열기"
        case .lock: return "화면 잠금"
        case .sleep: return "잠자기"
        case .shortcut: return "단축어 실행"
        case .none: return "사용 안 함"
        }
    }
    var symbol: String {
        switch self {
        case .mute: return "speaker.slash"
        case .screenshot: return "camera.viewfinder"
        case .app: return "arrow.up.forward.app"
        case .lock: return "lock"
        case .sleep: return "moon"
        case .shortcut: return "square.2.layers.3d"
        case .none: return "nosign"
        }
    }
}

// 탭 하나에 지정한 동작. 앱과 단축어는 무엇을 실행할지도 함께 저장한다
struct TapSetting: Codable, Equatable {
    var action: TapAction
    var appPath: String?
    var shortcut: String?

    var appName: String? {
        appPath.map { FileManager.default.displayName(atPath: $0).replacingOccurrences(of: ".app", with: "") }
    }
    // 패널에 보여 줄 이름
    var title: String {
        switch action {
        case .app: return appName ?? action.title
        case .shortcut: return shortcut ?? action.title
        default: return action.title
        }
    }
}

enum TapRunner {
    static func run(_ setting: TapSetting) {
        switch setting.action {
        case .none: break
        case .mute:
            guard Volume.setMuted(!Volume.isMuted) else { return }
            SystemOverlay.show(.volume, value: Volume.isMuted ? 0 : Volume.get() ?? 0)
        case .screenshot:
            // 화면 기록 권한이 없으면 배경화면만 찍히므로 먼저 권한을 요청한다
            guard CGPreflightScreenCaptureAccess() else { CGRequestScreenCaptureAccess(); return }
            guard screenshot?.isRunning != true else { return }   // 이미 영역을 고르는 중
            let saved = UserDefaults(suiteName: "com.apple.screencapture")
            screenshot = launch("/usr/sbin/screencapture", screenshotArguments(
                target: saved?.string(forKey: "target"), location: saved?.string(forKey: "location")))
        case .app:
            guard let path = setting.appPath else { return }
            NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: path), configuration: .init())
        case .lock: _ = lockScreen?()
        case .sleep: launch("/usr/bin/pmset", ["sleepnow"])
        case .shortcut:
            guard let name = setting.shortcut else { return }
            launch("/usr/bin/shortcuts", ["run", name])
        }
    }

    private static var screenshot: Process?
    private static let log = Logger(subsystem: "com.eveneul.trackpad-control", category: "tap")

    // ⇧⌘5의 옵션에서 고른 저장 위치를 따른다 (클립보드 또는 폴더, 기본은 데스크탑)
    static func screenshotArguments(target: String?, location: String?, date: Date = Date()) -> [String] {
        if target == "clipboard" { return ["-i", "-s", "-c"] }
        let folder = NSString(string: location ?? "~/Desktop").expandingTildeInPath
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd HH.mm.ss"
        return ["-i", "-s", "\(folder)/스크린샷 \(format.string(from: date)).png"]
    }

    // 화면 잠금은 공개된 방법이 없어 비공개 프레임워크를 쓴다
    static let lockScreen = PrivateFramework("login")?
        .function("SACLockScreenImmediate", as: (@convention(c) () -> Int32).self)

    static func shortcutNames() async -> [String] {
        await Task.detached {
            let process = Process(), pipe = Pipe()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
            process.arguments = ["list"]
            process.standardOutput = pipe
            guard (try? process.run()) != nil else { return [] }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(decoding: data, as: UTF8.self).split(separator: "\n").map(String.init).sorted()
        }.value
    }

    @discardableResult
    private static func launch(_ path: String, _ arguments: [String]) -> Process? {
        let process = Process(), errors = Pipe()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardError = errors
        process.terminationHandler = {
            guard $0.terminationStatus != 0 else { return }
            let message = String(decoding: errors.fileHandleForReading.availableData, as: UTF8.self)
            log.error("\(path, privacy: .public) 실패 \($0.terminationStatus): \(message, privacy: .public)")
        }
        do { try process.run() } catch {
            log.error("\(path, privacy: .public) 실행 못 함: \(error.localizedDescription, privacy: .public)")
            return nil
        }
        return process
    }
}
