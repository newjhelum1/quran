import RafeeqCore
import SwiftUI

/// The Qur'an tab's search results, a section for each kind: the ayah asked for ("2:255"),
/// surahs, juz and bookmarks.
struct QuranSearchResults: View {
    let quran: QuranText
    let query: String
    @Environment(Navigator.self) private var nav
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language.rtl
        let found = quranTabSearch(query, quran)
        if found.isEmpty {
            Section {
                ContentUnavailableView(tr("noResultsFound"), systemImage: "magnifyingglass")
            }
            .listRowBackground(Color.clear)
        } else {
            if let (surah, n) = found.ayah {
                Section {
                    Button { nav.push(.quranReader(surah: surah.number, ayah: n, juz: nil)) } label: {
                        SettingsRowLabel(
                            title: (urdu ? SurahNames.urdu[surah.number] : surah.englishName) + "  ·  " + tr("ayahNumber", localNumber(n)),
                            icon: .symbol("book"),
                            value: localNumber(surah.number) + ":" + localNumber(n)
                        )
                    }
                } header: {
                    SettingsSectionHeader(title: tr("goToAyah"))
                }
            }
            if !found.surahs.isEmpty {
                Section {
                    ForEach(found.surahs, id: \.number) { SurahRow(surah: $0, ayahCount: true) }
                } header: {
                    SettingsSectionHeader(title: tr("surah") + "  " + localNumber(found.surahs.count))
                }
            }
            if !found.juz.isEmpty {
                Section {
                    ForEach(found.juz, id: \.self) { JuzRow(juz: $0) }
                } header: {
                    SettingsSectionHeader(title: tr("juz") + "  " + localNumber(found.juz.count))
                }
            }
            if !found.bookmarks.isEmpty {
                Section {
                    ForEach(found.bookmarks, id: \.1.number) { BookmarkRow(surah: $0.0, ayah: $0.1) }
                } header: {
                    SettingsSectionHeader(title: tr("bookmarks") + "  " + localNumber(found.bookmarks.count))
                }
            }
        }
    }
}
