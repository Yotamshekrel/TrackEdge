import TrackEdgeCore
import SwiftUI

/// A small trackpad with live edges. Drag an edge here and it does the real thing.
struct PadView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: Tokens.Space.small) {
            side(.left)
            VStack(spacing: Tokens.Space.small) {
                if let control = model.preferences.control(for: .top) { strip(control, isVertical: false) }
                centre.frame(maxWidth: .infinity, maxHeight: .infinity)
                if model.preferences.control(for: .bottom) != nil { MediaButtons(model: model) }
            }
            side(.right)
        }
        .padding(Tokens.Space.medium)
        .frame(height: Tokens.Size.padHeight)
        .background(Tokens.Palette.pad, in: RoundedRectangle(cornerRadius: Tokens.Radius.pad))
        .overlay(stitches)
        .opacity(model.status == .listening ? 1 : 0.55)
    }

    private var stitches: some View {
        RoundedRectangle(cornerRadius: Tokens.Radius.pad - Tokens.Stitch.inset)
            .strokeBorder(style: StrokeStyle(lineWidth: Tokens.Stitch.width, lineCap: .round, dash: Tokens.Stitch.dash))
            .foregroundStyle(model.activeControl?.tint ?? Tokens.Palette.track)
            .padding(Tokens.Stitch.inset)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    @ViewBuilder private func side(_ edge: TrackEdgeCore.Edge) -> some View {
        if let control = model.preferences.control(for: edge) { strip(control, isVertical: true) }
    }

    private func strip(_ control: Control, isVertical: Bool) -> some View {
        EdgeStrip(
            control: control, level: model.levels[control], isMuted: control == .volume && model.isMuted,
            lockReason: control == .keyLight && model.isKeyLightLocked ? "macOS keeps the keyboard light off while the room is bright" : nil,
            isVertical: isVertical
        ) { model.setLevel($0, of: control) }
    }

    private var centre: some View {
        VStack(spacing: Tokens.Space.hair) {
            if let control = model.activeControl, let level = model.levels[control] {
                Text(level, format: .percent.precision(.fractionLength(0))).font(Tokens.Text.live)
                Text(control.title).font(Tokens.Text.caption).foregroundStyle(Tokens.Palette.textMuted)
            } else {
                Text(hint.title).font(Tokens.Text.strong)
                Text(hint.detail).font(Tokens.Text.caption).foregroundStyle(Tokens.Palette.textMuted)
            }
        }
        .multilineTextAlignment(.center)
    }

    private var hint: (title: String, detail: String) {
        switch model.status {
        case .listening: ("Run a finger along an edge", "On the trackpad, or right here")
        case .paused: ("Taking a break", "Edges do nothing while paused")
        case .noTrackpad: ("No trackpad found", "Connect one and it appears by itself")
        }
    }
}

/// One edge: a filled bar for a level that can be set.
private struct EdgeStrip: View {
    private static let step = 1.0 / 16

    let control: Control
    let level: Double?
    let isMuted: Bool
    let lockReason: String?
    let isVertical: Bool
    let onChange: (Double) -> Void

    @FocusState private var isFocused: Bool

    private var shown: Double { isMuted ? 0 : (level ?? 0) }
    private var canChange: Bool { level != nil && lockReason == nil }
    private var percent: String { !canChange ? "–" : "\(Int((shown * 100).rounded()))" }

    private var spokenValue: String {
        guard canChange else { return lockReason ?? "Not available on this Mac" }
        return isMuted ? "Muted" : "\(percent) percent"
    }

    var body: some View {
        GeometryReader { space in
            ZStack(alignment: isVertical ? .bottom : .leading) {
                Tokens.Palette.track
                control.tint.frame(
                    width: isVertical ? nil : space.size.width * shown,
                    height: isVertical ? space.size.height * shown : nil
                )
                labels
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                let share = isVertical ? 1 - drag.location.y / space.size.height : drag.location.x / space.size.width
                if canChange { onChange(share.clamped(to: 0...1)) }
            })
        }
        .frame(width: isVertical ? Tokens.Size.strip : nil, height: isVertical ? nil : Tokens.Size.strip)
        .clipShape(RoundedRectangle(cornerRadius: Tokens.Radius.strip))
        .animation(Tokens.Timing.level, value: shown)
        .focusRing(isFocused, radius: Tokens.Radius.strip)
        .focusable(canChange)
        .focused($isFocused)
        .onMoveCommand { direction in
            if direction == .up || direction == .right { nudge(1) }
            if direction == .down || direction == .left { nudge(-1) }
        }
        .accessibilityRepresentation {
            Slider(value: Binding(get: { shown }, set: onChange), in: 0...1, step: Self.step) { Text(control.title) }
                .accessibilityValue(spokenValue)
                .disabled(!canChange)
        }
        .help(lockReason ?? (level == nil ? "\(control.title) can't be set on this Mac right now" : control.title))
    }

    @ViewBuilder private var labels: some View {
        let icon = Image(systemName: isMuted ? "speaker.slash.fill" : control.symbol)
            .foregroundStyle(isCovered(at: 0.14) ? Tokens.Palette.onControl : Tokens.Palette.textMuted)
        let number = Text(percent).font(Tokens.Text.value)
            .foregroundStyle(isCovered(at: 0.88) ? Tokens.Palette.onControl : Tokens.Palette.textMuted)
        if isVertical {
            VStack { number; Spacer(); icon }.padding(.vertical, Tokens.Space.small)
        } else {
            HStack { icon; Spacer(); number }.padding(.horizontal, Tokens.Space.medium)
        }
    }

    /// Whether the fill reaches a point, so text there stays readable.
    private func isCovered(at share: Double) -> Bool { shown >= share }

    private func nudge(_ steps: Int) {
        guard canChange, let level else { return }
        onChange(Level.stepped(level, by: steps, size: Self.step))
    }
}

private struct MediaButtons: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: Tokens.Space.large) {
            button("Previous track", "backward.end.fill", .previous)
            button("Play or pause", "playpause.fill", .playPause)
            button("Next track", "forward.end.fill", .next)
        }
        .frame(maxWidth: .infinity)
        .frame(height: Tokens.Size.strip)
        .background(Tokens.Palette.track, in: RoundedRectangle(cornerRadius: Tokens.Radius.strip))
    }

    private func button(_ title: String, _ symbol: String, _ key: KeyPresser.MediaKey) -> some View {
        Button { model.press(key) } label: {
            Image(systemName: symbol).frame(width: Tokens.Size.icon, height: Tokens.Size.icon).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .help(title)
    }
}
