import AppKit

/// One-shot things macOS can do, none of which need a permission.
struct SystemActions {
    private static let missionControl = "/System/Applications/Mission Control.app"
    private static let screenshot = "/System/Applications/Utilities/Screenshot.app"
    private static let screenSaver = "/System/Library/CoreServices/ScreenSaverEngine.app"
    private static let lock = PrivateLibrary(framework: "login")
        .function("SACLockScreenImmediate", as: (@convention(c) () -> Int32).self)

    func openMissionControl() -> Bool { open(Self.missionControl) }
    func openScreenshot() -> Bool { open(Self.screenshot) }
    func startScreenSaver() -> Bool { open(Self.screenSaver) }
    func showDesktop() -> Bool { run("\(Self.missionControl)/Contents/MacOS/Mission Control", ["1"]) }
    func sleepDisplay() -> Bool { run("/usr/bin/pmset", ["displaysleepnow"]) }

    func lockScreen() -> Bool {
        guard let lock = Self.lock else { return false }
        return lock() == 0
    }

    private func open(_ path: String) -> Bool { NSWorkspace.shared.open(URL(fileURLWithPath: path)) }

    private func run(_ path: String, _ arguments: [String]) -> Bool {
        do {
            try Process.run(URL(fileURLWithPath: path), arguments: arguments)
            return true
        } catch {
            NSLog("TrackEdge: could not run %@. %@", path, error.localizedDescription)
            return false
        }
    }
}
