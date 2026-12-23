import Foundation
import TrackEdgeCore
@testable import TrackEdge

@MainActor
final class FakeSystem: SystemControlling {
    var isAccessAllowed = true
    var isKeyLightLocked = false
    var levels: [Control: Double] = [.volume: 0.5, .brightness: 0.5, .keyLight: 0.5]
    var muted: Bool? = false
    var microphoneMuted: Bool? = false
    var actionsSucceed = true
    private(set) var ticks = 0
    private(set) var pressed: [KeyPresser.MediaKey] = []
    private(set) var seeks: [Int] = []
    private(set) var performed: [CornerAction] = []

    func requestAccess() {}
    func level(of control: Control) -> Double? { levels[control] }
    func setLevel(_ level: Double, of control: Control) -> Bool {
        guard levels[control] != nil, !(control == .keyLight && isKeyLightLocked) else { return false }
        levels[control] = level
        return true
    }
    func isMuted() -> Bool? { muted }
    func setMuted(_ value: Bool) -> Bool {
        guard muted != nil else { return false }
        muted = value
        return true
    }
    func isMicrophoneMuted() -> Bool? { microphoneMuted }
    func setMicrophoneMuted(_ value: Bool) -> Bool {
        guard microphoneMuted != nil else { return false }
        microphoneMuted = value
        return true
    }
    func press(_ key: KeyPresser.MediaKey) { pressed.append(key) }
    func seek(steps: Int) { seeks.append(steps) }
    func tick(_ level: HapticLevel, on deviceID: UInt64?) { ticks += 1 }
    func perform(_ action: CornerAction) -> Bool {
        performed.append(action)
        return actionsSucceed
    }
}
