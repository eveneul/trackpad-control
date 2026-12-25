import Foundation

// 트랙패드에서 손가락 위치를 읽어 메인 스레드로 전달한다
enum Trackpad {
    private typealias Callback = @convention(c) (
        UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32
    ) -> Int32
    private typealias CreateDefault = @convention(c) () -> UnsafeMutableRawPointer?
    private typealias Register = @convention(c) (UnsafeMutableRawPointer, Callback) -> Void
    private typealias Start = @convention(c) (UnsafeMutableRawPointer, Int32) -> Int32

    private static var handler: (([Finger]) -> Void)?

    private static let onTouch: Callback = { _, touches, count, _, _ in
        var fingers: [Finger] = []
        if let touches {
            for i in 0..<Int(count) {
                let data = touches + i * 96
                // 상태 4 = 막 닿음, 5 = 닿아 있음. 떠 있거나 떼는 중인 손가락은 제외
                let state = data.load(fromByteOffset: 20, as: Int32.self)
                guard state == 4 || state == 5 else { continue }
                fingers.append(Finger(id: data.load(fromByteOffset: 16, as: Int32.self),
                                      x: data.load(fromByteOffset: 32, as: Float.self),
                                      y: data.load(fromByteOffset: 36, as: Float.self)))
            }
        }
        DispatchQueue.main.async { Trackpad.handler?(fingers) }
        return 0
    }

    static func start(_ handler: @escaping ([Finger]) -> Void) -> Bool {
        guard let lib = PrivateFramework("MultitouchSupport"),
              let create = lib.function("MTDeviceCreateDefault", as: CreateDefault.self),
              let register = lib.function("MTRegisterContactFrameCallback", as: Register.self),
              let start = lib.function("MTDeviceStart", as: Start.self),
              let device = create() else { return false }
        self.handler = handler
        register(device, onTouch)
        return start(device, 0) == 0
    }
}
