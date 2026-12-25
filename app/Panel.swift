import SwiftUI

// 메뉴바 아이콘을 눌렀을 때 나오는 화면. 트랙패드처럼 왼쪽은 밝기, 오른쪽은 볼륨
struct Panel: View {
    @ObservedObject var engine: Engine
    @ObservedObject var settings: Settings
    @StateObject private var loginItem = LoginItem()
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(engine: Engine) {
        self.engine = engine
        settings = engine.settings
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 6) {
                LevelPane(title: "밝기", symbol: "sun.max.fill", value: engine.brightness, color: .sunlight,
                          shape: .rect(topLeadingRadius: 22, bottomLeadingRadius: 22,
                                       bottomTrailingRadius: 7, topTrailingRadius: 7, style: .continuous))
                LevelPane(title: "볼륨", symbol: "speaker.wave.2.fill", value: engine.volume, color: .sound,
                          shape: .rect(topLeadingRadius: 7, bottomLeadingRadius: 7,
                                       bottomTrailingRadius: 22, topTrailingRadius: 22, style: .continuous))
            }
            .frame(height: 168)

            if !engine.trackpadConnected {
                Text("트랙패드에 연결할 수 없음").font(.callout)
            }
            controls
            if settings.fingers != .one && !engine.canBlockScroll {
                Button { ScrollBlocker.requestPermission() } label: {
                    row("스크롤 막기 권한 허용", symbol: "hand.raised.fill")
                }
                .buttonStyle(.plain)
            }

            Button { NSApplication.shared.terminate(nil) } label: { row("종료", symbol: "power") }
                .buttonStyle(.plain)
        }
        .padding(16)
        .frame(width: 292)
        .onAppear { engine.refresh(); loginItem.refresh() }
        .onReceive(tick) { _ in engine.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            loginItem.refresh()   // 시스템 설정에서 바꾼 상태도 반영
        }
    }

    private var controls: some View {
        VStack(spacing: 12) {
            Toggle(isOn: $settings.enabled) {
                Text("⌘ 제스처 사용").frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)

            Group {
                Picker("손가락 수", selection: $settings.fingers) {
                    ForEach(FingerMode.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                HStack(spacing: 8) {
                    Text("느림").font(.callout).foregroundStyle(.secondary)
                    Slider(value: $settings.sensitivity, in: Settings.sensitivityRange)
                        .accessibilityLabel("감도")
                    Text("빠름").font(.callout).foregroundStyle(.secondary)
                }
            }
            .disabled(!settings.enabled)

            Divider()
            Toggle(isOn: Binding(get: { loginItem.isOn }, set: { loginItem.set($0) })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("로그인할 때 자동 실행")
                    if let message = loginItem.message {
                        Text(message).font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)
            .disabled(!loginItem.isInstalled)
        }
        .tint(.sound)
        .padding(14)
        .glass(in: .rect(cornerRadius: 20, style: .continuous))
    }

    private func row(_ title: String, symbol: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Image(systemName: symbol).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .frame(height: 38)
        .contentShape(.capsule)
        .glass(in: .capsule)
    }
}

private struct LevelPane: View {
    let title: String
    let symbol: String
    let value: Float?
    let color: Color
    let shape: UnevenRoundedRectangle
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading) {
            Text(value.map { "\(Int(($0 * 100).rounded()))%" } ?? "조절 불가")
                .font(.system(size: value == nil ? 15 : 26, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Spacer()
            HStack(spacing: 6) {
                Image(systemName: symbol)
                Text(title)
            }
            .font(.callout.weight(.medium))
        }
        .foregroundStyle(scheme == .dark ? Color.white : Color.black.opacity(0.85))
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(alignment: .bottom) {
            GeometryReader { area in
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    LinearGradient(colors: [color.opacity(0.75), color.opacity(0.45)],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: area.size.height * CGFloat(value ?? 0))
                }
            }
        }
        .clipShape(shape)
        .glass(in: shape)
        .animation(.easeOut(duration: 0.15), value: value)
        .accessibilityElement(children: .combine)
    }
}
