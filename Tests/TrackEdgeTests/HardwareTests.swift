import TrackEdgeCore
import XCTest
@testable import TrackEdge

/// Nudges this Mac's real controls and puts them back. Run with TRACKEDGE_HARDWARE=1.
@MainActor
final class HardwareTests: XCTestCase {
    private static let nudge = 1.0 / 16
    private static let tolerance = 0.03
    private static let settleTime: UInt64 = 700_000_000

    override func setUp() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["TRACKEDGE_HARDWARE"] == "1", "set TRACKEDGE_HARDWARE=1 to run")
    }

    private func check(_ control: Control) async throws {
        let system = SystemControls()
        let before = try XCTUnwrap(system.level(of: control), "\(control) cannot be read")
        let target = before > 0.5 ? before - Self.nudge : before + Self.nudge
        XCTAssertTrue(system.setLevel(target, of: control))
        try await Task.sleep(nanoseconds: Self.settleTime)
        let after = try XCTUnwrap(system.level(of: control))
        XCTAssertTrue(system.setLevel(before, of: control))
        XCTAssertEqual(after, target, accuracy: Self.tolerance)
    }

    func testVolume() async throws { try await check(.volume) }
    func testBrightness() async throws { try await check(.brightness) }
    func testKeyLight() async throws {
        try XCTSkipIf(SystemControls().isKeyLightLocked, "the room is too bright for macOS to light the keyboard")
        try await check(.keyLight)
    }
}
