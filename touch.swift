import Foundation

// 1. 비공개 프레임워크 열기
let path = "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"
guard let lib = dlopen(path, RTLD_NOW) else { fatalError("프레임워크를 열 수 없음") }

func load<T>(_ name: String, as type: T.Type) -> T {
    guard let symbol = dlsym(lib, name) else { fatalError("\(name) 함수가 없음") }
    return unsafeBitCast(symbol, to: type)
}

// 2. 사용할 함수의 모양 정의
typealias Callback = @convention(c) (
    UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32
) -> Int32
typealias CreateDefault = @convention(c) () -> UnsafeMutableRawPointer?
typealias Register = @convention(c) (UnsafeMutableRawPointer, Callback) -> Void
typealias Start = @convention(c) (UnsafeMutableRawPointer, Int32) -> Int32

let createDefault = load("MTDeviceCreateDefault", as: CreateDefault.self)
let register = load("MTRegisterContactFrameCallback", as: Register.self)
let start = load("MTDeviceStart", as: Start.self)

// 3. 손가락이 닿아 있는 동안 계속 호출되는 함수
let onTouch: Callback = { _, touches, count, _, _ in
    guard let touches, count > 0 else { return 0 }
    for i in 0..<Int(count) {
        let finger = touches + i * 96   // 손가락 하나의 데이터 = 96바이트
        let id = finger.load(fromByteOffset: 16, as: Int32.self)
        let x = finger.load(fromByteOffset: 32, as: Float.self)
        let y = finger.load(fromByteOffset: 36, as: Float.self)
        let side = x < 0.5 ? "왼쪽" : "오른쪽"
        print(String(format: "손가락 %d  x=%.2f  y=%.2f  ", id, x, y) + side)
    }
    return 0
}

// 4. 트랙패드에 연결하고 계속 대기
guard let device = createDefault() else { fatalError("트랙패드를 찾을 수 없음") }
register(device, onTouch)
let result = start(device, 0)
guard result == 0 else { fatalError("시작 실패: \(result)") }
setvbuf(stdout, nil, _IOLBF, 0)
print("트랙패드를 만져 보세요. 종료: Ctrl+C")
RunLoop.main.run()
