import Foundation

enum FingerMode: String, CaseIterable {
    case one, two, both

    var title: String {
        switch self {
        case .one: return "한 손가락"
        case .two: return "두 손가락"
        case .both: return "둘 다"
        }
    }
    func allows(_ count: Int) -> Bool {
        (count == 1 && self != .two) || (count == 2 && self != .one)
    }
}

// 패널에서 바꾸는 설정. 바꾸는 즉시 저장되어 앱을 다시 켜도 유지된다
final class Settings: ObservableObject {
    static let sensitivityRange: ClosedRange<Double> = 0.4...2.0

    @Published var enabled: Bool { didSet { defaults.set(enabled, forKey: "enabled") } }
    @Published var sensitivity: Double { didSet { defaults.set(sensitivity, forKey: "sensitivity") } }
    @Published var fingers: FingerMode { didSet { defaults.set(fingers.rawValue, forKey: "fingers") } }
    @Published var keys: Set<ModifierKey> { didSet { defaults.set(keys.map(\.rawValue).sorted(), forKey: "keys") } }
    @Published var oneTap: TapSetting { didSet { save(oneTap, "oneTap") } }
    @Published var twoTaps: TapSetting { didSet { save(twoTaps, "twoTaps") } }

    var usesTaps: Bool { oneTap.action != .none || twoTaps.action != .none }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        enabled = defaults.object(forKey: "enabled") as? Bool ?? true
        let saved = defaults.object(forKey: "sensitivity") as? Double ?? 1.2
        sensitivity = min(max(saved, Self.sensitivityRange.lowerBound), Self.sensitivityRange.upperBound)
        fingers = defaults.string(forKey: "fingers").flatMap(FingerMode.init) ?? .both
        let savedKeys = Set((defaults.stringArray(forKey: "keys") ?? []).compactMap(ModifierKey.init))
        keys = savedKeys.isEmpty ? [.command] : savedKeys
        let tap = { (key: String) in
            defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(TapSetting.self, from: $0) }
        }
        oneTap = tap("oneTap") ?? TapSetting(action: .none)
        twoTaps = tap("twoTaps") ?? TapSetting(action: .screenshot)
    }

    private func save(_ tap: TapSetting, _ key: String) {
        defaults.set(try? JSONEncoder().encode(tap), forKey: key)
    }

    // 마지막 하나는 끌 수 없다. 키가 없으면 평소 커서 이동이 모두 제스처가 된다
    func toggle(_ key: ModifierKey) {
        let changed = keys.symmetricDifference([key])
        if !changed.isEmpty { keys = changed }
    }
}
