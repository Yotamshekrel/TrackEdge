import Foundation

/// The slice of MultitouchSupport this app uses.
enum Multitouch {
    typealias Device = UnsafeMutableRawPointer
    typealias FrameCallback = @convention(c) (Device?, UnsafeRawPointer?, Int32, Double, Int32) -> Void

    private static let library = PrivateLibrary(framework: "MultitouchSupport")

    static let createList = library.function("MTDeviceCreateList", as: (@convention(c) () -> Unmanaged<CFArray>?).self)
    static let register = library.function("MTRegisterContactFrameCallback", as: (@convention(c) (Device, FrameCallback) -> Void).self)
    static let unregister = library.function("MTUnregisterContactFrameCallback", as: (@convention(c) (Device, FrameCallback) -> Void).self)
    static let start = library.function("MTDeviceStart", as: (@convention(c) (Device, Int32) -> Int32).self)
    static let stop = library.function("MTDeviceStop", as: (@convention(c) (Device) -> Int32).self)
    static let familyID = library.function("MTDeviceGetFamilyID", as: (@convention(c) (Device, UnsafeMutablePointer<Int32>) -> Int32).self)
    static let deviceID = library.function("MTDeviceGetDeviceID", as: (@convention(c) (Device, UnsafeMutablePointer<UInt64>) -> Int32).self)
    static let surface = library.function(
        "MTDeviceGetSensorSurfaceDimensions",
        as: (@convention(c) (Device, UnsafeMutablePointer<Int32>, UnsafeMutablePointer<Int32>) -> Int32).self
    )
    static let createActuator = library.function("MTActuatorCreateFromDeviceID", as: (@convention(c) (UInt64) -> Unmanaged<CFTypeRef>?).self)
    static let openActuator = library.function("MTActuatorOpen", as: (@convention(c) (CFTypeRef) -> Int32).self)
    static let actuate = library.function("MTActuatorActuate", as: (@convention(c) (CFTypeRef, Int32, UInt32, Float, Float) -> Int32).self)

    /// Where the fields we read sit inside one touch record.
    enum TouchLayout {
        static let stride = 96
        static let identifier = 16
        static let state = 20
        static let x = 32
        static let y = 36
        /// Finger landing, and finger resting. Hovering and lifting states are left out.
        static let touchingStates: ClosedRange<Int32> = 3...4
    }
}
