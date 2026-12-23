import XCTest
@testable import TrackEdgeCore

final class SlideSessionTests: XCTestCase {
    private func session(_ control: Control, _ preferences: Preferences = Preferences()) -> SlideSession {
        SlideSession(control: control, preferences: preferences)
    }

    func testFullTravelAtNormalSensitivityIsSixteenSteps() {
        let (_, command) = session(.volume).moved(by: 1, isFineKeyDown: false)
        XCTAssertEqual(command, .adjust(.volume, steps: 16, stepSize: 1.0 / 16))
    }

    func testSmallMovesAddUpToAStep() {
        let (first, none) = session(.volume).moved(by: 0.04, isFineKeyDown: false)
        let (_, step) = first.moved(by: 0.04, isFineKeyDown: false)

        XCTAssertNil(none)
        XCTAssertEqual(step, .adjust(.volume, steps: 1, stepSize: 1.0 / 16))
    }

    func testFineKeySplitsAStepIntoFour() {
        let (_, command) = session(.volume).moved(by: 1.0 / 16, isFineKeyDown: true)
        XCTAssertEqual(command, .adjust(.volume, steps: 4, stepSize: 1.0 / 64))
    }

    func testPreciseSlidingMakesFineTheDefaultAndTheKeyUndoesIt() {
        let precise = Preferences().with(\.preciseSliding, true)
        XCTAssertEqual(session(.volume, precise).moved(by: 1.0 / 16, isFineKeyDown: false).1, .adjust(.volume, steps: 4, stepSize: 1.0 / 64))
        XCTAssertEqual(session(.volume, precise).moved(by: 1.0 / 16, isFineKeyDown: true).1, .adjust(.volume, steps: 1, stepSize: 1.0 / 16))
    }

    func testSensitivityScalesTravel() {
        let fast = Preferences().with(\.sensitivity, 2)
        XCTAssertEqual(session(.volume, fast).moved(by: 0.5, isFineKeyDown: false).1, .adjust(.volume, steps: 16, stepSize: 1.0 / 16))
    }

    func testTrackSwipeSkipsOncePerSlide() {
        let (after, first) = session(.media).moved(by: 0.3, isFineKeyDown: false)
        XCTAssertEqual(first, .skip(forward: true))
        XCTAssertNil(after.moved(by: 0.5, isFineKeyDown: false).1)
    }

    func testTrackSwipeLeftGoesBack() {
        XCTAssertEqual(session(.media).moved(by: -0.3, isFineKeyDown: false).1, .skip(forward: false))
    }

    func testSeekModeStepsRepeatedly() {
        let seek = Preferences().with(\.mediaMode, .seek)
        let (after, first) = session(.media, seek).moved(by: 0.13, isFineKeyDown: false)
        XCTAssertEqual(first, .seek(steps: 2))
        XCTAssertEqual(after.moved(by: -0.13, isFineKeyDown: false).1, .seek(steps: -2))
    }

    func testLevelsSnapToTheGridAndClamp() {
        XCTAssertEqual(Level.stepped(0.5, by: 1, size: 1.0 / 16), 0.5625, accuracy: 0.0001)
        XCTAssertEqual(Level.stepped(0.51, by: 1, size: 1.0 / 16), 0.5625, accuracy: 0.0001)
        XCTAssertEqual(Level.stepped(0.98, by: 3, size: 1.0 / 16), 1)
        XCTAssertEqual(Level.stepped(0.02, by: -3, size: 1.0 / 16), 0)
    }
}
