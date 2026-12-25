import CoreGraphics
import Foundation

func fail(_ message: String) -> Never {
    print(message)
    exit(1)
}

// 1. 비공개 프레임워크 열기 (touch.swift와 같은 방식)
let path = "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices"
guard let lib = dlopen(path, RTLD_NOW) else { fail("프레임워크를 열 수 없음") }

func load<T>(_ name: String, as type: T.Type) -> T {
    guard let symbol = dlsym(lib, name) else { fail("\(name) 함수가 없음") }
    return unsafeBitCast(symbol, to: type)
}

typealias GetBrightness = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
typealias SetBrightness = @convention(c) (CGDirectDisplayID, Float) -> Int32

let displayGet = load("DisplayServicesGetBrightness", as: GetBrightness.self)
let displaySet = load("DisplayServicesSetBrightness", as: SetBrightness.self)

// 2. 연결된 화면 중 맥북 내장 화면 찾기
func builtInDisplay() -> CGDirectDisplayID? {
    var displays = [CGDirectDisplayID](repeating: 0, count: 16)
    var count: UInt32 = 0
    guard CGGetOnlineDisplayList(16, &displays, &count) == .success else { return nil }
    return displays.prefix(Int(count)).first { CGDisplayIsBuiltin($0) != 0 }
}

// 3. 밝기 읽기 (0.0 ~ 1.0)
func getBrightness(_ display: CGDirectDisplayID) -> Float? {
    var value: Float = 0
    return displayGet(display, &value) == 0 ? value : nil
}

// 4. 밝기 바꾸기 (0~1을 벗어나면 잘라냄)
func setBrightness(_ display: CGDirectDisplayID, _ value: Float) -> Bool {
    displaySet(display, min(max(value, 0), 1)) == 0
}

// 실행: ./brightness        현재 밝기 보기
//       ./brightness 0.5    50%로 설정
//       ./brightness +0.05  5%p 올리기 (-0.05는 내리기)
guard let display = builtInDisplay() else { fail("내장 화면을 찾을 수 없음 (덮개가 닫혀 있나요?)") }
guard let current = getBrightness(display) else { fail("밝기를 읽을 수 없음") }

if CommandLine.arguments.count > 1 {
    let text = CommandLine.arguments[1]
    guard let number = Float(text), number.isFinite else { fail("숫자를 입력하세요. 예: 0.5, +0.05, -0.05") }
    let isRelative = text.hasPrefix("+") || text.hasPrefix("-")
    guard setBrightness(display, isRelative ? current + number : number) else { fail("밝기 변경 실패") }
}
print(String(format: "밝기: %.1f%%", (getBrightness(display) ?? current) * 100))
