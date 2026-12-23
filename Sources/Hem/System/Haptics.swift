import AppKit
import HemCore

/// Taps back through the trackpad's own motor.
@MainActor
final class Haptics {
    private var actuators: [UInt64: CFTypeRef] = [:]

    func tick(_ level: HapticLevel, on deviceID: UInt64?) {
        guard let pattern = Self.pattern(for: level) else { return }
        if let deviceID, let actuator = actuator(for: deviceID), let actuate = Multitouch.actuate,
           actuate(actuator, pattern, 0, 0, 0) == 0 { return }
        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
    }

    private static func pattern(for level: HapticLevel) -> Int32? {
        switch level {
        case .off: nil
        case .light: 3
        case .medium: 4
        case .strong: 6
        }
    }

    private func actuator(for deviceID: UInt64) -> CFTypeRef? {
        if let known = actuators[deviceID] { return known }
        guard let actuator = Multitouch.createActuator?(deviceID)?.takeRetainedValue(),
              Multitouch.openActuator?(actuator) == 0
        else { return nil }
        actuators[deviceID] = actuator
        return actuator
    }
}
