import Foundation

/// Keeps preferences as one JSON value, so a save is all or nothing.
public struct PreferencesStore {
    public static let key = "preferences.v1"
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    public func load() -> Preferences {
        guard let data = defaults.data(forKey: Self.key) else { return Preferences() }
        do {
            return try JSONDecoder().decode(Preferences.self, from: data)
        } catch {
            NSLog("TrackEdge: stored preferences were unreadable, using defaults. %@", String(describing: error))
            return Preferences()
        }
    }

    public func save(_ preferences: Preferences) throws {
        defaults.set(try JSONEncoder().encode(preferences), forKey: Self.key)
    }
}
