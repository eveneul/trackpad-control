import SwiftUI

// 메뉴바 아이콘을 눌렀을 때 나오는 화면. 트랙패드처럼 왼쪽은 밝기, 오른쪽은 볼륨
struct Panel: View {
    @ObservedObject var engine: Engine
    @ObservedObject var settings: Settings
    @State private var picking: KeyPath<Settings, TapSetting>?
    @StateObject private var loginItem = LoginItem()
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(engine: Engine) {
        self.engine = engine
        settings = engine.settings
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                LevelPane(title: "밝기", symbol: "sun.max.fill", value: engine.brightness, color: .sunlight)
                LevelPane(title: "볼륨", symbol: "speaker.wave.2.fill", value: engine.volume, color: .sound)
            }
            .frame(height: 150)

            if !engine.trackpadConnected {
                Text("트랙패드에 연결할 수 없음").font(.callout)
            }
            HStack(spacing: 8) {
                tapTile("한 번 탭", \.oneTap)
                tapTile("두 번 탭", \.twoTaps)
            }
            if let picking {
                TapPicker(title: picking == \.oneTap ? "한 번 탭" : "두 번 탭",
                          setting: Binding(get: { settings[keyPath: picking] }, set: { set(picking, $0) }),
                          done: { self.picking = nil })
            } else {
                controls
            }
            if (settings.fingers != .one || settings.usesTaps) && !engine.canBlockScroll {
                Button { ScrollBlocker.requestPermission() } label: {
                    row("손쉬운 사용 권한 허용", symbol: "hand.raised.fill")
                }
                .buttonStyle(.plain)
            }

            Button { NSApplication.shared.terminate(nil) } label: { row("종료", symbol: "power") }
                .buttonStyle(.plain)
        }
        .foregroundStyle(Color.ink)
        .padding(12)
        .frame(width: 292)
        .background(Color.surface)
        .onAppear { engine.refresh(); loginItem.refresh() }
        .onReceive(tick) { _ in engine.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            loginItem.refresh()   // 시스템 설정에서 바꾼 상태도 반영
        }
    }

    private func set(_ tap: KeyPath<Settings, TapSetting>, _ value: TapSetting) {
        if tap == \.oneTap { settings.oneTap = value } else { settings.twoTaps = value }
    }

    private func tapTile(_ title: String, _ tap: KeyPath<Settings, TapSetting>) -> some View {
        Button { picking = picking == tap ? nil : tap } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.caption).foregroundStyle(Color.subtle)
                    Text(settings[keyPath: tap].title).fontWeight(.medium).lineLimit(1)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(Color.subtle)
            }
            .padding(.horizontal, 12)
            .frame(height: 52)
            .contentShape(.rect)
            .card(radius: 8, border: picking == tap ? .accent : .line)
        }
        .buttonStyle(.plain)
    }

    private var controls: some View {
        VStack(spacing: 12) {
            Toggle(isOn: $settings.enabled) {
                Text("\(ModifierKey.label(settings.keys)) 제스처 사용").frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(SolidSwitch())

            Group {
                keyButtons
                fingerTabs

                HStack(spacing: 8) {
                    Text("느림").font(.callout).foregroundStyle(Color.subtle)
                    Slider(value: $settings.sensitivity, in: Settings.sensitivityRange)
                        .accessibilityLabel("감도")
                    Text("빠름").font(.callout).foregroundStyle(Color.subtle)
                }
            }
            .disabled(!settings.enabled)

            Rectangle().fill(Color.line).frame(height: 1)
            Toggle(isOn: Binding(get: { loginItem.isOn }, set: { loginItem.set($0) })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("로그인할 때 자동 실행")
                    if let message = loginItem.message {
                        Text(message).font(.caption).foregroundStyle(Color.subtle)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(SolidSwitch())
            .disabled(!loginItem.isInstalled)
        }
        .tint(.accent)
        .padding(14)
        .card()
    }

    private var fingerTabs: some View {
        HStack(spacing: 0) {
            ForEach(FingerMode.allCases, id: \.self) { mode in
                let isOn = settings.fingers == mode
                Button { settings.fingers = mode } label: {
                    Text(mode.title).fontWeight(.medium)
                        .frame(maxWidth: .infinity, minHeight: 26)
                        .background {
                            if isOn {
                                RoundedRectangle(cornerRadius: 6).fill(Color.raised)
                                    .shadow(color: .black.opacity(0.12), radius: 1, y: 1)
                            }
                        }
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Color.muted, in: .rect(cornerRadius: 8))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("손가락 수")
    }

    // 누를 키 고르기. 여러 개를 켜면 함께 눌러야 한다
    private var keyButtons: some View {
        HStack(spacing: 6) {
            ForEach(ModifierKey.allCases, id: \.self) { key in
                let isOn = settings.keys.contains(key)
                Button { settings.toggle(key) } label: {
                    Text(key.symbol)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(isOn ? Color.onAccent : .ink)
                        .frame(maxWidth: .infinity, minHeight: 30)
                        .background(isOn ? Color.accent : .surface, in: .rect(cornerRadius: 8))
                        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Color.line, lineWidth: 1) }
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .help(key.title)
                .accessibilityLabel(key.title)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }

    private func row(_ title: String, symbol: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Image(systemName: symbol).foregroundStyle(Color.subtle)
        }
        .fontWeight(.medium)
        .padding(.horizontal, 14)
        .frame(height: 36)
        .contentShape(.rect)
        .card(radius: 8)
    }
}

private struct LevelPane: View {
    let title: String
    let symbol: String
    let value: Float?
    let color: Color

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
        .foregroundStyle(Color.ink)
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(alignment: .bottom) {
            GeometryReader { area in
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    color.frame(height: area.size.height * CGFloat(value ?? 0))
                }
            }
        }
        .card()
        .animation(.easeOut(duration: 0.15), value: value)
        .accessibilityElement(children: .combine)
    }
}

// 탭에 지정할 동작 고르기
private struct TapPicker: View {
    let title: String
    @Binding var setting: TapSetting
    let done: () -> Void
    @State private var shortcuts: [String] = []

    var body: some View {
        VStack(spacing: 2) {
            HStack {
                Text(title).fontWeight(.semibold)
                Spacer()
                Button("완료", action: done).buttonStyle(.plain).fontWeight(.medium)
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 6)
            ForEach(TapAction.allCases, id: \.self) { action in
                if action == .shortcut {
                    Menu {
                        ForEach(shortcuts, id: \.self) { name in
                            Button(name) { setting.shortcut = name; setting.action = .shortcut }
                        }
                        if shortcuts.isEmpty { Text("단축어 앱에 만든 단축어가 없음") }
                    } label: { row(action) }
                    .menuStyle(.button)
                } else {
                    Button { action == .app ? chooseApp() : (setting.action = action) } label: { row(action) }
                }
            }
            .buttonStyle(.plain)
        }
        .padding(8)
        .card()
        .task { shortcuts = await TapRunner.shortcutNames() }
    }

    private func row(_ action: TapAction) -> some View {
        let isOn = setting.action == action
        let detail = action == .app ? setting.appName : action == .shortcut ? setting.shortcut : nil
        return HStack(spacing: 10) {
            Image(systemName: action.symbol).frame(width: 18)
            Text(action.title)
            Spacer()
            Text(detail ?? "").font(.caption).foregroundStyle(Color.subtle).lineLimit(1)
            Image(systemName: "checkmark").opacity(isOn ? 1 : 0)
        }
        .padding(.horizontal, 10)
        .frame(height: 32)
        .background(isOn ? Color.muted : .clear, in: .rect(cornerRadius: 6))
        .contentShape(.rect)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func chooseApp() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.prompt = "선택"
        NSApplication.shared.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        setting.appPath = url.path
        setting.action = .app
    }
}
