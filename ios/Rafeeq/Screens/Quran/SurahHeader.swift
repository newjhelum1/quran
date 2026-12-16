import RafeeqCore
import SwiftUI

/// A surah's opening in the reader, on the page itself: its name in calligraphy, the name
/// and what it means, where it was revealed and how many ayahs it has, and Play (Pause
/// while it is reciting).
struct SurahHeader: View {
    let surah: Surah
    let ayahs: Int
    let play: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @State private var audio = QuranAudio.shared

    var body: some View {
        let urdu = language.rtl
        let makki = surah.revelationType.lowercased().contains("meccan")
        let state = audio.state
        let ours = state.scope == .surah && state.scopeNumber == surah.number && !state.isComplete
        let playing = ours && state.isPlaying
        VStack(spacing: 12) {
            // The font draws "surahNNN" as that surah's name in calligraphy.
            Text(verbatim: String(format: "surah%03d", surah.number))
                .font(AppFont.surahNames(92))
                .foregroundStyle(p.accent)
                .frame(height: 108)
                .accessibilityLabel(urdu ? SurahNames.urdu[surah.number] : surah.englishName)
            VStack(spacing: 4) {
                Text(urdu ? SurahNames.urdu[surah.number] : surah.englishName)
                    .settingsFont(.title2).fontWeight(.semibold)
                    .foregroundStyle(p.title)
                Text(urdu ? SurahNames.urduMeanings[surah.number] : surah.englishNameTranslation)
                    .settingsFont(.subheadline)
                    .foregroundStyle(p.subtitle)
                Text(verbatim: "\(tr(makki ? "meccan" : "medinan")) - \(tr("ayahsCount", localNumber(ayahs)))")
                    .settingsFont(.footnote)
                    .foregroundStyle(p.subtitle)
            }
            .multilineTextAlignment(.center)
            Button {
                if ours { audio.togglePlayPause() } else { play() }
            } label: {
                Label(tr(playing ? "pause" : "play"), systemImage: playing ? "pause.fill" : "play.fill")
                    .settingsFont(.body).fontWeight(.semibold)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(minWidth: 96)
                    .padding(.vertical, 2)
            }
            .controlSize(.large)
            .modifier(ProminentPlayStyle(tint: p.accent))
            .animation(.smooth(duration: 0.25), value: playing)
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
        .padding(.bottom, 28)
    }
}
