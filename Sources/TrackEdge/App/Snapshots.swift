#if DEBUG
import AppKit
import TrackEdgeCore
import SwiftUI

/// Draws each screen to a PNG with made-up levels: `TrackEdge --snapshots <folder>`.
@MainActor
enum Snapshots {
    private static let flag = "--snapshots"
    private static let settleTime = 0.4

    static var requestedFolder: URL? {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return URL(fileURLWithPath: arguments[index + 1], isDirectory: true)
    }

    static func write(to folder: URL) {
        NSApplication.shared.setActivationPolicy(.prohibited)
        for (name, isDark, view) in scenes() {
            do {
                try render(view, isDark: isDark).write(to: folder.appendingPathComponent("\(name).png"))
            } catch {
                NSLog("TrackEdge: snapshot %@ failed. %@", name, error.localizedDescription)
                exit(EXIT_FAILURE)
            }
        }
    }

    private static func scenes() -> [(String, Bool, AnyView)] {
        let panel = { (model: AppModel, page: PanelPage) in AnyView(PanelView(model: model, page: page)) }
        let hud = { (message: HUDMessage) in AnyView(HUDView(message: message)) }
        let sliding = model()
        sliding.activeControl = .volume
        let unplugged = model()
        unplugged.hasTrackpad = false
        let busy = Preferences().with(\.corners, [.topLeft: .missionControl, .topRight: .mute, .bottomLeft: .lockScreen])
        return [
            ("S01", true, panel(model(), .main)),
            ("S01-light", false, panel(model(), .main)),
            ("S01-sliding", true, panel(sliding, .main)),
            ("S01-paused", true, panel(model(Preferences().with(\.isEnabled, false)), .main)),
            ("S01-needs-access", true, panel(model(isAllowed: false), .main)),
            ("S01-no-trackpad", true, panel(unplugged, .main)),
            ("S01-unavailable", true, panel(model(levels: [.brightness: 0.4]), .main)),
            ("S02", true, panel(model(), .settings)),
            ("S02-light", false, panel(model(), .settings)),
            ("S03", true, panel(model(busy), .corners)),
            ("S04-volume", true, hud(.level(.volume, 0.5625))),
            ("S04-brightness", true, hud(.level(.brightness, 1))),
            ("S04-keylight", true, hud(.level(.keyLight, 0.25))),
            ("S04-muted", true, hud(.muted)),
            ("S04-seek", true, hud(.seeking(steps: 3))),
            ("S04-unavailable", true, hud(.unavailable(.keyLight))),
            ("S04-too-bright", true, hud(.roomTooBright)),
        ]
    }

    private static func model(
        _ preferences: Preferences = Preferences(), isAllowed: Bool = true,
        levels: [Control: Double] = [.volume: 0.5625, .brightness: 0.8125, .keyLight: 0.375]
    ) -> AppModel {
        let suite = "TrackEdge.snapshots"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = PreferencesStore(defaults: defaults)
        do { try store.save(preferences) } catch { NSLog("TrackEdge: snapshot preferences failed. %@", error.localizedDescription) }
        return AppModel(system: StillSystem(levels: levels, isAccessAllowed: isAllowed), store: store)
    }

    private static func render(_ view: AnyView, isDark: Bool) throws -> Data {
        let host = NSHostingView(rootView: view)
        let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: isDark ? .darkAqua : .aqua)
        window.backgroundColor = .clear
        window.isOpaque = false
        window.contentView = host
        window.setContentSize(host.fittingSize)
        RunLoop.main.run(until: Date().addingTimeInterval(settleTime))
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { throw CocoaError(.fileWriteUnknown) }
        host.cacheDisplay(in: host.bounds, to: bitmap)
        guard let data = bitmap.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
        return data
    }
}

/// A Mac that never changes.
@MainActor
private struct StillSystem: SystemControlling {
    let levels: [Control: Double]
    let isAccessAllowed: Bool
    let isKeyLightLocked = false

    func requestAccess() {}
    func level(of control: Control) -> Double? { levels[control] }
    func setLevel(_ level: Double, of control: Control) -> Bool { levels[control] != nil }
    func isMuted() -> Bool? { false }
    func setMuted(_ muted: Bool) -> Bool { true }
    func isMicrophoneMuted() -> Bool? { false }
    func setMicrophoneMuted(_ muted: Bool) -> Bool { true }
    func press(_ key: KeyPresser.MediaKey) {}
    func seek(steps: Int) {}
    func tick(_ level: HapticLevel, on deviceID: UInt64?) {}
    func perform(_ action: CornerAction) -> Bool { true }
}
#endif
