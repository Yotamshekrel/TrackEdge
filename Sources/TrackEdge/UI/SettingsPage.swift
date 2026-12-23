import TrackEdgeCore
import SwiftUI

/// S02: choices made once.
struct SettingsPage: View {
    @ObservedObject var model: AppModel
    let onBack: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.medium) {
            PageHeader(title: "Settings", onBack: onBack)
            group("Sliding") {
                toggle("Volume on the left", "Brightness moves to the right", \.swapSides)
                toggle("Quarter steps", "Hold ⇧⌥ to switch for one slide", \.preciseSliding)
                toggle("Freeze the pointer", "It stays put while you slide", \.holdPointer)
                toggle("Tap the bottom edge twice", "Plays or pauses", \.bottomDoubleTap)
            }
            group("Avoiding accidents") {
                ChoiceRow(title: "Side edges start in the lower", options: ActiveArea.allCases, selection: model.preferences.activeArea) {
                    model.set(\.activeArea, $0)
                }
                ChoiceRow(title: "Only while holding", options: HoldKey.allCases, selection: model.preferences.holdKey) { model.set(\.holdKey, $0) }
            }
            group("App") {
                ChoiceRow(title: "Look", options: PanelAppearance.allCases, selection: model.preferences.appearance) { model.set(\.appearance, $0) }
                SwitchRow(title: "Start with the Mac", detail: model.loginProblem, isOn: model.opensAtLogin, onChange: model.setOpensAtLogin)
            }
        }
    }

    private func toggle(_ title: String, _ detail: String, _ keyPath: WritableKeyPath<Preferences, Bool>) -> some View {
        SwitchRow(title: title, detail: detail, isOn: model.preferences[keyPath: keyPath]) { model.set(keyPath, $0) }
    }

    private func group(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Space.small) {
            Text(title).font(Tokens.Text.caption).foregroundStyle(Tokens.Palette.textMuted).accessibilityAddTraits(.isHeader)
            VStack(spacing: Tokens.Space.medium) { content() }
                .padding(Tokens.Space.medium)
                .background(Tokens.Palette.tile, in: RoundedRectangle(cornerRadius: Tokens.Radius.tile))
        }
    }
}
