import RafeeqCore
import SwiftUI

/// The ayah being recited, large, under the system bar: the surah or juz as the title (tap
/// to recite another), the reader's menu, and the ayah as the reader shows it (Arabic,
/// transliteration and translation, parted by hairlines), each rising in as the recitation
/// reaches it. The expanded player floats at the bottom in glass.
struct AyahFocusScreen: View {
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var audio = QuranAudio.shared
    @State private var sheet: ReaderSheet?
    @State private var quran: QuranText?

    var body: some View {
        let state = audio.state
        let ayah = state.currentAyah
        ZStack(alignment: .top) {
            if let ayah {
                ScrollView {
                    FocusAyah(ayah: ayah, surahName: surahName(ayah))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                        .frame(maxWidth: 760)
                        .frame(maxWidth: .infinity)
                }
                .id(ayah.number)
                .transition(still ? .opacity : .asymmetric(
                    insertion: .offset(y: 28).combined(with: .opacity),
                    removal: .offset(y: -28).combined(with: .opacity)
                ))
            } else {
                ContentUnavailableView(tr("noQuranAudioPlaying"), systemImage: "waveform")
                    .frame(maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.smooth(duration: 0.5), value: ayah?.number)
        // The player floats in glass; the ayah scrolls up behind it.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !state.ayahs.isEmpty { ExpandedPlayer { sheet = .reciter } }
        }
        .background(p.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                if state.scopeNumber != nil {
                    FocusTitle(title: title(state)) { sheet = .section }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                ReaderMenu(section: section(state)) { sheet = $0 }
            }
        }
        .task { quran = try? await AppData.shared.quran() }
        .sheet(item: $sheet) { which in
            ReaderSheetFrame {
                switch which {
                case .section: QuranSectionPickerScreen(juz: state.scope == .juz, audio: true)
                case .surah: QuranSectionPickerScreen(juz: false, audio: true)
                case .juz: QuranSectionPickerScreen(juz: true, audio: true)
                case .ayah: QuranAyahPickerScreen(audio: true)
                case .settings: QuranSettingsScreen()
                case .translation: TranslationPickerScreen(forPicture: false)
                case .reciter: ChooseReciterScreen()
                }
            }
        }
    }

    private func section(_ state: AudioState) -> QuranSection {
        state.scope == .juz ? .juz(state.scopeNumber ?? 1) : .surah(state.scopeNumber ?? state.surahNumber ?? 1)
    }

    private func title(_ state: AudioState) -> String {
        if state.scope == .juz { return playingTitle(state) }
        guard let surah = state.surahNumber else { return tr("quran") }
        return "\(localNumber(surah)). \(language.rtl ? SurahNames.urdu[surah] : state.surahName)"
    }

    /// In a juz the ayah says which surah it is in.
    private func surahName(_ ayah: Ayah) -> String? {
        guard audio.state.scope == .juz else { return nil }
        return language.rtl ? SurahNames.urdu[ayah.surahNumber] : quran?.surah(ayah.surahNumber).englishName
    }
}

/// The title in the bar, as the reader's: the name and a chevron; a tap chooses another.
private struct FocusTitle: View {
    let title: String
    let choose: () -> Void

    var body: some View {
        Button(action: choose) {
            HStack(spacing: 4) {
                Text(title).settingsFont(.headline).lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.secondary)
            }
            .foregroundStyle(Color.primary)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// The ayah itself, large: its reference, the Arabic, then the transliteration and the
/// translation, parted by hairlines.
private struct FocusAyah: View {
    let ayah: Ayah
    let surahName: String?
    @Environment(\.palette) private var p
    @State private var cache = TranslationCache.shared

    var body: some View {
        let view = RafeeqCore.Settings.shared.quranView
        let edition = view.translationEditionId
        let key = TranslationCache.key(ayah.surahNumber, edition)
        let transliterated = view.showTransliteration
            && !(cache.texts[TranslationCache.key(ayah.surahNumber, view.transliterationEditionId)]?[ayah.number] ?? "").isEmpty
        let translation = view.showTranslation ? cache.texts[key]?[ayah.number] : nil
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 6) {
                Text(verbatim: "\(localNumber(ayah.surahNumber)):\(localNumber(ayah.numberInSurah))")
                    .monospacedDigit()
                    .environment(\.layoutDirection, .leftToRight)
                if let surahName {
                    Text(verbatim: "- \(surahName)")
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(p.title)
            QuranArabic(ayah: ayah, size: view.arabicFontSize + 8, color: p.title)
            if transliterated {
                AyahDivider()
                AyahTransliteration(ayah: ayah, color: p.accent.opacity(0.9))
            }
            if let translation, !translation.isEmpty {
                AyahDivider()
                TranslationText(text: translation, edition: edition, size: view.translationFontSize + 3, color: p.subtitle)
            }
        }
        .loadsTransliteration(of: ayah.surahNumber)
        .task(id: view.showTranslation ? key : "") {
            if view.showTranslation { await cache.load(ayah.surahNumber, edition) }
        }
    }
}
