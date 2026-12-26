import SwiftUI

// shadcn/ui의 중립색을 따른 단색 화면. 라이트·다크 모드에 맞춰 바뀐다
extension Color {
    static let surface = adaptive(0xFFFFFF, 0x0A0A0A)
    static let ink = adaptive(0x0A0A0A, 0xFAFAFA)
    static let subtle = adaptive(0x666666, 0xA1A1A1)       // 보조 글자
    static let muted = adaptive(0xF5F5F5, 0x262626)        // 묶음 배경
    static let line = adaptive(0xE5E5E5, 0x2E2E2E)         // 테두리
    static let accent = adaptive(0x171717, 0xE5E5E5)       // 켜짐, 선택
    static let onAccent = adaptive(0xFAFAFA, 0x171717)
    static let off = adaptive(0xD4D4D4, 0x404040)          // 꺼짐
    static let raised = adaptive(0xFFFFFF, 0x404040)       // 묶음 안에서 고른 칸
    static let sunlight = adaptive(0xFCD34D, 0xB45309)     // 밝기
    static let sound = adaptive(0x93C5FD, 0x1D4ED8)        // 볼륨

    private static func adaptive(_ light: Int, _ dark: Int) -> Color {
        Color(nsColor: NSColor(name: nil) {
            let hex = $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 255) / 255,
                           blue: CGFloat(hex & 255) / 255, alpha: 1)
        })
    }
}

extension View {
    // 단색 면과 얇은 테두리
    func card(radius: CGFloat = 10, border: Color = .line) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        return background(Color.surface, in: shape).clipShape(shape)
            .overlay { shape.strokeBorder(border, lineWidth: 1) }
    }
}

struct SolidSwitch: ToggleStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack {
                configuration.label
                Capsule().fill(configuration.isOn ? Color.accent : .off)
                    .frame(width: 36, height: 20)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle().fill(Color.surface).padding(2)
                    }
                    .opacity(isEnabled ? 1 : 0.5)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.12), value: configuration.isOn)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}
