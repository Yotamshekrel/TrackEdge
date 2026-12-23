import SwiftUI

enum PanelPage { case main, settings, corners }

/// Everything inside the menu bar popover.
struct PanelView: View {
    @ObservedObject var model: AppModel
    @State var page = PanelPage.main
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            switch page {
            case .main: MainPage(model: model, open: show)
            case .settings: SettingsPage(model: model) { show(.main) }
            case .corners: CornersPage(model: model) { show(.main) }
            }
        }
        .foregroundStyle(Tokens.Palette.text)
        .padding(Tokens.Space.large)
        .frame(width: Tokens.Size.panelWidth)
        .fixedSize(horizontal: false, vertical: true)
        .background(Tokens.Palette.panel)
    }

    private func show(_ next: PanelPage) {
        withAnimation(reduceMotion ? nil : Tokens.Timing.page) { page = next }
    }
}
