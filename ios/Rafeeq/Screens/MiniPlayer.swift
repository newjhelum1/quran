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
    @State private var audio = QuranAudio.shared
    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        VStack(spacing: 0) {
            if show && audio.state.isVisible {
                Group {
                    if floating {
                        MiniPlayer(place: place).floatingCard(p.card)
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
            // The reciter, round; stopping lives in the expanded player.
            ReciterPhoto(reciter: state.reciter, size: 36)
                .padding(.horizontal, 6)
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
                Txt(title, 15, p.title, .bold, lines: 1)
                // The ayah number rolls over as the recitation moves on.
                Txt(subtitle, 13, p.subtitle, lines: 1)
                    .id(subtitle)
                    .transition(.opacity)
                    .animation(.easeOut(duration: 0.18), value: subtitle)
            }
            .padding(.leading, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            if state.isComplete {
                if state.canPlayPreviousSelection { SectionButton(icon: .skipPrevious, label: "Previous") { Task { await audio.playAdjacent(-1) } } }
                if state.canPlayNextSelection { SectionButton(icon: .skipNext, label: "Next") { Task { await audio.playAdjacent(1) } } }
            } else {
                ControlButton(icon: .skipPrevious, enabled: state.canGoPrevious || state.canPlayPreviousSelection) { audio.previousOrPreviousSelection() }
                PlayPauseButton(state: state)
                ControlButton(icon: .skipNext, enabled: state.canGoNext || state.canPlayNextSelection) { audio.nextOrNextSelection() }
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

private struct ControlButton: View {
    let icon: Glyph
    let enabled: Bool
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Icon(icon, enabled ? p.subtitle : p.subtitle.opacity(0.3), 24)
            .frame(width: 44, height: 44)
            .pressable(scale: 0.85) { if enabled { action() } }
    }
}

/// The round play button; the icon turns between play, pause and a spinner.
private struct PlayPauseButton: View {
    let state: AudioState
    @Environment(\.palette) private var p

    var body: some View {
        let icon: Glyph? = state.isLoading || state.isBuffering ? nil : state.isPlaying ? .pause : .play
        ZStack {
            if let icon {
                Icon(icon, p.title, 22).id(icon).transition(.scale(scale: 0.6).combined(with: .opacity))
            } else {
                Spinner(color: p.accent, size: 16, stroke: 1.5).transition(.opacity)
            }
        }
        .animation(.spring(response: 0.28, dampingFraction: 0.5), value: icon)
        .frame(width: 40, height: 40)
        .background(p.background.opacity(0.82), in: Circle())
        .overlay(Circle().strokeBorder(p.title.opacity(0.1), lineWidth: 1))
        .padding(.horizontal, 2)
        .pressable(scale: 0.88) { QuranAudio.shared.togglePlayPause() }
    }
}

/// After a surah or juz ends: play the one before or after it.
private struct SectionButton: View {
    let icon: Glyph
    let label: String
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        VStack(spacing: 0) {
            Icon(icon, p.title, 18)
            Txt(label, 10, p.title, .semibold, family: .sans, lines: 1)
        }
        .frame(width: 62, height: 48)
        .pressable(scale: 0.9, action)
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
