/// A side of the trackpad.
public enum Edge: String, Codable, CaseIterable, Sendable {
    case left, right, top, bottom

    public var isVertical: Bool { self == .left || self == .right }
}

public enum Corner: String, Codable, CaseIterable, Sendable, CodingKeyRepresentable {
    case topLeft, topRight, bottomLeft, bottomRight
}

/// What an edge changes.
public enum Control: String, Codable, CaseIterable, Sendable {
    case brightness, volume, keyLight, media
}

public enum HapticLevel: String, Codable, CaseIterable, Sendable {
    case off, light, medium, strong
}

/// How much of the left and right edges can start a slide, measured from the bottom.
public enum ActiveArea: String, Codable, CaseIterable, Sendable {
    case full, threeQuarters, half, quarter

    public var fraction: Double {
        switch self {
        case .full: 1
        case .threeQuarters: 0.75
        case .half: 0.5
        case .quarter: 0.25
        }
    }
}

public enum HoldKey: String, Codable, CaseIterable, Sendable {
    case none, fn, option
}

public enum MediaMode: String, Codable, CaseIterable, Sendable {
    /// One swipe, one track.
    case tracks
    /// Every step nudges the front video with an arrow key.
    case seek
}

public enum PanelAppearance: String, Codable, CaseIterable, Sendable {
    case system, dark, light
}

public enum CornerAction: String, Codable, CaseIterable, Sendable {
    case none
    case mute, muteMicrophone
    case playPause, nextTrack, previousTrack
    case missionControl, showDesktop, screenshot
    case lockScreen, sleepDisplay, screenSaver
}
