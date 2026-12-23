import CoreGraphics

/// Backlight of the built-in display, or of the main display when the lid is closed.
struct BrightnessControl {
    private static let library = PrivateLibrary(framework: "DisplayServices")
    private static let getter = library.function(
        "DisplayServicesGetBrightness", as: (@convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32).self
    )
    private static let setter = library.function(
        "DisplayServicesSetBrightness", as: (@convention(c) (CGDirectDisplayID, Float) -> Int32).self
    )
    private static let maximumDisplays: UInt32 = 16

    func level() -> Double? {
        var value: Float = 0
        guard let getter = Self.getter, getter(display, &value) == 0 else { return nil }
        return Double(value)
    }

    func setLevel(_ level: Double) -> Bool {
        guard let setter = Self.setter else { return false }
        return setter(display, Float(level)) == 0
    }

    private var display: CGDirectDisplayID {
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(Self.maximumDisplays)), count: UInt32 = 0
        guard CGGetActiveDisplayList(Self.maximumDisplays, &ids, &count) == .success else { return CGMainDisplayID() }
        return ids.prefix(Int(count)).first { CGDisplayIsBuiltin($0) != 0 } ?? CGMainDisplayID()
    }
}
