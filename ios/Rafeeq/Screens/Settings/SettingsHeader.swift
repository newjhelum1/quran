import SwiftUI

/// The top of the Settings list: room for the top bar's row (back to Home, and the developer
/// tools in debug builds), the large title and the search field. It tells the screen when the
/// title has scrolled away, so the top bar can take over.
struct SettingsHeader: View {
    @Binding var query: String
    @Binding var searching: Bool
    /// The list's top safe area: the title counts as gone once it slides under it.
    let topInset: CGFloat
    @Binding var inlineTitle: Bool
    @Binding var titleMid: CGFloat
    @Environment(\.appLanguage) private var language

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(tr("settings"))
                .settingsFont(.largeTitle)
                .bold()
                .accessibilityAddTraits(.isHeader)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                    inlineTitle = $0.maxY < topInset + TabTopBar.rowHeight
                    titleMid = $0.midY
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, TabTopBar.rowHeight)
            // The system bar keeps its own side margin; pulled out so its field lines up with the title.
            SystemSearchBar(text: $query, active: $searching, placeholder: tr("settingsSearchHint"), urdu: language == .urdu)
                .padding(.horizontal, SystemSearchBar.pullOut)
        }
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
}
