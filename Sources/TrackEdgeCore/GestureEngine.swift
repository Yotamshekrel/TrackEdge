public enum TapZone: Equatable, Sendable {
    case corner(Corner)
    case bottomEdge
}

public enum GestureEvent: Equatable, Sendable {
    case slideBegan(Edge)
    /// Travel since the last event, as a share of the edge's length. Up and right are positive.
    case slideMoved(Edge, delta: Double)
    case slideEnded(Edge)
    case doubleTap(TapZone)
}

/// What the engine remembers between frames.
public struct GestureState: Equatable, Sendable {
    enum Phase: Equatable {
        /// No finger down.
        case idle
        /// One finger is down somewhere useful and has not moved far yet.
        case pending(start: Contact, time: Double, edges: Set<Edge>, zone: TapZone?)
        case sliding(Edge, last: Contact)
        /// This touch is ordinary trackpad use. Wait until every finger lifts.
        case ignored
    }

    struct Tap: Equatable {
        let zone: TapZone
        let time: Double
    }

    let phase: Phase
    let lastTap: Tap?

    public init() { self.init(phase: .idle, lastTap: nil) }

    /// Ignores the fingers that are down now and starts fresh once they lift.
    public static let untilLift = GestureState(phase: .ignored, lastTap: nil)

    init(phase: Phase, lastTap: Tap?) {
        self.phase = phase
        self.lastTap = lastTap
    }

    /// The edge being slid right now, if any.
    public var slidingEdge: Edge? {
        if case let .sliding(edge, _) = phase { return edge }
        return nil
    }

    /// No finger is down, though a first tap may be remembered.
    public var isWaiting: Bool { phase == .idle }
}

/// Turns touch frames into gestures. A pure function of state and input.
public enum GestureEngine {
    public typealias Step = (state: GestureState, events: [GestureEvent])

    public static func advance(_ state: GestureState, with frame: TouchFrame, config: GestureConfig) -> Step {
        guard config.isEnabled else {
            return (GestureState(), state.slidingEdge.map { [.slideEnded($0)] } ?? [])
        }
        switch state.phase {
        case .idle:
            return touchDown(state, frame, config)
        case .ignored:
            return frame.contacts.isEmpty ? (GestureState(), []) : (state, [])
        case let .pending(start, time, edges, zone):
            if frame.contacts.isEmpty { return lifted(state, frame, startedAt: time, zone: zone) }
            return pending(state, frame, start: start, edges: edges)
        case let .sliding(edge, last):
            return sliding(state, frame, edge: edge, last: last)
        }
    }

    private static func touchDown(_ state: GestureState, _ frame: TouchFrame, _ config: GestureConfig) -> Step {
        guard let contact = frame.contacts.first else { return (state, []) }
        guard frame.contacts.count == 1, !frame.isMouseDown, frame.isHoldKeyDown else { return ignore() }

        let edges = config.edges(at: contact, aspect: frame.aspect)
        let zone = config.tapZone(at: contact, aspect: frame.aspect)
        guard !edges.isEmpty || zone != nil else { return ignore() }
        return (GestureState(phase: .pending(start: contact, time: frame.time, edges: edges, zone: zone), lastTap: state.lastTap), [])
    }

    private static func pending(_ state: GestureState, _ frame: TouchFrame, start: Contact, edges: Set<Edge>) -> Step {
        guard frame.contacts.count == 1, let contact = frame.contacts.first, contact.id == start.id,
              !frame.isMouseDown, frame.isHoldKeyDown
        else { return ignore() }

        let across = abs(contact.x - start.x)
        let along = abs(contact.y - start.y) * frame.aspect
        guard max(across, along) >= GestureConfig.activationDistance else { return (state, []) }

        // The direction picks the edge, which also settles touches that start in a corner.
        guard let edge = edges.first(where: { $0.isVertical == (along > across) }) else { return ignore() }
        // Travel used to recognise the slide is not applied, so levels never jump at the start.
        return (GestureState(phase: .sliding(edge, last: contact), lastTap: nil), [.slideBegan(edge)])
    }

    private static func sliding(_ state: GestureState, _ frame: TouchFrame, edge: Edge, last: Contact) -> Step {
        guard let contact = frame.contacts.first(where: { $0.id == last.id }), frame.isHoldKeyDown, !frame.isMouseDown else {
            let phase: GestureState.Phase = frame.contacts.isEmpty ? .idle : .ignored
            return (GestureState(phase: phase, lastTap: nil), [.slideEnded(edge)])
        }
        let delta = edge.isVertical ? contact.y - last.y : contact.x - last.x
        guard delta != 0 else { return (state, []) }
        return (GestureState(phase: .sliding(edge, last: contact), lastTap: nil), [.slideMoved(edge, delta: delta)])
    }

    private static func lifted(_ state: GestureState, _ frame: TouchFrame, startedAt start: Double, zone: TapZone?) -> Step {
        guard let zone, frame.time - start <= GestureConfig.maximumTapDuration else { return (GestureState(), []) }
        if let previous = state.lastTap, previous.zone == zone, start - previous.time <= GestureConfig.maximumTapGap {
            return (GestureState(), [.doubleTap(zone)])
        }
        return (GestureState(phase: .idle, lastTap: .init(zone: zone, time: frame.time)), [])
    }

    private static func ignore() -> Step { (GestureState(phase: .ignored, lastTap: nil), []) }
}
