import AppKit
import HemCore

/// Joins touches to actions: runs the gesture engine and carries out what it reports.
@MainActor
final class SlideCoordinator {
    private struct ActiveSlide {
        let session: SlideSession
        let deviceID: UInt64
        /// The level this slide has reached, or nil when it cannot be read.
        let level: Double?
        let seekSteps: Int

        func with(session: SlideSession? = nil, level: Double? = nil, seekSteps: Int? = nil) -> ActiveSlide {
            ActiveSlide(session: session ?? self.session, deviceID: deviceID, level: level ?? self.level, seekSteps: seekSteps ?? self.seekSteps)
        }
    }

    /// If the trackpad goes silent mid-slide, the pointer must not stay frozen.
    private static let silenceLimit = 0.5
    private static let watchdogInterval = 0.25

    private let model: AppModel
    private let pointer = PointerHold()
    private var states: [UInt64: GestureState] = [:]
    private var slide: ActiveSlide?
    private var touchDownPointer: CGPoint?
    private var lastFrame = Date.distantPast
    private var watchdog: Timer?

    init(model: AppModel) { self.model = model }

    func receive(_ raw: DeviceFrame) {
        lastFrame = Date()
        // A slide on one trackpad is not disturbed by touches on another.
        if let slide, slide.deviceID != raw.deviceID { return }

        let state = states[raw.deviceID] ?? GestureState()
        let flags = CGEventSource.flagsState(.combinedSessionState)
        let frame = TouchFrame(
            time: raw.time, contacts: raw.contacts, aspect: raw.aspect,
            isMouseDown: CGEventSource.buttonState(.combinedSessionState, button: .left),
            isHoldKeyDown: Self.isHeld(model.preferences.holdKey, flags)
        )
        if state.isWaiting { touchDownPointer = PointerHold.pointer }

        let step = GestureEngine.advance(state, with: frame, config: GestureConfig(preferences: model.preferences))
        states[raw.deviceID] = step.state
        if slide != nil { pointer.refresh() }
        for event in step.events { handle(event, deviceID: raw.deviceID, isFine: flags.contains([.maskShift, .maskAlternate])) }
    }

    /// Ends any slide and lets go of the pointer. Safe to call at any time.
    func cancel() {
        states = [:]
        endSlide()
    }

    private static func isHeld(_ key: HoldKey, _ flags: CGEventFlags) -> Bool {
        switch key {
        case .none: true
        case .fn: flags.contains(.maskSecondaryFn)
        case .option: flags.contains(.maskAlternate)
        }
    }

    private func handle(_ event: GestureEvent, deviceID: UInt64, isFine: Bool) {
        switch event {
        case let .slideBegan(edge): beginSlide(edge, deviceID)
        case let .slideMoved(_, delta): moveSlide(delta, isFine: isFine)
        case .slideEnded: endSlide()
        case let .doubleTap(.corner(corner)):
            model.system.tick(model.preferences.haptics, on: deviceID)
            model.perform(model.preferences.action(for: corner))
        case .doubleTap(.bottomEdge):
            model.system.tick(model.preferences.haptics, on: deviceID)
            model.press(.playPause)
        }
    }

    private func beginSlide(_ edge: Edge, _ deviceID: UInt64) {
        guard let control = model.preferences.control(for: edge) else { return }
        slide = ActiveSlide(
            session: SlideSession(control: control, preferences: model.preferences),
            deviceID: deviceID, level: model.system.level(of: control), seekSteps: 0
        )
        model.activeControl = control
        guard model.preferences.holdPointer, let anchor = touchDownPointer ?? PointerHold.pointer else { return }
        pointer.begin(at: anchor)
        startWatchdog()
    }

    private func moveSlide(_ delta: Double, isFine: Bool) {
        guard let current = slide else { return }
        let (session, command) = current.session.moved(by: delta, isFineKeyDown: isFine)
        let moved = current.with(session: session)
        slide = moved
        switch command {
        case nil: break
        case let .adjust(control, steps, size): adjust(control, steps, size, in: moved)
        case let .skip(forward):
            model.system.tick(model.preferences.haptics, on: moved.deviceID)
            model.press(forward ? .next : .previous)
        case let .seek(steps): seek(steps, in: moved)
        }
    }

    private func adjust(_ control: Control, _ steps: Int, _ size: Double, in slide: ActiveSlide) {
        guard let level = slide.level else { return model.announce(.unavailable(control)) }
        let target = Level.stepped(level, by: steps, size: size)
        if target != level || (control == .volume && model.isMuted) {
            guard model.setLevel(target, of: control) else { return model.announce(.unavailable(control)) }
            model.system.tick(model.preferences.haptics, on: slide.deviceID)
        }
        self.slide = slide.with(level: target)
        model.announce(.level(control, target))
    }

    private func seek(_ steps: Int, in slide: ActiveSlide) {
        guard model.allowedToPressKeys() else { return }
        let total = slide.seekSteps + steps
        self.slide = slide.with(seekSteps: total)
        model.system.seek(steps: steps)
        model.system.tick(model.preferences.haptics, on: slide.deviceID)
        model.announce(.seeking(steps: total))
    }

    private func endSlide() {
        watchdog?.invalidate()
        watchdog = nil
        pointer.end()
        slide = nil
        if model.activeControl != nil { model.activeControl = nil }
    }

    private func startWatchdog() {
        watchdog?.invalidate()
        let timer = Timer(timeInterval: Self.watchdogInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, Date().timeIntervalSince(self.lastFrame) > Self.silenceLimit else { return }
                self.cancel()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        watchdog = timer
    }
}
