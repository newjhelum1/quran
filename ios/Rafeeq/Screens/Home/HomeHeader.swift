import SwiftUI

/// The top of Home, as the Settings tab's: the large title and the search field, which searches
/// the whole app right here on Home. It tells Home where the title is (Insights' glass button
/// rides beside it) and when it has scrolled away, so the top bar can take over.
struct HomeHeader: View {
    @Binding var query: String
    @Binding var searching: Bool
    /// The list's top safe area: the title counts as gone once it slides under it.
    let topInset: CGFloat
    @Binding var inlineTitle: Bool
    @Binding var titleMid: CGFloat
    @Environment(\.appLanguage) private var language

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(tr("appTitle"))
                .settingsFont(.largeTitle)
                .bold()
                .accessibilityAddTraits(.isHeader)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                    inlineTitle = $0.maxY < topInset + TabTopBar.rowHeight
                    titleMid = $0.midY
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                // Room for the glass buttons that ride beside it.
                .padding(.trailing, 60)
            // The system bar keeps its own side margin; pulled out so its field lines up with the title.
            SystemSearchBar(text: $query, active: $searching, placeholder: tr("search"), urdu: language == .urdu)
                .padding(.horizontal, SystemSearchBar.pullOut)
        }
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
}
