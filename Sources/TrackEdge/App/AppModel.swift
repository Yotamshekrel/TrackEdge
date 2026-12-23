import Combine
import TrackEdgeCore
import ServiceManagement

/// Shared state behind every screen.
@MainActor
final class AppModel: ObservableObject {
    enum Status { case listening, paused, noTrackpad }

    @Published private(set) var preferences: Preferences
    @Published private(set) var levels: [Control: Double] = [:]
    @Published private(set) var isMuted = false
    @Published private(set) var isAccessAllowed = false
    @Published private(set) var isKeyLightLocked = false
    @Published private(set) var opensAtLogin = false
    @Published private(set) var loginProblem: String?
    @Published private(set) var saveProblem: String?
    @Published var hasTrackpad = true
    /// The control being slid right now.
    @Published var activeControl: Control?

    /// Shows a message in the pill.
    var announce: (HUDMessage) -> Void = { _ in }

    let system: SystemControlling
    private let store: PreferencesStore

    init(system: SystemControlling, store: PreferencesStore = PreferencesStore()) {
        self.system = system
        self.store = store
        preferences = store.load()
        refresh()
    }

    var status: Status {
        guard hasTrackpad else { return .noTrackpad }
        return preferences.isEnabled ? .listening : .paused
    }

    /// True when something switched on needs a permission that is missing.
    var needsAccess: Bool {
        let pressesKeys = preferences.mediaStrip || preferences.bottomDoubleTap || preferences.corners.values.contains(where: \.needsAccess)
        return pressesKeys && !isAccessAllowed
    }

    func set<Value>(_ keyPath: WritableKeyPath<Preferences, Value>, _ value: Value) {
        preferences = preferences.with(keyPath, value)
        do {
            try store.save(preferences)
            saveProblem = nil
        } catch {
            NSLog("TrackEdge: could not save preferences. %@", String(describing: error))
            saveProblem = "That change won't survive a restart."
        }
    }

    func setAction(_ action: CornerAction, for corner: Corner) {
        set(\.corners, preferences.corners.merging([corner: action]) { _, new in new })
    }

    /// Picks up changes made elsewhere: volume keys, Control Centre, System Settings.
    func refresh() {
        let measured = Control.allCases.compactMap { control in system.level(of: control).map { (control, $0) } }
        levels = Dictionary(uniqueKeysWithValues: measured)
        isMuted = system.isMuted() ?? false
        isAccessAllowed = system.isAccessAllowed
        isKeyLightLocked = system.isKeyLightLocked
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }

    /// Returns false when the control cannot be changed on this Mac.
    @discardableResult
    func setLevel(_ level: Double, of control: Control) -> Bool {
        guard system.setLevel(level, of: control) else { return false }
        if control == .volume {
            // Asked fresh, because the mute key works without telling TrackEdge.
            let isStillMuted = system.isMuted() == true && !(level > 0 && system.setMuted(false))
            if isMuted != isStillMuted { isMuted = isStillMuted }
        }
        levels = levels.merging([control: level]) { _, new in new }
        return true
    }

    /// Says why a control did not move, so a slide never looks dead.
    func explainUnavailable(_ control: Control) {
        announce(control == .keyLight && system.isKeyLightLocked ? .roomTooBright : .unavailable(control))
    }

    func toggleMute() {
        let muted = !(system.isMuted() ?? false)
        guard system.setMuted(muted) else { return announce(.unavailable(.volume)) }
        isMuted = muted
        announce(muted ? .muted : .level(.volume, system.level(of: .volume) ?? 0))
    }

    func press(_ key: KeyPresser.MediaKey) {
        guard allowedToPressKeys() else { return }
        system.press(key)
        switch key {
        case .playPause: announce(.note(symbol: "playpause.fill", text: "Play or pause", control: .media))
        case .next: announce(.skipped(forward: true))
        case .previous: announce(.skipped(forward: false))
        }
    }

    func allowedToPressKeys() -> Bool {
        isAccessAllowed = system.isAccessAllowed
        if !isAccessAllowed { announce(.needsAccess) }
        return isAccessAllowed
    }

    func perform(_ action: CornerAction) {
        switch action {
        case .none: break
        case .mute: toggleMute()
        case .muteMicrophone: toggleMicrophone()
        case .playPause: press(.playPause)
        case .nextTrack: press(.next)
        case .previousTrack: press(.previous)
        case .missionControl, .showDesktop, .screenshot, .lockScreen, .sleepDisplay, .screenSaver:
            if !system.perform(action) { announce(.failed) }
        }
    }

    func setOpensAtLogin(_ isOn: Bool) {
        do {
            try isOn ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
            let needsApproval = isOn && SMAppService.mainApp.status == .requiresApproval
            loginProblem = needsApproval ? "Switch TrackEdge on under Login Items to finish." : nil
            if needsApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch {
            NSLog("TrackEdge: login item change failed. %@", error.localizedDescription)
            loginProblem = "macOS refused. Move TrackEdge to Applications and try again."
        }
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }

    private func toggleMicrophone() {
        let muted = !(system.isMicrophoneMuted() ?? false)
        announce(system.setMicrophoneMuted(muted) ? .microphone(isMuted: muted) : .failed)
    }
}
