import AppKit
import TrackEdgeCore
import IOKit

struct DeviceFrame {
    let deviceID: UInt64
    let time: Double
    let contacts: [Contact]
    let aspect: Double
}

/// Streams finger positions from every trackpad, including ones plugged in later.
@MainActor
final class TouchSource {
    private struct Pad {
        let device: Multitouch.Device
        let id: UInt64
        let aspect: Double
    }

    private static let magicMouseFamilies: Set<Int32> = [112, 113]
    /// Rules out Touch Bars, which report as very flat trackpads.
    private static let minimumAspect = 0.3
    private static let rescanDelay = 1.0
    private static let releaseDelay = 2.0

    /// The C callback cannot capture anything, so it finds its way back through here.
    private static weak var current: TouchSource?

    var onFrame: ((DeviceFrame) -> Void)?
    var onDevicesChanged: ((Bool) -> Void)?

    private var pads: [Multitouch.Device: Pad] = [:]
    /// Owns the devices in `pads`.
    private var deviceList: CFArray?
    private var notificationPort: IONotificationPortRef?
    private var iterators: [io_iterator_t] = []
    private var pendingRescan: DispatchWorkItem?

    private let callback: Multitouch.FrameCallback = { device, touches, count, time, _ in
        guard let device else { return }
        let contacts = TouchSource.contacts(in: touches, count: Int(count))
        DispatchQueue.main.async {
            MainActor.assumeIsolated { TouchSource.current?.receive(device, contacts, time) }
        }
    }

    func start() {
        Self.current = self
        connect()
        watchForDevices()
        // Trackpads can go quiet after sleep until they are opened again.
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.scheduleRescan() }
        }
    }

    func stop() {
        for pad in pads.values {
            Multitouch.unregister?(pad.device, callback)
            _ = Multitouch.stop?(pad.device)
        }
        pads = [:]
        // A last frame may still be on its way on the framework's own thread,
        // so the devices outlive the stop by a moment.
        if let retired = deviceList {
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.releaseDelay) { withExtendedLifetime(retired) {} }
        }
        deviceList = nil
    }

    private func connect() {
        guard let list = Multitouch.createList?()?.takeRetainedValue() else {
            onDevicesChanged?(false)
            return
        }
        let devices = (0..<CFArrayGetCount(list)).compactMap { UnsafeMutableRawPointer(mutating: CFArrayGetValueAtIndex(list, $0)) }
        let found = devices.compactMap(Self.pad)
        deviceList = list
        pads = Dictionary(uniqueKeysWithValues: found.map { ($0.device, $0) })
        for pad in found {
            Multitouch.register?(pad.device, callback)
            _ = Multitouch.start?(pad.device, 0)
        }
        onDevicesChanged?(!found.isEmpty)
    }

    private static func pad(for device: Multitouch.Device) -> Pad? {
        var family: Int32 = 0, width: Int32 = 0, height: Int32 = 0, id: UInt64 = 0
        _ = Multitouch.familyID?(device, &family)
        _ = Multitouch.surface?(device, &width, &height)
        _ = Multitouch.deviceID?(device, &id)
        guard !magicMouseFamilies.contains(family), width > 0 else { return nil }
        let aspect = Double(height) / Double(width)
        return aspect >= minimumAspect ? Pad(device: device, id: id, aspect: aspect) : nil
    }

    private func receive(_ device: Multitouch.Device, _ contacts: [Contact], _ time: Double) {
        guard let pad = pads[device] else { return }
        onFrame?(DeviceFrame(deviceID: pad.id, time: time, contacts: contacts, aspect: pad.aspect))
    }

    private nonisolated static func contacts(in touches: UnsafeRawPointer?, count: Int) -> [Contact] {
        guard let touches, count > 0 else { return [] }
        return (0..<count).compactMap { index in
            typealias Layout = Multitouch.TouchLayout
            let touch = touches + index * Layout.stride
            guard Layout.touchingStates.contains(touch.load(fromByteOffset: Layout.state, as: Int32.self)) else { return nil }
            let x = touch.load(fromByteOffset: Layout.x, as: Float.self)
            let y = touch.load(fromByteOffset: Layout.y, as: Float.self)
            guard x.isFinite, y.isFinite else { return nil }
            return Contact(id: Int(touch.load(fromByteOffset: Layout.identifier, as: Int32.self)), x: Double(x), y: Double(y))
        }
    }

    // MARK: Plugging and unplugging

    private func watchForDevices() {
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        notificationPort = port
        IONotificationPortSetDispatchQueue(port, .main)
        let handler: IOServiceMatchingCallback = { _, iterator in
            TouchSource.drain(iterator)
            MainActor.assumeIsolated { TouchSource.current?.scheduleRescan() }
        }
        iterators = [kIOFirstMatchNotification, kIOTerminatedNotification].compactMap { kind in
            var iterator: io_iterator_t = 0
            let result = IOServiceAddMatchingNotification(port, kind, IOServiceMatching("AppleMultitouchDevice"), handler, nil, &iterator)
            guard result == KERN_SUCCESS else {
                NSLog("TrackEdge: cannot watch for trackpads being connected (%d)", result)
                return nil
            }
            // Reading the iterator to its end is what arms the notification.
            Self.drain(iterator)
            return iterator
        }
    }

    private nonisolated static func drain(_ iterator: io_iterator_t) {
        while case let service = IOIteratorNext(iterator), service != 0 { IOObjectRelease(service) }
    }

    private func scheduleRescan() {
        pendingRescan?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.stop()
            self?.connect()
        }
        pendingRescan = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.rescanDelay, execute: work)
    }
}
