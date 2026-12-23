import TrackEdgeCore

/// Every option's on-screen name, kept out of the pure core.
protocol Labelled: Hashable {
    var label: String { get }
}

extension HapticLevel: Labelled {
    var label: String {
        switch self {
        case .off: "Off"
        case .light: "Soft"
        case .medium: "Normal"
        case .strong: "Firm"
        }
    }
}

extension ActiveArea: Labelled {
    var label: String {
        switch self {
        case .full: "All"
        case .threeQuarters: "¾"
        case .half: "½"
        case .quarter: "¼"
        }
    }
}

extension HoldKey: Labelled {
    var label: String {
        switch self {
        case .none: "None"
        case .fn: "fn"
        case .option: "⌥"
        }
    }
}

extension PanelAppearance: Labelled {
    var label: String {
        switch self {
        case .system: "Auto"
        case .dark: "Dark"
        case .light: "Light"
        }
    }
}

extension Corner: Labelled {
    var label: String {
        switch self {
        case .topLeft: "Top left"
        case .topRight: "Top right"
        case .bottomLeft: "Bottom left"
        case .bottomRight: "Bottom right"
        }
    }
}

extension CornerAction: Labelled {
    var label: String {
        switch self {
        case .none: "Nothing"
        case .mute: "Mute"
        case .muteMicrophone: "Mute microphone"
        case .playPause: "Play or pause"
        case .nextTrack: "Next track"
        case .previousTrack: "Previous track"
        case .missionControl: "Mission Control"
        case .showDesktop: "Show desktop"
        case .screenshot: "Take a screenshot"
        case .lockScreen: "Lock the Mac"
        case .sleepDisplay: "Turn off the display"
        case .screenSaver: "Screen saver"
        }
    }

    var symbol: String {
        switch self {
        case .none: "circle.dashed"
        case .mute: "speaker.slash.fill"
        case .muteMicrophone: "mic.slash.fill"
        case .playPause: "playpause.fill"
        case .nextTrack: "forward.end.fill"
        case .previousTrack: "backward.end.fill"
        case .missionControl: "rectangle.3.group"
        case .showDesktop: "menubar.dock.rectangle"
        case .screenshot: "camera.viewfinder"
        case .lockScreen: "lock.fill"
        case .sleepDisplay: "moon.fill"
        case .screenSaver: "sparkles.tv"
        }
    }

    /// These press keys on the user's behalf, which macOS guards.
    var needsAccess: Bool { [.playPause, .nextTrack, .previousTrack].contains(self) }
}
