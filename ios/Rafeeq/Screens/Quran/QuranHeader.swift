import SwiftUI

/// The top of the Qur'an tab, held still over its pages: the glass back button to Home, the
/// title (large until the page in view scrolls down, then small in the middle of the back
/// button's row), the system search field, and the segmented choice of surahs, juz or
/// bookmarks (hidden while searching).
struct QuranHeader: View {
    @Binding var query: String
    @Binding var searching: Bool
    @Binding var page: QuranPage
    let collapsed: Bool
    @Environment(\.appLanguage) private var language

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                Text(tr("quran"))
                    .settingsFont(.headline)
                    .lineLimit(1)
                    .padding(.horizontal, 60)
                    .opacity(collapsed ? 1 : 0)
                    .accessibilityHidden(true)
                HStack {
                    TabBackButton()
                    Spacer(minLength: 0)
                }
            }
            .frame(height: TabTopBar.rowHeight)
            .padding(.horizontal, 4)
            Text(tr("quran"))
                .settingsFont(.largeTitle)
                .bold()
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: collapsed ? 0 : 41, alignment: .bottomLeading)
                .opacity(collapsed ? 0 : 1)
                .clipped()
            // The system bar keeps its own side margin; pulled out so its field lines up with the title.
            SystemSearchBar(text: $query, active: $searching, placeholder: tr("quranTabSearchHint"), urdu: language == .urdu)
                .padding(.horizontal, SystemSearchBar.pullOut)
            if !searching {
                Picker(selection: $page) {
                    ForEach(QuranPage.allCases) { Text(tr($0.labelKey)).tag($0) }
                } label: {
                    EmptyView()
                }
                .pickerStyle(.segmented)
                .padding(.bottom, 8)
            }
        }
        .padding(.horizontal, 12)
        // Lined up with the lists under it on a wide screen.
        .frame(maxWidth: ReadableWidth.list + 24)
        .frame(maxWidth: .infinity)
        .animation(.smooth(duration: 0.25), value: collapsed)
    }
}
