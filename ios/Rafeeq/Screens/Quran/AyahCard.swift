import RafeeqCore
import SwiftUI

/// An ayah in the reader, as an iOS card: its reference and actions along the top, then the
/// Arabic, the transliteration and the translation with hairlines between them, as iOS
/// lists part their rows. The ayah being recited takes an outline in the app's colour, eased
/// in and out as the recitation moves on; a tap plays from it, or pauses it while it plays.
struct AyahCard: View {
    let ayah: Ayah
    let play: () -> Void
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var audio = QuranAudio.shared
    @State private var cache = TranslationCache.shared

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        let view = settings.quranView
        let state = audio.state
        let current = state.currentAyah?.number == ayah.number
        let lit = !current && ReaderState.shared.lit == ayah.number
        let playing = current && state.isPlaying
        // On the ayah already chosen, play and pause carry on where it was.
        let tap = current && !state.isComplete ? { audio.togglePlayPause() } : play
        let bookmarked = settings.isBookmarked(surah: ayah.surahNumber, ayah: ayah.numberInSurah)
        let edition = view.translationEditionId
        let key = TranslationCache.key(ayah.surahNumber, edition)
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        let transliteration = view.showTransliteration
            ? cache.texts[TranslationCache.key(ayah.surahNumber, view.transliterationEditionId)]?[ayah.number].flatMap { $0.isEmpty ? nil : $0 }
            : nil

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) {
                Text(verbatim: "\(localNumber(ayah.surahNumber)):\(localNumber(ayah.numberInSurah))")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(p.title)
                    .environment(\.layoutDirection, .leftToRight)
                Spacer(minLength: 0)
                action(tr(playing ? "pauseAudio" : "playAudio"), playing ? "pause.fill" : "play.fill", current ? p.accent : p.subtitle, tap)
                    .contentTransition(.symbolEffect(.replace))
                action(tr(bookmarked ? "removeBookmark" : "bookmarkAyah"), bookmarked ? "bookmark.fill" : "bookmark", bookmarked ? p.accent : p.subtitle) {
                    settings.toggleBookmark(surah: ayah.surahNumber, ayah: ayah.numberInSurah)
                }
                .symbolEffect(.bounce, value: bookmarked)
                // Kept: a firm tap; let go: a light one.
                .haptic(trigger: bookmarked) { _, now in now ? .impact(weight: .medium) : .impact(weight: .light) }
                .contentTransition(.symbolEffect(.replace))
                action(tr("share"), "square.and.arrow.up", p.subtitle) {
                    nav.push(.ayahPicture(surah: ayah.surahNumber, ayah: ayah.numberInSurah, asma: nil, nabi: false))
                }
            }
            QuranArabic(ayah: ayah, size: view.arabicFontSize, color: p.title)
            if transliteration != nil {
                AyahDivider()
                AyahTransliteration(ayah: ayah, color: p.accent.opacity(0.9))
            }
            if view.showTranslation, let value = cache.texts[key]?[ayah.number], !value.isEmpty {
                AyahDivider()
                TranslationText(text: value, edition: edition, size: view.translationFontSize, color: p.subtitle)
            }
        }
        .padding(16)
        .background {
            shape.fill(p.card)
                .overlay { shape.strokeBorder(p.accent.opacity(current ? 0.9 : lit ? 0.45 : 0), lineWidth: 1.5) }
        }
        .scaleEffect(current && !still ? 1.0 : 0.995)
        .animation(.smooth(duration: 0.45), value: current)
        .animation(.smooth(duration: 0.3), value: playing)
        .animation(.easeOut(duration: lit ? 0.25 : 0.8), value: lit)
        .contentShape(shape)
        .onTapGesture(perform: tap)
        .padding(.bottom, 12)
        .loadsTransliteration(of: ayah.surahNumber)
        .task(id: view.showTranslation ? key : "") {
            if view.showTranslation { await cache.load(ayah.surahNumber, edition) }
        }
    }

    /// One action as an icon; its name is read out.
    private func action(_ title: String, _ symbol: String, _ tint: Color, _ perform: @escaping () -> Void) -> some View {
        Button(title, systemImage: symbol, action: perform)
            .labelStyle(.iconOnly)
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(tint)
            .frame(width: 38, height: 34)
            .contentShape(.rect)
            .buttonStyle(.borderless)
    }
}
