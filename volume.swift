import AudioToolbox
import CoreAudio
import Foundation

// 속성 주소: "무엇을" 읽고 쓸지 가리키는 값
func address(_ selector: AudioObjectPropertySelector,
             _ scope: AudioObjectPropertyScope) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(mSelector: selector, mScope: scope,
                               mElement: kAudioObjectPropertyElementMain)
}

func fail(_ message: String) -> Never {
    print(message)
    exit(1)
}

// 1. 지금 소리가 나오는 장치 찾기 (내장 스피커, 이어폰 등)
func defaultOutputDevice() -> AudioDeviceID? {
    var addr = address(kAudioHardwarePropertyDefaultOutputDevice, kAudioObjectPropertyScopeGlobal)
    var device = AudioDeviceID(kAudioObjectUnknown)
    var size = UInt32(MemoryLayout<AudioDeviceID>.size)
    let status = AudioObjectGetPropertyData(
        AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &device)
    return status == noErr && device != kAudioObjectUnknown ? device : nil
}

// 2. 볼륨 읽기 (0.0 ~ 1.0)
func getVolume(_ device: AudioDeviceID) -> Float? {
    var addr = address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                       kAudioDevicePropertyScopeOutput)
    var volume: Float32 = 0
    var size = UInt32(MemoryLayout<Float32>.size)
    let status = AudioObjectGetPropertyData(device, &addr, 0, nil, &size, &volume)
    return status == noErr ? volume : nil
}

// 3. 볼륨 바꾸기 (0~1을 벗어나면 잘라냄)
func setVolume(_ device: AudioDeviceID, _ value: Float) -> Bool {
    var addr = address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                       kAudioDevicePropertyScopeOutput)
    var volume = Float32(min(max(value, 0), 1))
    let size = UInt32(MemoryLayout<Float32>.size)
    return AudioObjectSetPropertyData(device, &addr, 0, nil, size, &volume) == noErr
}

// 실행: ./volume        현재 볼륨 보기
//       ./volume 0.3    30%로 설정
//       ./volume +0.05  5%p 올리기 (-0.05는 내리기)
guard let device = defaultOutputDevice() else { fail("출력 장치를 찾을 수 없음") }
guard let current = getVolume(device) else { fail("이 장치는 볼륨 조절을 지원하지 않음") }

if CommandLine.arguments.count > 1 {
    let text = CommandLine.arguments[1]
    guard let number = Float(text), number.isFinite else { fail("숫자를 입력하세요. 예: 0.3, +0.05, -0.05") }
    let isRelative = text.hasPrefix("+") || text.hasPrefix("-")
    guard setVolume(device, isRelative ? current + number : number) else { fail("볼륨 변경 실패") }
}
print(String(format: "볼륨: %.0f%%", (getVolume(device) ?? current) * 100))
