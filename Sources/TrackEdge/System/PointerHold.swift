import CoreGraphics

/// Keeps the pointer where it was during a slide. Never touches clicks or keys.
@MainActor
final class PointerHold {
    private var anchor: CGPoint?

    static var pointer: CGPoint? { CGEvent(source: nil)?.location }

    func begin(at point: CGPoint) {
        anchor = point
        CGAssociateMouseAndMouseCursorPosition(0)
        CGWarpMouseCursorPosition(point)
    }

    /// Puts the pointer back if anything nudged it.
    func refresh() {
        guard let anchor else { return }
        CGWarpMouseCursorPosition(anchor)
    }

    func end() {
        guard anchor != nil else { return }
        refresh()
        CGAssociateMouseAndMouseCursorPosition(1)
        anchor = nil
    }
}
