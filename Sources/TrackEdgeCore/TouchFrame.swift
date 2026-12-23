/// One finger on the trackpad. Both axes run 0...1 with the origin at the bottom left.
public struct Contact: Equatable, Sendable {
    public let id: Int
    public let x: Double
    public let y: Double

    public init(id: Int, x: Double, y: Double) {
        self.id = id
        self.x = x
        self.y = y
    }
}

/// Everything known about the trackpad at one instant.
public struct TouchFrame: Equatable, Sendable {
    public let time: Double
    public let contacts: [Contact]
    /// Trackpad height divided by its width.
    public let aspect: Double
    public let isMouseDown: Bool
    /// True when no hold key is required, or when the required one is down.
    public let isHoldKeyDown: Bool

    public init(time: Double, contacts: [Contact], aspect: Double, isMouseDown: Bool, isHoldKeyDown: Bool) {
        self.time = time
        self.contacts = contacts
        self.aspect = aspect
        self.isMouseDown = isMouseDown
        self.isHoldKeyDown = isHoldKeyDown
    }
}
