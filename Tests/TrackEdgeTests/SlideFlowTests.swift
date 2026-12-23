import TrackEdgeCore
import XCTest
@testable import TrackEdge

/// From fingers on glass to the Mac changing, with only the hardware faked.
@MainActor
final class SlideFlowTests: XCTestCase {
    private let suite = "TrackEdgeTests.\(UUID().uuidString)"
    private var system = FakeSystem()
    private var messages: [HUDMessage] = []

    override func tearDown() async throws { UserDefaults().removePersistentDomain(forName: suite) }

    private func make(_ preferences: Preferences = Preferences()) throws -> (AppModel, SlideCoordinator) {
        let store = PreferencesStore(defaults: try XCTUnwrap(UserDefaults(suiteName: suite)))
        // The tests must not freeze the real pointer.
        try store.save(preferences.with(\.holdPointer, false))
        let model = AppModel(system: system, store: store)
        model.announce = { [weak self] in self?.messages.append($0) }
        return (model, SlideCoordinator(model: model))
    }

    private func drag(_ coordinator: SlideCoordinator, through points: [(Double, Double)], device: UInt64 = 1, lift: Bool = true) {
        for (index, point) in points.enumerated() {
            coordinator.receive(DeviceFrame(deviceID: device, time: Double(index) / 100, contacts: [Contact(id: 1, x: point.0, y: point.1)], aspect: 0.6))
        }
        if lift { coordinator.receive(DeviceFrame(deviceID: device, time: 1, contacts: [], aspect: 0.6)) }
    }

    func testRightEdgeUpRaisesVolumeWithTicksAndHUD() throws {
        let (model, coordinator) = try make()
        drag(coordinator, through: [(0.98, 0.2), (0.98, 0.3), (0.98, 0.43)])

        XCTAssertEqual(system.levels[.volume], 0.625)
        XCTAssertEqual(messages.last, .level(.volume, 0.625))
        XCTAssertGreaterThan(system.ticks, 0)
        XCTAssertNil(model.activeControl)
    }

    func testLeftEdgeDownLowersBrightness() throws {
        let (_, coordinator) = try make()
        drag(coordinator, through: [(0.02, 0.8), (0.02, 0.7), (0.02, 0.57)])
        XCTAssertEqual(system.levels[.brightness], 0.375)
    }

    func testTopEdgeRightRaisesKeyLight() throws {
        let (_, coordinator) = try make()
        drag(coordinator, through: [(0.3, 0.98), (0.4, 0.98), (0.53, 0.98)])
        XCTAssertEqual(system.levels[.keyLight], 0.625)
    }

    func testBrightRoomIsExplainedWhenKeyLightCannotMove() throws {
        system.isKeyLightLocked = true
        let (_, coordinator) = try make()
        drag(coordinator, through: [(0.3, 0.98), (0.4, 0.98), (0.53, 0.98)])
        XCTAssertEqual(system.levels[.keyLight], 0.5)
        XCTAssertEqual(system.ticks, 0)
        XCTAssertEqual(messages.last, .roomTooBright)
    }

    func testNoTicksOnceTheLevelIsAtItsLimit() throws {
        system.levels[.volume] = 1
        let (_, coordinator) = try make()
        drag(coordinator, through: [(0.98, 0.2), (0.98, 0.3), (0.98, 0.9)])
        XCTAssertEqual(system.ticks, 0)
        XCTAssertEqual(messages.last, .level(.volume, 1))
    }

    func testRaisingVolumeUnmutes() throws {
        system.muted = true
        let (model, coordinator) = try make()
        drag(coordinator, through: [(0.98, 0.2), (0.98, 0.3), (0.98, 0.4)])
        XCTAssertEqual(system.muted, false)
        XCTAssertFalse(model.isMuted)
    }

    func testRaisingVolumeUnmutesWhenMutedOutsideTheApp() throws {
        system.levels[.volume] = 1
        let (model, coordinator) = try make()
        system.muted = true
        drag(coordinator, through: [(0.98, 0.2), (0.98, 0.3), (0.98, 0.4)])
        XCTAssertEqual(system.muted, false)
        XCTAssertFalse(model.isMuted)
    }

    func testMissingControlSaysSoInsteadOfFailingSilently() throws {
        system.levels = [:]
        let (_, coordinator) = try make()
        drag(coordinator, through: [(0.98, 0.2), (0.98, 0.3), (0.98, 0.4)])
        XCTAssertEqual(messages.last, .unavailable(.volume))
    }

    func testBottomSwipeSkipsOneTrack() throws {
        let (_, coordinator) = try make()
        drag(coordinator, through: [(0.3, 0.02), (0.4, 0.02), (0.6, 0.02), (0.9, 0.02)])
        XCTAssertEqual(system.pressed, [.next])
    }

    func testScrubModeSendsStepsBothWays() throws {
        let (_, coordinator) = try make(Preferences().with(\.mediaMode, .seek))
        drag(coordinator, through: [(0.3, 0.02), (0.4, 0.02), (0.53, 0.02), (0.4, 0.02)])
        XCTAssertEqual(system.seeks, [2, -2])
        XCTAssertEqual(messages.last, .seeking(steps: 0))
    }

    func testMediaWithoutAccessPressesNothing() throws {
        system.isAccessAllowed = false
        let (model, coordinator) = try make()
        drag(coordinator, through: [(0.3, 0.02), (0.4, 0.02), (0.6, 0.02)])
        XCTAssertEqual(system.pressed, [])
        XCTAssertEqual(messages, [.needsAccess])
        XCTAssertTrue(model.needsAccess)
    }

    func testDoubleTapTopRightMutes() throws {
        let (_, coordinator) = try make()
        for start in [0.0, 0.2] {
            coordinator.receive(DeviceFrame(deviceID: 1, time: start, contacts: [Contact(id: 1, x: 0.97, y: 0.96)], aspect: 0.6))
            coordinator.receive(DeviceFrame(deviceID: 1, time: start + 0.08, contacts: [], aspect: 0.6))
        }
        XCTAssertEqual(system.muted, true)
        XCTAssertEqual(messages, [.muted])
    }

    func testSecondTrackpadCannotDisturbASlide() throws {
        let (model, coordinator) = try make()
        drag(coordinator, through: [(0.98, 0.2), (0.98, 0.3)], lift: false)
        drag(coordinator, through: [(0.02, 0.2), (0.02, 0.6)], device: 2)
        XCTAssertEqual(model.activeControl, .volume)
        XCTAssertEqual(system.levels[.brightness], 0.5)
    }

    func testLiftOnAnotherTrackpadDuringASlideIsNotForgotten() throws {
        let (_, coordinator) = try make()
        coordinator.receive(DeviceFrame(deviceID: 2, time: 0, contacts: [Contact(id: 1, x: 0.5, y: 0.5)], aspect: 0.6))
        drag(coordinator, through: [(0.98, 0.2), (0.98, 0.3)], lift: false)
        coordinator.receive(DeviceFrame(deviceID: 2, time: 1, contacts: [], aspect: 0.6))
        coordinator.receive(DeviceFrame(deviceID: 1, time: 1, contacts: [], aspect: 0.6))
        drag(coordinator, through: [(0.02, 0.2), (0.02, 0.3), (0.02, 0.43)], device: 2)
        XCTAssertEqual(system.levels[.brightness], 0.625)
    }

    func testCancelEndsTheSlide() throws {
        let (model, coordinator) = try make()
        drag(coordinator, through: [(0.98, 0.2), (0.98, 0.3)], lift: false)
        coordinator.cancel()
        XCTAssertNil(model.activeControl)
    }

    func testFailedCornerActionIsReported() throws {
        system.actionsSucceed = false
        let (model, _) = try make()
        model.perform(.lockScreen)
        XCTAssertEqual(system.performed, [.lockScreen])
        XCTAssertEqual(messages, [.failed])
    }

    func testMicrophoneToggle() throws {
        let (model, _) = try make()
        model.perform(.muteMicrophone)
        XCTAssertEqual(system.microphoneMuted, true)
        XCTAssertEqual(messages, [.microphone(isMuted: true)])
    }
}
