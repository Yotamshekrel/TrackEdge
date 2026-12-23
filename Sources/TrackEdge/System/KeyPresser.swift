import AppKit
import ApplicationServices

/// Presses media and arrow keys. macOS allows this only with Accessibility access.
struct KeyPresser {
    enum MediaKey: Int {
        case playPause = 16
        case next = 17
        case previous = 18
    }

    private enum Arrow: CGKeyCode {
        case left = 123
        case right = 124
    }

    private static let mediaKeySubtype: Int16 = 8
    private static let keyDown = 0xA
    private static let keyUp = 0xB

    var isAllowed: Bool { AXIsProcessTrusted() }

    /// Shows the system prompt that leads to the right pane in System Settings.
    func requestAccess() {
        let prompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([prompt: true] as CFDictionary)
    }

    func press(_ key: MediaKey) {
        for phase in [Self.keyDown, Self.keyUp] {
            let event = NSEvent.otherEvent(
                with: .systemDefined, location: .zero, modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(phase << 8)),
                timestamp: 0, windowNumber: 0, context: nil, subtype: Self.mediaKeySubtype,
                data1: key.rawValue << 16 | phase << 8, data2: -1
            )
            event?.cgEvent?.post(tap: .cghidEventTap)
        }
    }

    func pressArrow(forward: Bool, times: Int) {
        let key: Arrow = forward ? .right : .left
        for _ in 0..<times {
            for isDown in [true, false] {
                let event = CGEvent(keyboardEventSource: nil, virtualKey: key.rawValue, keyDown: isDown)
                // Drop any held modifier, so a hold key does not turn this into a shortcut.
                event?.flags = [.maskNumericPad, .maskSecondaryFn]
                event?.post(tap: .cghidEventTap)
            }
        }
    }
}
