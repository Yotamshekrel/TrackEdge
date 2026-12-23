import AppKit
import Combine
import TrackEdgeCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private static let hasLaunchedKey = "hasLaunched"
    private static let refreshInterval = 1.0
    /// The menu bar needs a moment to place a new icon before a panel can hang from it.
    private static let firstOpenDelay = 0.6

    private let model = AppModel(system: SystemControls())
    private let touches = TouchSource()
    private let hud = HUDPresenter()
    private lazy var coordinator = SlideCoordinator(model: model)
    private let popover = NSPopover()
    private var statusItem: NSStatusItem?
    private var refreshTimer: Timer?
    private var subscriptions: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        model.announce = { [weak self] in self?.hud.show($0) }
        makeStatusItem()
        makePopover()
        watchPreferences()

        touches.onDevicesChanged = { [weak self] hasTrackpad in
            self?.coordinator.cancel()
            self?.model.hasTrackpad = hasTrackpad
        }
        touches.onFrame = { [weak self] in self?.coordinator.receive($0) }
        touches.start()
        openOnFirstLaunch()
    }

    func applicationWillTerminate(_ notification: Notification) {
        coordinator.cancel()
        touches.stop()
    }

    /// Opening the app again from Finder shows the panel, since there is no Dock icon.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showPanel()
        return false
    }

    private func makeStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "square.dashed", accessibilityDescription: "TrackEdge")
        item.button?.target = self
        item.button?.action = #selector(togglePanel)
        statusItem = item
    }

    private func makePopover() {
        let host = NSHostingController(rootView: PanelView(model: model))
        host.sizingOptions = .preferredContentSize
        popover.contentViewController = host
        popover.behavior = .transient
        popover.delegate = self
    }

    private func watchPreferences() {
        model.$preferences.map(\.appearance).removeDuplicates().sink { [weak self] in
            self?.popover.appearance = Self.appearance(for: $0)
        }.store(in: &subscriptions)
        model.$preferences.map(\.isEnabled).removeDuplicates().sink { [weak self] isEnabled in
            self?.statusItem?.button?.appearsDisabled = !isEnabled
            if !isEnabled { self?.coordinator.cancel() }
        }.store(in: &subscriptions)
    }

    private static func appearance(for choice: PanelAppearance) -> NSAppearance? {
        switch choice {
        case .system: nil
        case .dark: NSAppearance(named: .darkAqua)
        case .light: NSAppearance(named: .aqua)
        }
    }

    @objc private func togglePanel() {
        popover.isShown ? popover.performClose(nil) : showPanel()
    }

    private func showPanel() {
        guard let button = statusItem?.button, !popover.isShown else { return }
        model.refresh()
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        let timer = Timer(timeInterval: Self.refreshInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.model.refresh() }
        }
        RunLoop.main.add(timer, forMode: .common)
        refreshTimer = timer
    }

    func popoverDidClose(_ notification: Notification) {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }

    private func openOnFirstLaunch() {
        guard !UserDefaults.standard.bool(forKey: Self.hasLaunchedKey) else { return }
        UserDefaults.standard.set(true, forKey: Self.hasLaunchedKey)
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.firstOpenDelay) { [weak self] in self?.showPanel() }
    }
}
