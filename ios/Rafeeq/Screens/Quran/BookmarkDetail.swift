import RafeeqCore
import SwiftUI

/// A bookmark opened in its row: the ayah in full at the reader's size, its transliteration
/// and translation as the reader shows them, and its actions as icons: play or pause, the
/// bookmark (filled; a tap takes it off and the row goes), share, and read in the reader.
struct BookmarkDetail: View {
    let ayah: Ayah
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @State private var audio = QuranAudio.shared
    @State private var cache = TranslationCache.shared
    @State private var removed = 0

    var body: some View {
        let view = RafeeqCore.Settings.shared.quranView
        let edition = view.translationEditionId
        let key = TranslationCache.key(ayah.surahNumber, edition)
        let state = audio.state
        let current = state.currentAyah?.number == ayah.number && !state.isComplete
        let playing = current && state.isPlaying
        VStack(alignment: .leading, spacing: 12) {
            QuranArabic(ayah: ayah, size: view.arabicFontSize, color: Color.primary)
            AyahTransliteration(ayah: ayah, color: Color.secondary)
            if view.showTranslation, let value = cache.texts[key]?[ayah.number], !value.isEmpty {
                TranslationText(text: value, edition: edition, size: view.translationFontSize, color: Color.secondary)
            }
            HStack(spacing: 0) {
                action(tr(playing ? "pauseAudio" : "playAudio"), playing ? "pause.fill" : "play.fill") {
                    if current {
                        audio.togglePlayPause()
                    } else {
                        Task { await audio.playSurah(ayah.surahNumber, startAyah: ayah.numberInSurah) }
                    }
                }
                action(tr("removeBookmark"), "bookmark.fill") {
                    removed += 1
                    withAnimation(.snappy(duration: 0.25)) {
                        RafeeqCore.Settings.shared.toggleBookmark(surah: ayah.surahNumber, ayah: ayah.numberInSurah)
                    }
                }
                .haptic(.impact(weight: .light), trigger: removed)
                action(tr("share"), "square.and.arrow.up") {
                    nav.push(.ayahPicture(surah: ayah.surahNumber, ayah: ayah.numberInSurah, asma: nil, nabi: false))
                }
                action(tr("read"), "chevron.forward") {
                    nav.push(.quranReader(surah: ayah.surahNumber, ayah: ayah.numberInSurah, juz: nil))
                }
            }
        }
        .padding(.vertical, 4)
        .loadsTransliteration(of: ayah.surahNumber)
        .task(id: view.showTranslation ? key : "") {
            if view.showTranslation { await cache.load(ayah.surahNumber, edition) }
        }
    }

    /// One action as an icon, sharing the row equally with the others; its name is read out.
    private func action(_ title: String, _ symbol: String, _ perform: @escaping () -> Void) -> some View {
        Button(title, systemImage: symbol, action: perform)
            .labelStyle(.iconOnly)
            .font(.title3)
            .foregroundStyle(p.accent)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(.rect)
            .buttonStyle(.borderless)
    }
}
