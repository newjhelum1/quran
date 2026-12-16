import RafeeqCore
import SwiftUI

/// Choose a surah or a juz for the open reader, or, with [audio], for the recitation; the
/// current one is ticked and in view.
struct QuranSectionPickerScreen: View {
    let juz: Bool
    let audio: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var language
    @State private var quran: QuranText?

    var body: some View {
        let urdu = language.rtl
        let playing = QuranAudio.shared.state
        let current: QuranSection? = !audio ? ReaderState.shared.section
            : playing.scopeNumber.map { playing.scope == .juz ? .juz($0) : .surah($0) }
        ScrollViewReader { proxy in
            List {
                Section {
                    if juz {
                        ForEach(1...30, id: \.self) { n in
                            SettingsChoiceRow(
                                title: urdu ? "\(tr("juz")) \(localNumber(n)) • \(JuzNames.urdu[n - 1])" : "Juz \(n)",
                                selected: current == .juz(n)
                            ) { choose(.juz(n)) }
                            .id(n)
                        }
                    } else {
                        ForEach(quran?.surahs ?? [], id: \.number) { s in
                            SettingsChoiceRow(
                                title: "\(localNumber(s.number)). " + (urdu ? SurahNames.urdu[s.number] : s.englishName),
                                subtitle: urdu ? SurahNames.urduMeanings[s.number] : s.englishNameTranslation,
                                selected: current == .surah(s.number)
                            ) { choose(.surah(s.number)) }
                            .id(s.number)
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 12, for: .scrollContent)
            .settingsPageTitle(tr(juz ? "chooseJuz" : "chooseSurah"), large: false)
            .task {
                quran = try? await AppData.shared.quran()
                switch current {
                case .juz(let n) where juz: proxy.scrollTo(n, anchor: .center)
                case .surah(let n) where !juz: proxy.scrollTo(n, anchor: .center)
                default: break
                }
            }
        }
    }

    private func choose(_ section: QuranSection) {
        if audio {
            Task {
                switch section {
                case .juz(let n): await QuranAudio.shared.playJuz(n)
                case .surah(let n): await QuranAudio.shared.playSurah(n)
                }
            }
        } else {
            ReaderState.shared.section = section
        }
        dismiss()
    }
}
