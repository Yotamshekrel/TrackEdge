import AppKit
import TrackEdgeCore

/// The app's whole view of macOS. Screens and logic only ever see this protocol.
@MainActor
protocol SystemControlling {
    var isAccessAllowed: Bool { get }
    /// macOS holds the keyboard light off while the room is bright.
    var isKeyLightLocked: Bool { get }
    func requestAccess()
    /// 0...1, or nil when this Mac has no such control right now.
    func level(of control: Control) -> Double?
    func setLevel(_ level: Double, of control: Control) -> Bool
    func isMuted() -> Bool?
    func setMuted(_ muted: Bool) -> Bool
    func isMicrophoneMuted() -> Bool?
    func setMicrophoneMuted(_ muted: Bool) -> Bool
    func press(_ key: KeyPresser.MediaKey)
    func seek(steps: Int)
    func tick(_ level: HapticLevel, on deviceID: UInt64?)
    /// Runs an action that needs no permission and shows its own result.
    func perform(_ action: CornerAction) -> Bool
}

@MainActor
final class SystemControls: SystemControlling {
    private let output = AudioControl(direction: .output)
    private let input = AudioControl(direction: .input)
    private let display = BrightnessControl()
    private let keyboard = KeyLightControl()
    private let keys = KeyPresser()
    private let haptics = Haptics()
    private let actions = SystemActions()

    var isAccessAllowed: Bool { keys.isAllowed }
    var isKeyLightLocked: Bool { keyboard.isLockedByBrightRoom }
    func requestAccess() { keys.requestAccess() }

    func level(of control: Control) -> Double? {
        switch control {
        case .volume: output.volume()
        case .brightness: display.level()
        case .keyLight: keyboard.level()
        case .media: nil
        }
    }

    func setLevel(_ level: Double, of control: Control) -> Bool {
        switch control {
        case .volume: output.setVolume(level)
        case .brightness: display.setLevel(level)
        case .keyLight: keyboard.setLevel(level)
        case .media: false
        }
    }

    func isMuted() -> Bool? { output.isMuted() }
    func setMuted(_ muted: Bool) -> Bool { output.setMuted(muted) }
    func isMicrophoneMuted() -> Bool? { input.isMuted() }
    func setMicrophoneMuted(_ muted: Bool) -> Bool { input.setMuted(muted) }
    func press(_ key: KeyPresser.MediaKey) { keys.press(key) }
    func seek(steps: Int) { keys.pressArrow(forward: steps > 0, times: abs(steps)) }
    func tick(_ level: HapticLevel, on deviceID: UInt64?) { haptics.tick(level, on: deviceID) }

    func perform(_ action: CornerAction) -> Bool {
        switch action {
        case .missionControl: actions.openMissionControl()
        case .showDesktop: actions.showDesktop()
        case .screenshot: actions.openScreenshot()
        case .lockScreen: actions.lockScreen()
        case .sleepDisplay: actions.sleepDisplay()
        case .screenSaver: actions.startScreenSaver()
        case .none, .mute, .muteMicrophone, .playPause, .nextTrack, .previousTrack: false
        }
    }
}
