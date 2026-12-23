import AppKit
import SwiftUI

/// The pill that appears above the Dock while something changes.
struct HUDView: View {
    let message: HUDMessage

    var body: some View {
        HStack(spacing: Tokens.Space.medium) {
            switch message {
            case let .level(control, level):
                Image(systemName: control.symbol).foregroundStyle(control.tint).frame(width: Tokens.Size.mark)
                LevelBar(level: level, tint: control.tint)
                Text(level, format: .percent.precision(.fractionLength(0)))
                    .font(Tokens.Text.value)
                    .frame(width: Tokens.Size.hudValue, alignment: .trailing)
            case let .note(symbol, text, control):
                Image(systemName: symbol).foregroundStyle(control.tint).frame(width: Tokens.Size.mark)
                Text(text).font(Tokens.Text.strong).lineLimit(1).truncationMode(.tail)
                Spacer(minLength: 0)
            }
        }
        .foregroundStyle(Tokens.Palette.hudText)
        .padding(.horizontal, Tokens.Space.large)
        .frame(width: Tokens.Size.hud.width, height: Tokens.Size.hud.height)
        .background(Tokens.Palette.hud, in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

private struct LevelBar: View {
    let level: Double
    let tint: Color

    var body: some View {
        GeometryReader { space in
            ZStack(alignment: .leading) {
                Capsule().fill(Tokens.Palette.hudTrack)
                Capsule().fill(tint).frame(width: space.size.width * level)
            }
        }
        .frame(height: Tokens.Size.hudBar)
        .clipShape(Capsule())
    }
}

/// Owns the floating window. It never takes focus and lets every click through.
@MainActor
final class HUDPresenter {
    private lazy var window = makeWindow()
    private lazy var host = NSHostingView(rootView: HUDView(message: .muted))
    private var hide: DispatchWorkItem?

    func show(_ message: HUDMessage) {
        host.rootView = HUDView(message: message)
        place()
        window.animator().alphaValue = 1
        window.alphaValue = 1
        window.orderFrontRegardless()
        speak(message)
        scheduleHide()
    }

    /// The pill never takes focus, so VoiceOver has to be told about it.
    private func speak(_ message: HUDMessage) {
        guard NSWorkspace.shared.isVoiceOverEnabled else { return }
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [
            .announcement: message.spoken, .priority: NSAccessibilityPriorityLevel.high.rawValue,
        ])
    }

    private func scheduleHide() {
        hide?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.fade() }
        hide = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Tokens.Timing.hudVisible, execute: work)
    }

    private func fade() {
        let isStill = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        NSAnimationContext.runAnimationGroup { context in
            context.duration = isStill ? 0 : Tokens.Timing.hudFade
            window.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.window.alphaValue == 0 else { return }
                self.window.orderOut(nil)
            }
        }
    }

    private func place() {
        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(pointer) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        window.setFrameOrigin(NSPoint(x: area.midX - Tokens.Size.hud.width / 2, y: area.minY + Tokens.Size.hudLift))
    }

    private func makeWindow() -> NSPanel {
        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: Tokens.Size.hud),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true
        )
        panel.contentView = host
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isReleasedWhenClosed = false
        return panel
    }
}
