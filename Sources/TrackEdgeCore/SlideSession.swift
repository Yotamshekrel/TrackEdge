/// Something the app should do because of a slide.
public enum SlideCommand: Equatable, Sendable {
    case adjust(Control, steps: Int, stepSize: Double)
    case skip(forward: Bool)
    case seek(steps: Int)
}

/// Turns continuous finger travel into whole steps for one slide.
public struct SlideSession: Equatable, Sendable {
    static let stepSize = 1.0 / 16
    static let finePerStep = 4.0
    static let skipDistance = 0.12
    /// Absorbs floating point dust, so sixteen sixteenths make a whole.
    private static let tolerance = 1e-9

    public let control: Control
    private let preferences: Preferences
    private let travel: Double
    private let hasSkipped: Bool

    public init(control: Control, preferences: Preferences) {
        self.init(control: control, preferences: preferences, travel: 0, hasSkipped: false)
    }

    private init(control: Control, preferences: Preferences, travel: Double, hasSkipped: Bool) {
        self.control = control
        self.preferences = preferences
        self.travel = travel
        self.hasSkipped = hasSkipped
    }

    public func moved(by delta: Double, isFineKeyDown: Bool) -> (SlideSession, SlideCommand?) {
        let total = travel + delta * preferences.sensitivity
        if control == .media && preferences.mediaMode == .tracks { return skipped(total) }

        let isFine = control != .media && preferences.preciseSliding != isFineKeyDown
        let size = isFine ? Self.stepSize / Self.finePerStep : Self.stepSize
        let steps = Self.wholeSteps(in: total, size: size)
        let next = copy(travel: total - Double(steps) * size, hasSkipped: false)
        guard steps != 0 else { return (next, nil) }
        return (next, control == .media ? .seek(steps: steps) : .adjust(control, steps: steps, stepSize: size))
    }

    private func skipped(_ total: Double) -> (SlideSession, SlideCommand?) {
        guard !hasSkipped, abs(total) >= Self.skipDistance else { return (copy(travel: total, hasSkipped: hasSkipped), nil) }
        return (copy(travel: total, hasSkipped: true), .skip(forward: total > 0))
    }

    private func copy(travel: Double, hasSkipped: Bool) -> SlideSession {
        SlideSession(control: control, preferences: preferences, travel: travel, hasSkipped: hasSkipped)
    }

    private static func wholeSteps(in travel: Double, size: Double) -> Int {
        let ratio = travel / size
        return Int((ratio + (ratio < 0 ? -tolerance : tolerance)).rounded(.towardZero))
    }
}

public enum Level {
    /// Moves a level by whole steps, landing on the step grid.
    public static func stepped(_ level: Double, by steps: Int, size: Double) -> Double {
        let current = (level / size).rounded()
        return ((current + Double(steps)) * size).clamped(to: 0...1)
    }
}
