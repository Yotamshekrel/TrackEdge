import Foundation

/// Keyboard backlight, through the system's own brightness client.
struct KeyLightControl {
    private typealias Getter = @convention(c) (NSObject, Selector, UInt64) -> Float
    private typealias Setter = @convention(c) (NSObject, Selector, Float, UInt64) -> Bool

    private static let library = PrivateLibrary(framework: "CoreBrightness")
    private static let listKeyboards = NSSelectorFromString("copyKeyboardBacklightIDs")
    private static let get = NSSelectorFromString("brightnessForKeyboard:")
    private static let set = NSSelectorFromString("setBrightness:forKeyboard:")

    private let client: NSObject?

    init() {
        _ = Self.library
        let created = (NSClassFromString("KeyboardBrightnessClient") as? NSObject.Type)?.init()
        let isUsable = [Self.listKeyboards, Self.get, Self.set].allSatisfy { created?.responds(to: $0) == true }
        client = isUsable ? created : nil
    }

    func level() -> Double? {
        guard let client, let keyboard else { return nil }
        return Double(unsafeBitCast(client.method(for: Self.get), to: Getter.self)(client, Self.get, keyboard))
    }

    func setLevel(_ level: Double) -> Bool {
        guard let client, let keyboard else { return false }
        return unsafeBitCast(client.method(for: Self.set), to: Setter.self)(client, Self.set, Float(level), keyboard)
    }

    private var keyboard: UInt64? {
        let ids = client?.perform(Self.listKeyboards)?.takeRetainedValue() as? [NSNumber]
        return ids?.first?.uint64Value
    }
}
