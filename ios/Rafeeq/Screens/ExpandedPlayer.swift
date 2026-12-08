import RafeeqCore
import SwiftUI

/**
 * The expanded player under the ayah being recited: the reciter (photo and name; tap to
 * change), where the recitation is, and every control: sleep timer, previous, play or
 * pause, next and stop. It ends the flow here: nothing opens past it but the reciters.
 */
struct ExpandedPlayer: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @State private var audio = QuranAudio.shared
    @State private var choosingSleep = false

    var body: some View {
        let state = audio.state
        VStack(spacing: 14) {
            ReciterCard(reciter: state.reciter) { nav.push(.chooseReciter) }
            VStack(spacing: 6) {
                PlayerProgress(state: state)
                HStack {
                    if !state.ayahs.isEmpty {
                        Txt(tr("ayahOf", localNumber(state.currentIndex + 1), localNumber(state.ayahs.count)), 12, p.subtitle, lines: 1)
                    }
                    Spacer()
                    SleepLabel()
                }
            }
            HStack(spacing: 0) {
                RoundControl(icon: .nightlight, size: 22, tint: audio.sleep == nil ? p.subtitle : p.accent) { choosingSleep = true }
                Spacer()
                RoundControl(icon: .skipPrevious, size: 30, tint: p.title, enabled: state.canGoPrevious || state.canPlayPreviousSelection) {
                    audio.previousOrPreviousSelection()
                }
                Spacer()
                BigPlayButton(state: state)
                Spacer()
                RoundControl(icon: .skipNext, size: 30, tint: p.title, enabled: state.canGoNext || state.canPlayNextSelection) {
                    audio.nextOrNextSelection()
                }
                Spacer()
                RoundControl(icon: .close, size: 22, tint: p.subtitle) {
                    audio.stop()
                    nav.pop()
                }
            }
        }
        .padding(16)
        .playerPanel(p.background)
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
        .confirmationDialog(tr("sleepTimer"), isPresented: $choosingSleep, titleVisibility: .visible) {
            ForEach([15, 30], id: \.self) { m in
                Button(tr("sleepTimerMinutes", localNumber(m))) { audio.setSleep(.minutes(m)) }
            }
            Button(tr("sleepTimerHours_one", localNumber(1))) { audio.setSleep(.minutes(60)) }
            Button(tr("sleepTimerHours_other", localNumber(2))) { audio.setSleep(.minutes(120)) }
            Button(tr(state.scope == .juz ? "sleepEndOfJuz" : "sleepEndOfSurah")) { audio.setSleep(.endOfSection) }
            if audio.sleep != nil {
                Button(tr("sleepTimerOff"), role: .destructive) { audio.setSleep(nil) }
            }
            Button(tr("cancel"), role: .cancel) {}
        }
    }
}

/// The reciter: the photo, large and soft behind the name, and small and round beside it.
private struct ReciterCard: View {
    let reciter: Reciter
    let action: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @State private var photo: UIImage?

    var body: some View {
        HStack(spacing: 12) {
            ReciterPhoto(reciter: reciter, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Txt(language.rtl ? reciter.nativeName : reciter.englishName, 16, p.title, .semibold, lines: 1)
                Txt(tr("reciterTapToChange"), 12, p.subtitle, lines: 1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Icon(.chevronRight, p.subtitle, 20)
                .scaleEffect(x: language.rtl ? -1 : 1)
        }
        .padding(10)
        .background {
            ZStack {
                p.card
                if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                        .blur(radius: 18)
                        .opacity(p.dark ? 0.35 : 0.28)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .contentShape(Rectangle())
        .pressable(scale: 0.98, action)
        .task(id: reciter) { photo = await ReciterPhotos.image(for: reciter) }
    }
}

/// The ayah's progress, running on smoothly between the player's reports.
private struct PlayerProgress: View {
    let state: AudioState
    @Environment(\.palette) private var p
    @State private var reportedAt = Date()

    var body: some View {
        TimelineView(.animation(paused: !state.isPlaying)) { context in
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(p.title.opacity(0.1))
                    Capsule().fill(p.accent).frame(width: geo.size.width * fraction(at: context.date))
                }
            }
        }
        .frame(height: 4)
        .onChange(of: state.position) { reportedAt = Date() }
    }

    private func fraction(at now: Date) -> Double {
        let duration = state.effectiveDuration
        guard duration > 0 else { return 0 }
        let running = state.isPlaying && !state.isBuffering && state.duration > 0
        let ahead = running ? min(250, now.timeIntervalSince(reportedAt) * 1000) : 0
        return min(1, max(0, (Double(state.position) + ahead) / Double(duration)))
    }
}

/// "Stops in 14:59" or "Stops at the end" while the sleep timer is on.
private struct SleepLabel: View {
    @State private var audio = QuranAudio.shared
    @Environment(\.palette) private var p

    var body: some View {
        switch audio.sleep {
        case .endOfSection:
            Txt(tr("sleepStopsAtEnd"), 12, p.accent, .medium, lines: 1)
        case .minutes:
            if let ends = audio.sleepEnds {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let left = max(0, Int(ends.timeIntervalSince(context.date).rounded()))
                    let clock = "\(localNumber(left / 60)):\(left % 60 < 10 ? localNumber(0) : "")\(localNumber(left % 60))"
                    Txt(tr("sleepStopsIn", clock), 12, p.accent, .medium, lines: 1, tabular: true)
                }
            }
        case nil:
            EmptyView()
        }
    }
}

private struct RoundControl: View {
    let icon: Glyph
    let size: CGFloat
    let tint: Color
    var enabled = true
    let action: () -> Void

    var body: some View {
        Icon(icon, enabled ? tint : tint.opacity(0.3), size)
            .frame(width: 48, height: 48)
            .contentShape(Rectangle())
            .pressable(scale: 0.85) { if enabled { action() } }
    }
}

/// The large round play button; the icon turns between play, pause and a spinner.
private struct BigPlayButton: View {
    let state: AudioState
    @Environment(\.palette) private var p

    var body: some View {
        let icon: Glyph? = state.isLoading || state.isBuffering ? nil : state.isPlaying ? .pause : .play
        ZStack {
            if let icon {
                Icon(icon, p.background, 32).id(icon).transition(.scale(scale: 0.6).combined(with: .opacity))
            } else {
                Spinner(color: p.background, size: 24, stroke: 2).transition(.opacity)
            }
        }
        .animation(.spring(response: 0.28, dampingFraction: 0.55), value: icon)
        .frame(width: 66, height: 66)
        .background(p.accent, in: Circle())
        .shadow(color: p.accent.opacity(0.35), radius: 10, y: 4)
        .pressable(scale: 0.9) { QuranAudio.shared.togglePlayPause() }
    }
}

private extension View {
    /// Liquid Glass on iOS 26, a soft card before it.
    func playerPanel(_ color: Color) -> some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        return Group {
            if #available(iOS 26, *) {
                glassEffect(.regular, in: shape)
            } else {
                background(color.opacity(0.94), in: shape).shadow(color: .black.opacity(0.12), radius: 16, y: 4)
            }
        }
    }
}

/// A reciter's photo, round; their initial until it has loaded, or if there is none.
struct ReciterPhoto: View {
    let reciter: Reciter
    let size: CGFloat
    @Environment(\.palette) private var p
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            Circle().fill(p.accent.opacity(0.14))
            if let image {
                // Portraits: keep the face, near the top.
                Image(uiImage: image).resizable().scaledToFill()
                    .frame(width: size, height: size, alignment: .top)
                    .clipped()
                    .transition(.opacity)
            } else {
                Txt(String(reciter.englishName.prefix(1)), size * 0.42, p.accent, .semibold, family: .sans)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .animation(.easeOut(duration: 0.25), value: image != nil)
        .task(id: reciter) { image = await ReciterPhotos.image(for: reciter) }
    }
}

/// Reciters' photos, fetched once from Wikimedia Commons and kept in the caches folder,
/// so they add nothing to the app's size.
@MainActor
enum ReciterPhotos {
    private static var memory: [Reciter: UIImage] = [:]

    static func image(for reciter: Reciter) async -> UIImage? {
        if let image = memory[reciter] { return image }
        guard let url = reciter.photoURL else { return nil }
        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appending(path: "reciters")
        let file = folder.appending(path: "\(reciter.rawValue).img")
        if let data = try? Data(contentsOf: file), let image = UIImage(data: data) {
            memory[reciter] = image
            return image
        }
        var request = URLRequest(url: url)
        request.setValue("Rafeeq/1.0 (iOS app)", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let image = UIImage(data: data) else { return nil }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: file)
        memory[reciter] = image
        return image
    }
}
