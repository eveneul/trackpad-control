import CoreGraphics

// 제스처에 쓸 수 있는 보조키. 여러 개를 고르면 모두 함께 눌러야 한다
enum ModifierKey: String, CaseIterable {
    case control, option, shift, command, function

    var symbol: String {
        switch self {
        case .control: return "⌃"
        case .option: return "⌥"
        case .shift: return "⇧"
        case .command: return "⌘"
        case .function: return "fn"
        }
    }
    var title: String {
        switch self {
        case .control: return "컨트롤"
        case .option: return "옵션"
        case .shift: return "시프트"
        case .command: return "커맨드"
        case .function: return "fn"
        }
    }
    private var flag: CGEventFlags {
        switch self {
        case .control: return .maskControl
        case .option: return .maskAlternate
        case .shift: return .maskShift
        case .command: return .maskCommand
        case .function: return .maskSecondaryFn
        }
    }

    // 고른 키만 정확히 눌렀는지. fn은 화살표 키 등에도 붙는 표시라서, 고르지 않았으면 눌려 있어도 무시한다
    static func matches(_ flags: CGEventFlags, keys: Set<ModifierKey>) -> Bool {
        !keys.isEmpty && allCases.allSatisfy { key in
            if key == .function && !keys.contains(key) { return true }
            return flags.contains(key.flag) == keys.contains(key)
        }
    }
    static func label(_ keys: Set<ModifierKey>) -> String {
        allCases.filter(keys.contains).map(\.symbol).joined(separator: " ")
    }
}
