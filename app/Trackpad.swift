import Foundation

// 트랙패드에서 손가락 위치를 읽어 메인 스레드로 전달한다
enum Trackpad {
    private typealias Callback = @convention(c) (
        UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32
    ) -> Int32
    private typealias CreateDefault = @convention(c) () -> UnsafeMutableRawPointer?
    private typealias Register = @convention(c) (UnsafeMutableRawPointer, Callback) -> Void
    private typealias Start = @convention(c) (UnsafeMutableRawPointer, Int32) -> Int32

    private typealias Stop = @convention(c) (UnsafeMutableRawPointer) -> Int32
    private typealias IsRunning = @convention(c) (UnsafeMutableRawPointer) -> Bool

    private static let lib = PrivateFramework("MultitouchSupport")
    private static var device: UnsafeMutableRawPointer?
    private static var handler: (([Finger]) -> Void)?

    private static let onTouch: Callback = { _, touches, count, _, _ in
        var fingers: [Finger] = []
        if let touches {
            for i in 0..<Int(count) {
                let data = touches + i * 96
                // 상태 4 = 닿아 있음, 5 = 막 떼는 중. 떠 있거나 이미 뗀 손가락은 제외
                let state = data.load(fromByteOffset: 20, as: Int32.self)
                guard state == 4 || state == 5 else { continue }
                fingers.append(Finger(id: data.load(fromByteOffset: 16, as: Int32.self),
                                      x: data.load(fromByteOffset: 32, as: Float.self),
                                      y: data.load(fromByteOffset: 36, as: Float.self),
                                      lifting: state == 5))
            }
        }
        DispatchQueue.main.async { Trackpad.handler?(fingers) }
        return 0
    }

    static func start(_ handler: @escaping ([Finger]) -> Void) -> Bool {
        self.handler = handler
        return connect()
    }

    // 잠자기에서 깨어난 뒤처럼 연결이 끊겼을 수 있을 때 새로 연결한다
    static func reconnect() -> Bool {
        if let device, let lib {
            lib.function("MTUnregisterContactFrameCallback", as: Register.self)?(device, onTouch)
            _ = lib.function("MTDeviceStop", as: Stop.self)?(device)
        }
        device = nil
        return connect()
    }

    static var isRunning: Bool {
        guard let device, let check = lib?.function("MTDeviceIsRunning", as: IsRunning.self) else { return false }
        return check(device)
    }

    private static func connect() -> Bool {
        guard let lib,
              let create = lib.function("MTDeviceCreateDefault", as: CreateDefault.self),
              let register = lib.function("MTRegisterContactFrameCallback", as: Register.self),
              let start = lib.function("MTDeviceStart", as: Start.self),
              let new = create() else { return false }
        device = new
        register(new, onTouch)
        return start(new, 0) == 0
    }
}
