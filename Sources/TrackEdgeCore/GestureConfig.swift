/// Where gestures can start, worked out once per preference change.
public struct GestureConfig: Equatable, Sendable {
    /// Distances are shares of the trackpad's width, so they mean the same on both axes.
    static let activationDistance = 0.02
    static let cornerSize = 0.12
    static let maximumTapDuration = 0.25
    static let maximumTapGap = 0.35

    let isEnabled: Bool
    let edges: Set<Edge>
    let corners: Set<Corner>
    let bottomDoubleTap: Bool
    let edgeWidth: Double
    let activeFraction: Double

    public init(preferences: Preferences) {
        isEnabled = preferences.isEnabled
        edges = Set(Edge.allCases.filter { preferences.control(for: $0) != nil })
        corners = Set(Corner.allCases.filter { preferences.action(for: $0) != .none })
        bottomDoubleTap = preferences.bottomDoubleTap
        edgeWidth = preferences.edgeWidth
        activeFraction = preferences.activeArea.fraction
    }

    /// The live edges under a point. A corner can belong to two.
    func edges(at contact: Contact, aspect: Double) -> Set<Edge> {
        let height = edgeWidth / aspect
        let candidates: [(Edge, Bool)] = [
            (.left, contact.x <= edgeWidth && contact.y <= activeFraction),
            (.right, contact.x >= 1 - edgeWidth && contact.y <= activeFraction),
            (.bottom, contact.y <= height),
            (.top, contact.y >= 1 - height),
        ]
        return Set(candidates.filter { $0.1 && edges.contains($0.0) }.map(\.0))
    }

    func tapZone(at contact: Contact, aspect: Double) -> TapZone? {
        if let corner = Self.corner(at: contact, aspect: aspect) {
            return corners.contains(corner) ? .corner(corner) : nil
        }
        return bottomDoubleTap && contact.y <= edgeWidth / aspect ? .bottomEdge : nil
    }

    private static func corner(at contact: Contact, aspect: Double) -> Corner? {
        let height = cornerSize / aspect
        let isLeft = contact.x <= cornerSize, isRight = contact.x >= 1 - cornerSize
        let isBottom = contact.y <= height, isTop = contact.y >= 1 - height
        switch (isLeft, isRight, isBottom, isTop) {
        case (true, _, _, true): return .topLeft
        case (_, true, _, true): return .topRight
        case (true, _, true, _): return .bottomLeft
        case (_, true, true, _): return .bottomRight
        default: return nil
        }
    }
}
