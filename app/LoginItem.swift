import Foundation
import ServiceManagement

// 로그인할 때 자동 실행. 상태는 macOS가 관리하므로 따로 저장하지 않는다
final class LoginItem: ObservableObject {
    @Published private(set) var isOn = false
    @Published private(set) var message: String?

    // 빌드 폴더의 앱을 등록하면 다시 빌드할 때 깨질 수 있어 설치된 앱에서만 허용한다
    let isInstalled = Bundle.main.bundlePath.hasPrefix("/Applications/")

    init() { refresh() }

    func refresh() {
        guard isInstalled else {
            message = "응용 프로그램 폴더에 설치하면 켤 수 있음"
            return
        }
        let status = SMAppService.mainApp.status
        isOn = status == .enabled || status == .requiresApproval
        message = status == .requiresApproval ? "시스템 설정 > 로그인 항목에서 허용 필요" : nil
    }

    func set(_ on: Bool) {
        var failure: String?
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            failure = "변경 실패: \(error.localizedDescription)"
        }
        refresh()
        if SMAppService.mainApp.status == .requiresApproval {
            if on { SMAppService.openSystemSettingsLoginItems() }
        } else if let failure {
            message = failure
        }
    }
}
