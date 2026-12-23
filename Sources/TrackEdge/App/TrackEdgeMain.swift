import AppKit

@main
@MainActor
enum TrackEdgeMain {
    /// NSApplication holds its delegate weakly, so it is kept here.
    private static let delegate = AppDelegate()

    static func main() {
        #if DEBUG
        if let folder = Snapshots.requestedFolder { return Snapshots.write(to: folder) }
        #endif
        let app = NSApplication.shared
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
