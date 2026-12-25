import SwiftUI

extension Color {
    static let sunlight = Color(red: 1.0, green: 0.70, blue: 0.20)   // 밝기
    static let sound = Color(red: 0.16, green: 0.55, blue: 1.0)      // 볼륨
}

extension View {
    // macOS 26 이상: 진짜 리퀴드 글래스 / 그 이전: 반투명 재질과 빛나는 테두리로 흉내
    @ViewBuilder
    func glass<S: InsettableShape>(in shape: S) -> some View {
        if #available(macOS 26, *) {
            glassEffect(.regular, in: shape)
        } else {
            background {
                shape.fill(.ultraThinMaterial)
                    .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
            }
                .overlay {
                    shape.strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.7), .white.opacity(0.1), .white.opacity(0.35)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1)
                }
        }
    }
}
