import Foundation

/// Keyboard backlight, through the system's own brightness client.
struct KeyLightControl {
    private typealias Getter = @convention(c) (NSObject, Selector, UInt64) -> Float
    private typealias Check = @convention(c) (NSObject, Selector, UInt64) -> Bool
    private typealias Setter = @convention(c) (NSObject, Selector, Float, UInt64) -> Bool

    private static let library = PrivateLibrary(framework: "CoreBrightness")
    private static let listKeyboards = NSSelectorFromString("copyKeyboardBacklightIDs")
    private static let get = NSSelectorFromString("brightnessForKeyboard:")
    private static let set = NSSelectorFromString("setBrightness:forKeyboard:")

    private static let isSaturated = NSSelectorFromString("isBacklightSaturatedOnKeyboard:")

    private let client: NSObject?

    init() {
        _ = Self.library
        let created = (NSClassFromString("KeyboardBrightnessClient") as? NSObject.Type)?.init()
        let isUsable = [Self.listKeyboards, Self.get, Self.set].allSatisfy { created?.responds(to: $0) == true }
        client = isUsable ? created : nil
    }

    /// In bright light macOS keeps the backlight off. It still accepts new
    /// levels and reports success, so this has to be asked separately.
    var isLockedByBrightRoom: Bool {
        guard let client, let keyboard, client.responds(to: Self.isSaturated) else { return false }
        return unsafeBitCast(client.method(for: Self.isSaturated), to: Check.self)(client, Self.isSaturated, keyboard)
    }

    func level() -> Double? {
        guard let client, let keyboard else { return nil }
        return Double(unsafeBitCast(client.method(for: Self.get), to: Getter.self)(client, Self.get, keyboard))
    }

    func setLevel(_ level: Double) -> Bool {
        guard let client, let keyboard, !isLockedByBrightRoom else { return false }
        return unsafeBitCast(client.method(for: Self.set), to: Setter.self)(client, Self.set, Float(level), keyboard)
    }

    private var keyboard: UInt64? {
        let ids = client?.perform(Self.listKeyboards)?.takeRetainedValue() as? [NSNumber]
        return ids?.first?.uint64Value
    }
}
