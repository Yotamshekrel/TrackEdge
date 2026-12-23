import AudioToolbox
import CoreAudio

/// Volume and mute for whichever device is currently the default.
struct AudioControl {
    enum Direction { case output, input }

    let direction: Direction

    func volume() -> Double? {
        guard let device, let value: Float32 = read(device, volumeAddress, initial: 0) else { return nil }
        return Double(value)
    }

    func setVolume(_ level: Double) -> Bool {
        guard let device else { return false }
        return write(device, volumeAddress, Float32(level))
    }

    func isMuted() -> Bool? {
        guard let device, let value: UInt32 = read(device, muteAddress, initial: 0) else { return nil }
        return value != 0
    }

    func setMuted(_ muted: Bool) -> Bool {
        guard let device else { return false }
        return write(device, muteAddress, UInt32(muted ? 1 : 0))
    }

    private var scope: AudioObjectPropertyScope {
        direction == .output ? kAudioDevicePropertyScopeOutput : kAudioDevicePropertyScopeInput
    }

    private var volumeAddress: AudioObjectPropertyAddress {
        address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume, scope)
    }

    private var muteAddress: AudioObjectPropertyAddress { address(kAudioDevicePropertyMute, scope) }

    private var device: AudioObjectID? {
        let selector = direction == .output ? kAudioHardwarePropertyDefaultOutputDevice : kAudioHardwarePropertyDefaultInputDevice
        let system = AudioObjectID(kAudioObjectSystemObject)
        let id: AudioObjectID? = read(system, address(selector, kAudioObjectPropertyScopeGlobal), initial: AudioObjectID(kAudioObjectUnknown))
        return id == AudioObjectID(kAudioObjectUnknown) ? nil : id
    }

    private func address(_ selector: AudioObjectPropertySelector, _ scope: AudioObjectPropertyScope) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    private func read<Value: BitwiseCopyable>(_ object: AudioObjectID, _ address: AudioObjectPropertyAddress, initial: Value) -> Value? {
        var address = address, value = initial, size = UInt32(MemoryLayout<Value>.size)
        guard AudioObjectHasProperty(object, &address),
              AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value) == noErr
        else { return nil }
        return value
    }

    private func write<Value: BitwiseCopyable>(_ object: AudioObjectID, _ address: AudioObjectPropertyAddress, _ newValue: Value) -> Bool {
        var address = address, value = newValue, settable: DarwinBoolean = false
        guard AudioObjectHasProperty(object, &address),
              AudioObjectIsPropertySettable(object, &address, &settable) == noErr, settable.boolValue
        else { return false }
        return AudioObjectSetPropertyData(object, &address, 0, nil, UInt32(MemoryLayout<Value>.size), &value) == noErr
    }
}
