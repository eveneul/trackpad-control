import AudioToolbox
import CoreAudio

// 지금 소리가 나오는 장치의 볼륨 (0.0 ~ 1.0)
enum Volume {
    private static func address(_ selector: AudioObjectPropertySelector,
                                _ scope: AudioObjectPropertyScope) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope,
                                   mElement: kAudioObjectPropertyElementMain)
    }

    private static func read<T: BitwiseCopyable>(_ object: AudioObjectID, _ addr: AudioObjectPropertyAddress,
                                _ initial: T) -> T? {
        var addr = addr, value = initial, size = UInt32(MemoryLayout<T>.size)
        return AudioObjectGetPropertyData(object, &addr, 0, nil, &size, &value) == noErr ? value : nil
    }

    private static func write<T: BitwiseCopyable>(_ object: AudioObjectID, _ addr: AudioObjectPropertyAddress,
                                 _ newValue: T) -> Bool {
        var addr = addr, value = newValue
        return AudioObjectSetPropertyData(object, &addr, 0, nil,
                                          UInt32(MemoryLayout<T>.size), &value) == noErr
    }

    private static let volumeAddress = address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                                               kAudioDevicePropertyScopeOutput)
    private static let muteAddress = address(kAudioDevicePropertyMute, kAudioDevicePropertyScopeOutput)

    private static var device: AudioDeviceID? {
        let id = read(AudioObjectID(kAudioObjectSystemObject),
                      address(kAudioHardwarePropertyDefaultOutputDevice, kAudioObjectPropertyScopeGlobal),
                      AudioDeviceID(kAudioObjectUnknown))
        return id == kAudioObjectUnknown ? nil : id
    }

    static func get() -> Float? {
        device.flatMap { read($0, volumeAddress, Float32(0)) }
    }

    static func set(_ value: Float) -> Bool {
        device.map { write($0, volumeAddress, Float32(min(max(value, 0), 1))) } ?? false
    }

    static var isMuted: Bool {
        device.flatMap { read($0, muteAddress, UInt32(0)) } == 1
    }

    @discardableResult
    static func setMuted(_ muted: Bool) -> Bool {
        device.map { write($0, muteAddress, UInt32(muted ? 1 : 0)) } ?? false
    }
}
