import RafeeqCore
import SwiftUI

/// A surah's row; in search it also gives the ayah count, so a match by count is plain to see.
struct SurahRow: View {
    let surah: Surah
    var ayahCount = false
    @Environment(Navigator.self) private var nav
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language.rtl
        let meaning = urdu ? SurahNames.urduMeanings[surah.number] : surah.englishNameTranslation
        QuranIndexRow(
            number: surah.number,
            title: urdu ? SurahNames.urdu[surah.number] : surah.englishName,
            subtitle: ayahCount ? meaning + "  ·  " + tr("ayahsCount", localNumber(surah.ayahs.count)) : meaning,
            scope: .surah
        ) {
            nav.push(.quranReader(surah: surah.number, ayah: nil, juz: nil))
        }
    }
}
