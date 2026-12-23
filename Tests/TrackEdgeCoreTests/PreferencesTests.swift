import XCTest
@testable import TrackEdgeCore

final class PreferencesTests: XCTestCase {
    private func decode(_ json: String) throws -> Preferences {
        try JSONDecoder().decode(Preferences.self, from: Data(json.utf8))
    }

    func testRoundTrip() throws {
        let original = Preferences().with(\.swapSides, true).with(\.corners, [.bottomLeft: .lockScreen]).with(\.sensitivity, 1.5)
        XCTAssertEqual(try JSONDecoder().decode(Preferences.self, from: JSONEncoder().encode(original)), original)
    }

    func testMissingKeysFallBackToDefaults() throws {
        XCTAssertEqual(try decode("{}"), Preferences())
    }

    func testUnknownValuesFallBackToDefaults() throws {
        XCTAssertEqual(try decode(#"{"haptics":"earthquake","swapSides":true}"#), Preferences().with(\.swapSides, true))
    }

    func testOutOfRangeNumbersAreClamped() throws {
        let preferences = try decode(#"{"sensitivity":900,"edgeWidth":-1}"#)
        XCTAssertEqual(preferences.sensitivity, Preferences.sensitivityRange.upperBound)
        XCTAssertEqual(preferences.edgeWidth, Preferences.edgeWidthRange.lowerBound)
    }

    func testSwapSidesMovesVolumeToTheLeft() {
        XCTAssertEqual(Preferences().control(for: .right), .volume)
        XCTAssertEqual(Preferences().with(\.swapSides, true).control(for: .left), .volume)
        XCTAssertEqual(Preferences().with(\.swapSides, true).control(for: .right), .brightness)
    }

    func testWithLeavesTheOriginalUntouched() {
        let original = Preferences()
        _ = original.with(\.isEnabled, false)
        XCTAssertTrue(original.isEnabled)
    }

    func testStoreSavesAndLoads() throws {
        let name = "TrackEdgeCoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = PreferencesStore(defaults: defaults)

        XCTAssertEqual(store.load(), Preferences())
        try store.save(Preferences().with(\.haptics, .strong))
        XCTAssertEqual(store.load().haptics, .strong)
    }

    func testStoreSurvivesCorruptData() throws {
        let name = "TrackEdgeCoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(Data("not json".utf8), forKey: PreferencesStore.key)

        XCTAssertEqual(PreferencesStore(defaults: defaults).load(), Preferences())
    }
}
