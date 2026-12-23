import TrackEdgeCore
import SwiftUI

/// S03: what a double-tap does in each corner.
struct CornersPage: View {
    @ObservedObject var model: AppModel
    let onBack: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.medium) {
            PageHeader(title: "Corners", onBack: onBack)
            map
            Text("Double-tap a corner of the trackpad to run its action. With tap to click on, the taps also click.")
                .font(Tokens.Text.caption)
                .foregroundStyle(Tokens.Palette.textMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var map: some View {
        VStack {
            HStack(alignment: .top) { picker(.topLeft); Spacer(); picker(.topRight) }
            Spacer()
            HStack(alignment: .bottom) { picker(.bottomLeft); Spacer(); picker(.bottomRight) }
        }
        .padding(Tokens.Space.medium)
        .frame(width: Tokens.Size.cornerPad.width, height: Tokens.Size.cornerPad.height)
        .background(Tokens.Palette.pad, in: RoundedRectangle(cornerRadius: Tokens.Radius.pad))
    }

    private func picker(_ corner: Corner) -> some View {
        let action = model.preferences.action(for: corner)
        return Menu {
            Picker(corner.label, selection: Binding(get: { action }, set: { model.setAction($0, for: corner) })) {
                ForEach(CornerAction.allCases, id: \.self) { Label($0.label, systemImage: $0.symbol).tag($0) }
            }
            .pickerStyle(.inline)
        } label: {
            CornerFace(corner: corner, action: action)
        }
        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
    }
}

private struct CornerFace: View {
    let corner: Corner
    let action: CornerAction

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.tight) {
            Image(systemName: action.symbol)
                .foregroundStyle(action == .none ? Tokens.Palette.textMuted : Tokens.Palette.volume)
                .frame(height: Tokens.Size.mark)
            Text(action.label).font(Tokens.Text.strong).foregroundStyle(Tokens.Palette.text)
            Text(corner.label).font(Tokens.Text.caption).foregroundStyle(Tokens.Palette.textMuted)
        }
        .lineLimit(1)
        .padding(Tokens.Space.small)
        .frame(width: Self.width, alignment: .leading)
        .background(Tokens.Palette.track, in: RoundedRectangle(cornerRadius: Tokens.Radius.tile))
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(corner.label): \(action.label)")
    }

    private static let width = (Tokens.Size.cornerPad.width - Tokens.Space.medium * 3) / 2
}
