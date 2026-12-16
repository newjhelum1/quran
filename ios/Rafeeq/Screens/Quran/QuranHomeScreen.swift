import RafeeqCore
import SwiftUI

/// The Qur'an tab, drawn as the Settings tab is: a large title (shrinking as a page scrolls),
/// the system search field and a segmented choice of surahs, juz or bookmarks held at the top,
/// and under them the three as inset grouped lists, changed with a tap on the segments.
/// Search finds surahs, juz, bookmarks and ayahs.
struct QuranHomeScreen: View {
    @State private var quran: QuranText?
    @State private var failed = false
    @State private var query = ""
    @State private var searching = false
    @State private var tabPage = QuranTabPage.shared
    /// Which pages are scrolled down from their tops.
    @State private var scrolled: Set<QuranPage> = []

    var body: some View {
        VStack(spacing: 0) {
            QuranHeader(query: $query, searching: $searching, page: $tabPage.page, collapsed: scrolled.contains(tabPage.page))
                .padding(.top, 8)
            if let quran {
                if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                    List { QuranSearchResults(quran: quran, query: query) }
                        .modifier(QuranListStyle())
                } else {
                    SegmentPager(selection: $tabPage.page) { shown in
                        List {
                            switch shown {
                            case .surahs:
                                Section {
                                    ForEach(quran.surahs, id: \.number) { SurahRow(surah: $0) }
                                }
                            case .juz:
                                Section {
                                    ForEach(1...30, id: \.self) { JuzRow(juz: $0) }
                                }
                            case .bookmarks:
                                bookmarks(quran)
                            }
                        }
                        .modifier(QuranListStyle())
                        .onScrolledDown { down in
                            if down { scrolled.insert(shown) } else { scrolled.remove(shown) }
                        }
                    }
                }
            } else if failed {
                ContentUnavailableView(tr("errorLoadingQuranData"), systemImage: "exclamationmark.triangle")
                    .frame(maxHeight: .infinity)
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .task {
            if quran == nil {
                do { quran = try await AppData.shared.quran() } catch { failed = true }
            }
        }
    }

    @ViewBuilder
    private func bookmarks(_ quran: QuranText) -> some View {
        let marks = bookmarkedAyahs(quran)
        if marks.isEmpty {
            Section {
                ContentUnavailableView {
                    Label(tr("noBookmarksYet"), systemImage: "bookmark")
                } description: {
                    Text(tr("bookmarkAyahsPrompt"))
                }
            }
            .listRowBackground(Color.clear)
        } else {
            Section {
                ForEach(marks, id: \.1.number) { BookmarkRow(surah: $0.0, ayah: $0.1) }
            }
        }
    }
}
