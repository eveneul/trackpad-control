import CoreGraphics

// 맥북 내장 화면의 밝기 (0.0 ~ 1.0)
enum Brightness {
    static let minimum: Float = 0.05   // 화면이 꺼진 것처럼 보이지 않게 하는 최솟값

    private typealias Get = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias Set = @convention(c) (CGDirectDisplayID, Float) -> Int32

    private static let lib = PrivateFramework("DisplayServices")
    private static let getFunction = lib?.function("DisplayServicesGetBrightness", as: Get.self)
    private static let setFunction = lib?.function("DisplayServicesSetBrightness", as: Set.self)

    private static var display: CGDirectDisplayID? {
        var displays = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(16, &displays, &count) == .success else { return nil }
        return displays.prefix(Int(count)).first { CGDisplayIsBuiltin($0) != 0 }
    }

    static func get() -> Float? {
        guard let display, let getFunction else { return nil }
        var value: Float = 0
        return getFunction(display, &value) == 0 ? value : nil
    }

    static func set(_ value: Float) -> Bool {
        guard let display, let setFunction else { return false }
        return setFunction(display, min(max(value, minimum), 1)) == 0
    }
}
