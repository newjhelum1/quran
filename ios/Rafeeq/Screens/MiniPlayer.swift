import RafeeqCore
import SwiftUI

/// The mini player's height.
let miniPlayerHeight: CGFloat = 56

extension EnvironmentValues {
    /// The room the mini player takes over a tab while it shows (0 when it is gone), for
    /// lists that do not get it from the safe area.
    @Entry var miniPlayerRoom: CGFloat = 0
}

/// Plays the open section from [ayah]: the whole juz in a juz, else the surah.
@MainActor
func playFrom(_ section: QuranSection, _ ayah: Ayah) {
    Task {
        switch section {
        case .juz(let n): await QuranAudio.shared.playJuz(n, startGlobal: ayah.number)
        case .surah: await QuranAudio.shared.playSurah(ayah.surahNumber, startAyah: ayah.numberInSurah)
        }
    }
}

/// The player's place, as named in its title: the surah, or the juz.
@MainActor
func playingTitle(_ state: AudioState) -> String {
    let urdu = RafeeqCore.Settings.shared.language.rtl
    if state.scope == .juz, let juz = state.scopeNumber {
        return urdu ? "\(tr("juz")) \(localNumber(juz)) • \(JuzNames.urdu[juz - 1])" : "Juz \(juz)"
    }
    if urdu, let surah = state.surahNumber { return SurahNames.urdu[surah] }
    return state.surahName
}

/// Where the mini player sits, which decides what tapping it opens.
enum PlayerPlace { case elsewhere, reader, ayahFocus }

/// Slides the mini player up from the bottom while something is playing.
struct MiniPlayerSlot: View {
    let place: PlayerPlace
    var show = true
    /// Over the tabs: a rounded card floating above the tab bar, glass on iOS 26.
    var floating = false
    /// The widest the floating card runs: beside the sidebar it keeps a player's size.
    var maxWidth: CGFloat = .infinity
    @State private var audio = QuranAudio.shared
    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        VStack(spacing: 0) {
            if show && audio.state.isVisible {
                Group {
                    if floating {
                        MiniPlayer(place: place).floatingCard(p.card)
                            .frame(maxWidth: maxWidth)
                            .frame(maxWidth: .infinity)
                    } else {
                        MiniPlayer(place: place).background(p.card)
                    }
                }
                    .transition(still ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background(alignment: .bottom) {
            if show && audio.state.isVisible && !floating { p.card.ignoresSafeArea(edges: .bottom) }
        }
        .animation(still ? nil : .spring(response: 0.36, dampingFraction: 0.82), value: show && audio.state.isVisible)
    }
}

/// The Quran mini player.
private struct MiniPlayer: View {
    let place: PlayerPlace
    @State private var audio = QuranAudio.shared
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let state = audio.state
        let urdu = language.rtl
        HStack(spacing: 0) {
            // The reciter, round; a tap on it changes the reciter. Stopping lives in the expanded player.
            Button { nav.push(.chooseReciter) } label: {
                ReciterPhoto(reciter: state.reciter, size: 36)
                    .padding(.horizontal, 6)
                    .frame(maxHeight: .infinity)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tr("chooseReciter"))
            VStack(alignment: .leading, spacing: 0) {
                let unit = tr(state.scope == .juz ? "juz" : "surah")
                let idle = switch place {
                case .ayahFocus: urdu ? state.reciter.nativeName : state.reciter.englishName
                case .reader: tr("tapToExpand")
                case .elsewhere: tr("tapToView")
                }
                let title = state.isComplete ? tr("playbackComplete", unit) : playingTitle(state)
                let label = state.scope == .juz ? "Juz \(state.scopeNumber.map(String.init) ?? "")" : state.surahName
                let subtitle = state.isComplete
                    ? "\(label) • \(localNumber((state.endRemaining + 999) / 1000))s"
                    : "\(idle) • \(localNumber(state.currentAyah?.numberInSurah ?? 1))"
                Text(title)
                    .settingsFont(.subheadline)
                    .bold()
                    .lineLimit(1)
                // The ayah number rolls over as the recitation moves on.
                Text(subtitle)
                    .settingsFont(.footnote)
                    .foregroundStyle(Color.secondary)
                    .lineLimit(1)
                    .id(subtitle)
                    .transition(.opacity)
                    .animation(.easeOut(duration: 0.18), value: subtitle)
            }
            .padding(.leading, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            if state.isComplete {
                if state.canPlayPreviousSelection { SectionButton(symbol: "backward.end.fill", label: tr("previous")) { Task { await audio.playAdjacent(-1) } } }
                if state.canPlayNextSelection { SectionButton(symbol: "forward.end.fill", label: tr("next")) { Task { await audio.playAdjacent(1) } } }
            } else {
                ControlButton(symbol: "backward.fill", label: tr("previous"), enabled: state.canGoPrevious || state.canPlayPreviousSelection) { audio.previousOrPreviousSelection() }
                PlayPauseButton(state: state)
                ControlButton(symbol: "forward.fill", label: tr("next"), enabled: state.canGoNext || state.canPlayNextSelection) { audio.nextOrNextSelection() }
            }
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 6)
        .frame(height: miniPlayerHeight)
        .overlay(alignment: .top) { ProgressLine(state: state) }
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
    }

    /// Once finished it opens nothing.
    private func open() {
        let state = audio.state
        guard !state.isComplete else { return }
        switch place {
        case .reader: nav.push(.ayahFocus)
        case .ayahFocus: nav.push(.chooseReciter)
        case .elsewhere:
            guard let ayah = state.currentAyah else { return }
            if state.scope == .juz, let juz = state.scopeNumber {
                nav.push(.quranReader(surah: nil, ayah: nil, juz: juz))
            } else {
                nav.push(.quranReader(surah: ayah.surahNumber, ayah: ayah.numberInSurah, juz: nil))
            }
            ReaderState.shared.jumpTo = ayah.number
        }
    }
}

/// The progress line along the top: it runs on smoothly between the player's
/// reports, and sweeps while loading.
private struct ProgressLine: View {
    let state: AudioState
    @Environment(\.palette) private var p
    @Environment(\.layoutDirection) private var direction
    @State private var reportedAt = Date()

    var body: some View {
        TimelineView(.animation(paused: !(state.isPlaying || (state.isLoading && !state.isComplete)))) { context in
            GeometryReader { geo in
                let width = geo.size.width
                if state.isLoading && !state.isComplete {
                    let sweep = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.1) / 1.1
                    let w = width * 0.3
                    Rectangle().fill(p.accent).frame(width: w, height: 2).offset(x: sweep * (width + w) - w)
                } else {
                    let fraction = progress(at: context.date)
                    Rectangle().fill(p.accent).frame(width: width * fraction, height: 2)
                }
            }
        }
        .frame(height: 2)
        .onChange(of: state.position) { reportedAt = Date() }
    }

    private func progress(at now: Date) -> Double {
        if state.isComplete { return state.endProgress }
        let duration = state.effectiveDuration
        guard duration > 0 else { return 0 }
        let running = state.isPlaying && !state.isBuffering && state.duration > 0
        let ahead = running ? min(250, now.timeIntervalSince(reportedAt) * 1000) : 0
        return min(1, max(0, (Double(state.position) + ahead) / Double(duration)))
    }
}

/// Back or on an ayah: a system symbol button.
private struct ControlButton: View {
    let symbol: String
    let label: String
    let enabled: Bool
    let action: () -> Void
    @State private var taps = 0

    var body: some View {
        Button(label, systemImage: symbol) {
            taps += 1
            action()
        }
            .labelStyle(.iconOnly)
            .font(.title3)
            .foregroundStyle(Color.primary)
            .frame(width: 44, height: 44)
            .contentShape(.rect)
            .buttonStyle(.plain)
            .disabled(!enabled)
            .opacity(enabled ? 1 : 0.3)
            .haptic(.impact(flexibility: .soft, intensity: 0.6), trigger: taps)
    }
}

/// Play or pause; the system's spinner while the recitation loads.
private struct PlayPauseButton: View {
    let state: AudioState
    @State private var taps = 0

    var body: some View {
        let busy = state.isLoading || state.isBuffering
        Button {
            taps += 1
            QuranAudio.shared.togglePlayPause()
        } label: {
            ZStack {
                if busy {
                    ProgressView().transition(.opacity)
                } else {
                    Image(systemName: state.isPlaying ? "pause.fill" : "play.fill")
                        .font(.title2)
                        .contentTransition(.symbolEffect(.replace))
                }
            }
            .foregroundStyle(Color.primary)
            .frame(width: 44, height: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tr(state.isPlaying ? "pause" : "play"))
        .animation(.smooth(duration: 0.2), value: busy)
        .haptic(.impact(flexibility: .soft, intensity: 0.8), trigger: taps)
    }
}

/// After a surah or juz ends: play the one before or after it.
private struct SectionButton: View {
    let symbol: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: symbol).font(.body)
                Text(label).settingsFont(.caption2).fontWeight(.semibold).lineLimit(1)
            }
            .foregroundStyle(Color.primary)
            .frame(width: 62, height: 48)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// Four bars rising and falling, shown on the index card that is playing.
struct PlayingWave: View {
    let color: Color

    var body: some View {
        TimelineView(.animation) { context in
            let phase = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 0.85) / 0.85
            Canvas { g, size in
                let bar: CGFloat = 3
                let gap = (size.width - 4 * bar) / 3
                for i in 0..<4 {
                    let wave = (sin(phase * .pi * 2 + Double(i) * 1.25) + 1) / 2
                    let h = 7 + wave * (size.height - 9)
                    g.fill(Path(roundedRect: CGRect(x: CGFloat(i) * (bar + gap), y: (size.height - h) / 2, width: bar, height: h), cornerRadius: bar / 2), with: .color(color))
                }
            }
        }
        .frame(width: 24, height: 24)
    }
}

private extension View {
    func floatingCard(_ color: Color) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return Group {
            if #available(iOS 26, *) {
                clipShape(shape).glassEffect(.regular, in: shape)
            } else {
                background(color, in: shape).clipShape(shape).shadow(color: .black.opacity(0.12), radius: 10, y: 3)
            }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }
}
