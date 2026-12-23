import TrackEdgeCore
import SwiftUI

/// S01: live levels and the settings people reach for most.
struct MainPage: View {
    private static let sensitivityStep = 0.25
    private static let edgeWidthStep = 0.01

    @ObservedObject var model: AppModel
    let open: (PanelPage) -> Void

    var body: some View {
        VStack(spacing: Tokens.Space.medium) {
            header
            if model.needsAccess {
                Notice(text: "Media controls press keys for you. macOS needs your OK first.", button: "Allow", action: model.system.requestAccess)
            }
            if let problem = model.saveProblem { Notice(text: problem, button: nil) {} }
            PadView(model: model)
            tiles
            sliders
            footer
        }
    }

    private var header: some View {
        HStack(spacing: Tokens.Space.small) {
            Mark()
            Text("TrackEdge").font(Tokens.Text.title).accessibilityAddTraits(.isHeader)
            Spacer()
            Button { model.set(\.isEnabled, !model.preferences.isEnabled) } label: { StatusPill(status: model.status) }
                .buttonStyle(.plain)
                .disabled(model.status == .noTrackpad)
                .accessibilityLabel(model.preferences.isEnabled ? "Pause all edges" : "Start listening again")
                .help(model.preferences.isEnabled ? "Pause all edges" : "Start listening again")
        }
    }

    private var tiles: some View {
        Grid(horizontalSpacing: Tokens.Space.small, verticalSpacing: Tokens.Space.small) {
            GridRow {
                hapticsTile
                Button { open(.corners) } label: {
                    TileFace(title: "Corners", detail: cornersDetail, symbol: "viewfinder", tint: Tokens.Palette.volume, isOn: activeCorners > 0)
                }
                .buttonStyle(.plain)
            }
            GridRow {
                mediaTile
                Button { model.set(\.keyLightStrip, !model.preferences.keyLightStrip) } label: {
                    TileFace(
                        title: "Key light", detail: model.preferences.keyLightStrip ? "Top edge" : "Off",
                        symbol: Control.keyLight.symbol, tint: Tokens.Palette.keyLight, isOn: model.preferences.keyLightStrip
                    )
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(model.preferences.keyLightStrip ? .isSelected : [])
            }
        }
    }

    private var hapticsTile: some View {
        let level = model.preferences.haptics
        return Menu {
            Picker("Ticks", selection: Binding(get: { level }, set: chooseHaptics)) {
                ForEach(HapticLevel.allCases, id: \.self) { Text($0.label).tag($0) }
            }
            .pickerStyle(.inline)
        } label: {
            TileFace(title: "Ticks", detail: level.label, symbol: "waveform", tint: Tokens.Palette.brightness, isOn: level != .off)
        }
        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
    }

    private var mediaTile: some View {
        let choice = MediaChoice(model.preferences)
        return Menu {
            Picker("Bottom edge", selection: Binding(get: { choice }, set: chooseMedia)) {
                ForEach(MediaChoice.allCases, id: \.self) { Text($0.label).tag($0) }
            }
            .pickerStyle(.inline)
        } label: {
            TileFace(title: "Media", detail: choice.label, symbol: Control.media.symbol, tint: Tokens.Palette.media, isOn: choice != .off)
        }
        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
    }

    private var sliders: some View {
        VStack(spacing: Tokens.Space.small) {
            ValueSlider(
                title: "Speed", symbol: "hare", value: model.preferences.sensitivity, range: Preferences.sensitivityRange, step: Self.sensitivityStep,
                valueText: "\(model.preferences.sensitivity.formatted(.number.precision(.fractionLength(0...2))))×"
            ) { model.set(\.sensitivity, $0) }
            ValueSlider(
                title: "Edge depth", symbol: "arrow.left.and.right", value: model.preferences.edgeWidth, range: Preferences.edgeWidthRange,
                step: Self.edgeWidthStep, valueText: model.preferences.edgeWidth.formatted(.percent.precision(.fractionLength(0)))
            ) { model.set(\.edgeWidth, $0) }
        }
    }

    private var footer: some View {
        HStack {
            Button { open(.settings) } label: { Label("Settings", systemImage: "gearshape") }.keyboardShortcut(",")
            Spacer()
            Button { NSApp.terminate(nil) } label: { Label("Quit", systemImage: "power") }.keyboardShortcut("q")
        }
        .buttonStyle(.borderless)
        .font(Tokens.Text.body)
    }

    private var activeCorners: Int { model.preferences.corners.values.filter { $0 != .none }.count }

    private var cornersDetail: String {
        switch activeCorners {
        case 0: return "All off"
        case 1: return Corner.allCases.first { model.preferences.action(for: $0) != .none }.map { "\($0.label): \(model.preferences.action(for: $0).label)" } ?? ""
        default: return "\(activeCorners) in use"
        }
    }

    private func chooseHaptics(_ level: HapticLevel) {
        model.set(\.haptics, level)
        model.system.tick(level, on: nil)
    }

    private func chooseMedia(_ choice: MediaChoice) {
        model.set(\.mediaStrip, choice != .off)
        if choice != .off { model.set(\.mediaMode, choice == .seek ? .seek : .tracks) }
    }
}

/// The media switch and its mode, folded into one menu.
private enum MediaChoice: CaseIterable {
    case tracks, seek, off

    init(_ preferences: Preferences) {
        self = !preferences.mediaStrip ? .off : preferences.mediaMode == .seek ? .seek : .tracks
    }

    var label: String {
        switch self {
        case .tracks: "Change track"
        case .seek: "Scrub video"
        case .off: "Off"
        }
    }
}

private struct StatusPill: View {
    let status: AppModel.Status

    private var look: (String, Color) {
        switch status {
        case .listening: ("Listening", Tokens.Palette.media)
        case .paused: ("Paused", Tokens.Palette.warning)
        case .noTrackpad: ("No trackpad", Tokens.Palette.textMuted)
        }
    }

    var body: some View {
        HStack(spacing: Tokens.Space.tight) {
            Circle().fill(look.1).frame(width: Tokens.Size.dot, height: Tokens.Size.dot)
            Text(look.0).font(Tokens.Text.strong)
        }
        .padding(.horizontal, Tokens.Space.medium)
        .padding(.vertical, Tokens.Space.tight)
        .background(Tokens.Palette.track, in: Capsule())
        .contentShape(Capsule())
    }
}
