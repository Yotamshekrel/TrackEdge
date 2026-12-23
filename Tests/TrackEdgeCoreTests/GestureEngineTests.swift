import XCTest
@testable import TrackEdgeCore

final class GestureEngineTests: XCTestCase {
    private let config = GestureConfig(preferences: Preferences())

    /// Feeds frames through the engine and collects every event.
    private func run(_ frames: [TouchFrame], config: GestureConfig? = nil) -> [GestureEvent] {
        frames.reduce((GestureState(), [GestureEvent]())) { result, frame in
            let (state, events) = GestureEngine.advance(result.0, with: frame, config: config ?? self.config)
            return (state, result.1 + events)
        }.1
    }

    private func frame(_ time: Double, _ points: [(Double, Double)], mouse: Bool = false, held: Bool = true) -> TouchFrame {
        TouchFrame(
            time: time,
            contacts: points.enumerated().map { Contact(id: $0.offset, x: $0.element.0, y: $0.element.1) },
            aspect: 0.6, isMouseDown: mouse, isHoldKeyDown: held
        )
    }

    private func tap(at point: (Double, Double), from time: Double) -> [TouchFrame] {
        [frame(time, [point]), frame(time + 0.08, [])]
    }

    func testSlidingUpTheRightEdgeReportsUpwardTravel() {
        let events = run([frame(0, [(0.98, 0.3)]), frame(0.1, [(0.98, 0.4)]), frame(0.2, [(0.98, 0.6)]), frame(0.3, [])])

        XCTAssertEqual(events.first, .slideBegan(.right))
        XCTAssertEqual(events.last, .slideEnded(.right))
        let travel = events.reduce(0.0) { sum, event in
            if case let .slideMoved(.right, delta) = event { return sum + delta }
            return sum
        }
        XCTAssertEqual(travel, 0.2, accuracy: 0.0001)
    }

    func testSlidingAlongTheTopEdgeUsesHorizontalTravel() {
        let events = run([frame(0, [(0.4, 0.98)]), frame(0.1, [(0.5, 0.98)]), frame(0.2, [(0.45, 0.98)])])

        XCTAssertEqual(events.first, .slideBegan(.top))
        guard case let .slideMoved(.top, delta) = events.last else { return XCTFail("expected movement") }
        XCTAssertEqual(delta, -0.05, accuracy: 0.0001)
    }

    func testTouchStartingInTheMiddleNeverSlides() {
        XCTAssertEqual(run([frame(0, [(0.5, 0.5)]), frame(0.1, [(0.98, 0.5)]), frame(0.2, [(0.98, 0.9)])]), [])
    }

    func testMovingInwardFromAnEdgeIsNotASlide() {
        XCTAssertEqual(run([frame(0, [(0.98, 0.5)]), frame(0.1, [(0.7, 0.52)]), frame(0.2, [(0.7, 0.9)])]), [])
    }

    func testTwoFingerScrollAtTheEdgeIsIgnored() {
        let frames = [frame(0, [(0.98, 0.5), (0.8, 0.5)]), frame(0.1, [(0.98, 0.8), (0.8, 0.8)])]
        XCTAssertEqual(run(frames), [])
    }

    func testSecondFingerBeforeTheSlideStartsCancelsIt() {
        let frames = [frame(0, [(0.98, 0.5)]), frame(0.05, [(0.98, 0.5), (0.8, 0.5)]), frame(0.1, [(0.98, 0.8), (0.8, 0.8)])]
        XCTAssertEqual(run(frames), [])
    }

    func testDraggingWithTheButtonDownIsIgnored() {
        XCTAssertEqual(run([frame(0, [(0.98, 0.5)], mouse: true), frame(0.1, [(0.98, 0.8)], mouse: true)]), [])
    }

    func testSlideWaitsForTheHoldKey() {
        XCTAssertEqual(run([frame(0, [(0.98, 0.5)], held: false), frame(0.1, [(0.98, 0.8)], held: false)]), [])
    }

    func testActiveAreaRejectsSlidesThatStartTooHigh() {
        let half = GestureConfig(preferences: Preferences().with(\.activeArea, .half))

        XCTAssertEqual(run([frame(0, [(0.98, 0.7)]), frame(0.1, [(0.98, 0.9)])], config: half), [])
        XCTAssertEqual(run([frame(0, [(0.98, 0.3)]), frame(0.1, [(0.98, 0.5)])], config: half).first, .slideBegan(.right))
    }

    func testDisabledEdgeIsIgnored() {
        let noKeyLight = GestureConfig(preferences: Preferences().with(\.keyLightStrip, false))
        XCTAssertEqual(run([frame(0, [(0.4, 0.98)]), frame(0.1, [(0.6, 0.98)])], config: noKeyLight), [])
    }

    func testEdgeStripIsTheSamePhysicalWidthOnEverySide() {
        // 0.08 of the width is 0.133 of the height at this aspect.
        XCTAssertEqual(run([frame(0, [(0.4, 0.88)]), frame(0.1, [(0.6, 0.88)])]).first, .slideBegan(.top))
        XCTAssertEqual(run([frame(0, [(0.88, 0.4)]), frame(0.1, [(0.88, 0.6)])]), [])
    }

    func testDoubleTapInACornerFiresOnce() {
        let point = (0.97, 0.96)
        XCTAssertEqual(run(tap(at: point, from: 0) + tap(at: point, from: 0.2)), [.doubleTap(.corner(.topRight))])
    }

    func testTripleTapFiresOnlyOnce() {
        let point = (0.97, 0.96)
        let frames = tap(at: point, from: 0) + tap(at: point, from: 0.2) + tap(at: point, from: 0.4)
        XCTAssertEqual(run(frames), [.doubleTap(.corner(.topRight))])
    }

    func testSlowTapsDoNotCountAsADoubleTap() {
        let point = (0.97, 0.96)
        XCTAssertEqual(run(tap(at: point, from: 0) + tap(at: point, from: 1)), [])
    }

    func testTapsInDifferentCornersDoNotPair() {
        let on = Preferences().with(\.corners, [.topRight: .mute, .topLeft: .missionControl])
        let frames = tap(at: (0.97, 0.96), from: 0) + tap(at: (0.03, 0.96), from: 0.2)
        XCTAssertEqual(run(frames, config: GestureConfig(preferences: on)), [])
    }

    func testCornerWithNoActionIsIgnored() {
        let point = (0.03, 0.03)
        XCTAssertEqual(run(tap(at: point, from: 0) + tap(at: point, from: 0.2)), [])
    }

    func testBottomEdgeDoubleTapIsOptIn() {
        let frames = tap(at: (0.5, 0.02), from: 0) + tap(at: (0.5, 0.02), from: 0.2)
        let on = GestureConfig(preferences: Preferences().with(\.bottomDoubleTap, true))

        XCTAssertEqual(run(frames), [])
        XCTAssertEqual(run(frames, config: on), [.doubleTap(.bottomEdge)])
    }

    func testSlideStartingInACornerFollowsItsDirection() {
        let start = (0.97, 0.97)
        XCTAssertEqual(run([frame(0, [start]), frame(0.1, [(0.97, 0.7)])]).first, .slideBegan(.right))
        XCTAssertEqual(run([frame(0, [start]), frame(0.1, [(0.7, 0.97)])]).first, .slideBegan(.top))
    }

    func testPausedConfigProducesNothing() {
        let paused = GestureConfig(preferences: Preferences().with(\.isEnabled, false))
        XCTAssertEqual(run([frame(0, [(0.98, 0.3)]), frame(0.1, [(0.98, 0.8)])], config: paused), [])
    }
}
