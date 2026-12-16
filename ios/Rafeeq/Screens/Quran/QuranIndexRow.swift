import SwiftUI

/// A surah or juz in the list: its number in the app's colour, the name and a line under it,
/// and the forward chevron of a row that opens a page; a wave takes the chevron's place while
/// that surah or juz is being recited. Playing is from the reader and the mini player only.
struct QuranIndexRow: View {
    let number: Int
    let title: String
    let subtitle: String
    let scope: PlaybackScope
    let open: () -> Void
    @State private var audio = QuranAudio.shared
    @Environment(\.palette) private var p

    var body: some View {
        let state = audio.state
        let playing = state.isVisible && state.isPlaying && state.scope == scope && state.scopeNumber == number
        Button(action: open) {
            HStack(spacing: 14) {
                Text(localNumber(number))
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(p.accent)
                    .frame(minWidth: 26, alignment: .leading)
                    .environment(\.layoutDirection, .leftToRight)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).settingsFont(.body).foregroundStyle(Color.primary).lineLimit(1)
                    Text(subtitle).settingsFont(.subheadline).foregroundStyle(Color.secondary).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                ZStack {
                    if playing {
                        PlayingWave(color: p.accent).transition(.scale(scale: 0.5).combined(with: .opacity))
                    } else {
                        Image(systemName: "chevron.forward")
                            .font(.footnote.bold())
                            .foregroundStyle(Color(.tertiaryLabel))
                            .transition(.opacity)
                    }
                }
                .frame(width: 24)
                .animation(.easeOut(duration: 0.2), value: playing)
            }
            .contentShape(.rect)
        }
        .accessibilityAddTraits(playing ? .updatesFrequently : [])
    }
}
