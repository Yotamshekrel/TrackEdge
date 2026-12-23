import TrackEdgeCore

/// What the on-screen pill says.
enum HUDMessage: Equatable {
    case level(Control, Double)
    case note(symbol: String, text: String, control: Control)

    /// What VoiceOver says.
    var spoken: String {
        switch self {
        case let .level(control, level): "\(control.title) \(Int((level * 100).rounded())) percent"
        case let .note(_, text, _): text
        }
    }

    static let muted = HUDMessage.note(symbol: "speaker.slash.fill", text: "Muted", control: .volume)
    static let needsAccess = HUDMessage.note(symbol: "lock.fill", text: "Allow access in TrackEdge first", control: .media)

    static func microphone(isMuted: Bool) -> HUDMessage {
        .note(symbol: isMuted ? "mic.slash.fill" : "mic.fill", text: isMuted ? "Microphone off" : "Microphone on", control: .volume)
    }

    static func skipped(forward: Bool) -> HUDMessage {
        .note(symbol: forward ? "forward.end.fill" : "backward.end.fill", text: forward ? "Next" : "Previous", control: .media)
    }

    static func seeking(steps: Int) -> HUDMessage {
        let count = abs(steps)
        let text = steps == 0 ? "Back where you started" : "\(count) \(count == 1 ? "step" : "steps") \(steps > 0 ? "ahead" : "back")"
        return .note(symbol: steps < 0 ? "gobackward" : "goforward", text: text, control: .media)
    }

    static func unavailable(_ control: Control) -> HUDMessage {
        .note(symbol: "slash.circle", text: "\(control.title) unavailable", control: control)
    }

    static let roomTooBright = HUDMessage.note(symbol: "sun.max.trianglebadge.exclamationmark", text: "Too bright for key light", control: .keyLight)

    static let failed = HUDMessage.note(symbol: "exclamationmark.triangle.fill", text: "That didn't work", control: .brightness)
}
