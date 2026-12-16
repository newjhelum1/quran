import RafeeqCore
import SwiftUI

/// Jump to an ayah of the open section, found by its number too. While the reader is
/// playing it plays on from there; with [audio], from Ayah Focus, it moves the recitation.
struct QuranAyahPickerScreen: View {
    let audio: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var language
    @State private var quran: QuranText?
    @State private var query = ""

    var body: some View {
        let urdu = language.rtl
        let section = ReaderState.shared.section
        let player = QuranAudio.shared
        let ayahs: [Ayah] = if audio {
            player.state.ayahs
        } else if let quran {
            switch section {
            case .surah(let n): quran.surah(n).ayahs
            case .juz(let n): quran.juz(n)
            }
        } else {
            []
        }
        let many = Set(ayahs.map(\.surahNumber)).count > 1
        let wanted = query.trimmingCharacters(in: .whitespaces)
        let shown = wanted.isEmpty ? ayahs : ayahs.filter { String($0.numberInSurah).hasPrefix(wanted) || localNumber($0.numberInSurah).hasPrefix(wanted) }
        List {
            Section {
                ForEach(shown, id: \.number) { ayah in
                    let name = urdu ? SurahNames.urdu[ayah.surahNumber] : (quran?.surah(ayah.surahNumber).englishName ?? "")
                    SettingsChoiceRow(
                        title: tr("ayahNumber", localNumber(ayah.numberInSurah)),
                        subtitle: many ? name : nil,
                        selected: audio && ayah.number == player.state.currentAyah?.number
                    ) {
                        if audio {
                            player.jumpTo(globalAyah: ayah.number)
                        } else {
                            ReaderState.shared.jumpTo = ayah.number
                            if player.state.isPlaying { playFrom(section, ayah) }
                        }
                        dismiss()
                    }
                }
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: tr("ayahNumberHint"))
        .keyboardType(.numberPad)
        .settingsPageTitle(tr("jumpToAyah"), large: false)
        .task { quran = try? await AppData.shared.quran() }
    }
}
