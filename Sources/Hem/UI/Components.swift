import HemCore
import SwiftUI

/// The app mark: a corner of cloth with a stitched hem.
struct Mark: View {
    var body: some View {
        RoundedRectangle(cornerRadius: Tokens.Space.tight)
            .strokeBorder(style: StrokeStyle(lineWidth: Tokens.Stitch.width, lineCap: .round, dash: [4, 3.4]))
            .frame(width: Tokens.Size.mark, height: Tokens.Size.mark)
            .accessibilityHidden(true)
    }
}

/// A full-width bar you drag sideways, with its name and value written inside.
struct ValueSlider: View {
    let title: String
    let symbol: String
    let value: Double
    let range: ClosedRange<Double>
    let step: Double
    let valueText: String
    let onChange: (Double) -> Void

    @FocusState private var isFocused: Bool

    private var share: Double { (value - range.lowerBound) / (range.upperBound - range.lowerBound) }

    var body: some View {
        GeometryReader { space in
            ZStack(alignment: .leading) {
                Tokens.Palette.track
                Tokens.Palette.fill.frame(width: space.size.width * share)
                HStack {
                    Label(title, systemImage: symbol).font(Tokens.Text.strong)
                    Spacer()
                    Text(valueText).font(Tokens.Text.value)
                }
                .padding(.horizontal, Tokens.Space.medium)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { change(to: $0.location.x / space.size.width) })
        }
        .frame(height: Tokens.Size.control)
        .clipShape(RoundedRectangle(cornerRadius: Tokens.Radius.strip))
        .focusRing(isFocused, radius: Tokens.Radius.strip)
        .focusable()
        .focused($isFocused)
        .onMoveCommand { direction in
            if direction == .right || direction == .up { nudge(1) }
            if direction == .left || direction == .down { nudge(-1) }
        }
        .accessibilityRepresentation {
            Slider(value: Binding(get: { value }, set: report), in: range, step: step) { Text(title) }
                .accessibilityValue(valueText)
        }
    }

    private func change(to share: Double) {
        let raw = range.lowerBound + share.clamped(to: 0...1) * (range.upperBound - range.lowerBound)
        report((raw / step).rounded() * step)
    }

    private func nudge(_ direction: Double) { report(value + direction * step) }

    private func report(_ new: Double) {
        let bounded = new.clamped(to: range)
        if bounded != value { onChange(bounded) }
    }
}

/// Icon, name and current state. Used as the face of a button or a menu.
struct TileFace: View {
    let title: String
    let detail: String
    let symbol: String
    let tint: Color
    let isOn: Bool

    var body: some View {
        HStack(spacing: Tokens.Space.small) {
            Image(systemName: symbol)
                .font(Tokens.Text.strong)
                .foregroundStyle(isOn ? Tokens.Palette.onControl : Tokens.Palette.textMuted)
                .frame(width: Tokens.Size.icon, height: Tokens.Size.icon)
                .background(isOn ? tint : Tokens.Palette.track, in: Circle())
            VStack(alignment: .leading, spacing: Tokens.Space.hair) {
                Text(title).font(Tokens.Text.strong).foregroundStyle(Tokens.Palette.text)
                Text(detail).font(Tokens.Text.caption).foregroundStyle(Tokens.Palette.textMuted)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(Tokens.Space.small)
        .background(Tokens.Palette.tile, in: RoundedRectangle(cornerRadius: Tokens.Radius.tile))
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(detail)")
    }
}

/// A labelled row of choices.
struct ChoiceRow<Option: Labelled>: View {
    let title: String
    let options: [Option]
    let selection: Option
    let onSelect: (Option) -> Void

    var body: some View {
        HStack {
            Text(title).font(Tokens.Text.body)
            Spacer()
            Picker(title, selection: Binding(get: { selection }, set: onSelect)) {
                ForEach(options, id: \.self) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
        }
    }
}

struct SwitchRow: View {
    let title: String
    let detail: String?
    let isOn: Bool
    let onChange: (Bool) -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: Tokens.Space.hair) {
                Text(title).font(Tokens.Text.body)
                if let detail {
                    Text(detail).font(Tokens.Text.caption).foregroundStyle(Tokens.Palette.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            Toggle(title, isOn: Binding(get: { isOn }, set: onChange)).toggleStyle(.switch).controlSize(.small).labelsHidden()
        }
    }
}

/// Title bar for a page that leads back to the main panel.
struct PageHeader: View {
    let title: String
    let onBack: () -> Void

    var body: some View {
        HStack(spacing: Tokens.Space.small) {
            Button(action: onBack) { Image(systemName: "chevron.left").frame(width: Tokens.Size.icon, height: Tokens.Size.icon) }
                .buttonStyle(.borderless)
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel("Back")
            Text(title).font(Tokens.Text.title).accessibilityAddTraits(.isHeader)
            Spacer()
        }
    }
}

struct Notice: View {
    let text: String
    let button: String?
    let action: () -> Void

    var body: some View {
        HStack(spacing: Tokens.Space.small) {
            Image(systemName: "exclamationmark.circle.fill").foregroundStyle(Tokens.Palette.warning)
            Text(text).font(Tokens.Text.caption).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if let button { Button(button, action: action).controlSize(.small) }
        }
        .padding(Tokens.Space.small)
        .background(Tokens.Palette.tile, in: RoundedRectangle(cornerRadius: Tokens.Radius.tile))
    }
}

extension View {
    func focusRing(_ isVisible: Bool, radius: CGFloat) -> some View {
        overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Color.accentColor, lineWidth: isVisible ? Tokens.Stitch.width : 0))
    }
}
