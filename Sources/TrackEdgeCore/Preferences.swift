/// Everything the user can change. Immutable in use: `with` returns a changed copy.
public struct Preferences: Codable, Equatable, Sendable {
    public static let sensitivityRange = 0.5...3.0
    public static let edgeWidthRange = 0.03...0.2

    public var isEnabled = true
    public var haptics = HapticLevel.medium
    public var corners: [Corner: CornerAction] = [.topRight: .mute]
    public var keyLightStrip = true
    public var mediaStrip = true
    public var mediaMode = MediaMode.tracks
    public var bottomDoubleTap = false
    public var sensitivity = 1.0
    /// Strip width as a share of the trackpad's width.
    public var edgeWidth = 0.08
    public var swapSides = false
    public var activeArea = ActiveArea.full
    public var holdKey = HoldKey.none
    public var holdPointer = true
    public var preciseSliding = false
    public var appearance = PanelAppearance.system

    public init() {}

    /// Tolerant on purpose: a missing or unknown value costs that one setting, not all of them.
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = Preferences()
        func read<T: Decodable>(_ key: CodingKeys, _ standard: T) -> T {
            (try? values.decodeIfPresent(T.self, forKey: key)) ?? standard
        }
        isEnabled = read(.isEnabled, fallback.isEnabled)
        haptics = read(.haptics, fallback.haptics)
        corners = read(.corners, fallback.corners)
        keyLightStrip = read(.keyLightStrip, fallback.keyLightStrip)
        mediaStrip = read(.mediaStrip, fallback.mediaStrip)
        mediaMode = read(.mediaMode, fallback.mediaMode)
        bottomDoubleTap = read(.bottomDoubleTap, fallback.bottomDoubleTap)
        sensitivity = read(.sensitivity, fallback.sensitivity).clamped(to: Self.sensitivityRange)
        edgeWidth = read(.edgeWidth, fallback.edgeWidth).clamped(to: Self.edgeWidthRange)
        swapSides = read(.swapSides, fallback.swapSides)
        activeArea = read(.activeArea, fallback.activeArea)
        holdKey = read(.holdKey, fallback.holdKey)
        holdPointer = read(.holdPointer, fallback.holdPointer)
        preciseSliding = read(.preciseSliding, fallback.preciseSliding)
        appearance = read(.appearance, fallback.appearance)
    }

    public func with<Value>(_ keyPath: WritableKeyPath<Preferences, Value>, _ value: Value) -> Preferences {
        var copy = self
        copy[keyPath: keyPath] = value
        return copy
    }

    /// The control on an edge, or nil when that edge is switched off.
    public func control(for edge: Edge) -> Control? {
        switch edge {
        case .left: swapSides ? .volume : .brightness
        case .right: swapSides ? .brightness : .volume
        case .top: keyLightStrip ? .keyLight : nil
        case .bottom: mediaStrip ? .media : nil
        }
    }

    public func action(for corner: Corner) -> CornerAction { corners[corner] ?? .none }
}

extension Comparable {
    public func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
