import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Engine.shared.start()
    }
}

struct TrackpadControlApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra {
            Panel(engine: .shared)
        } label: {
            Image(nsImage: MenuBarIcon.image).accessibilityLabel("Trackpad Control")
        }
        .menuBarExtraStyle(.window)
    }
}
