import RafeeqCore
import SwiftUI

/**
 * The expanded player under the ayah being recited: the reciter (photo and name; tap to
 * change), where the recitation is, and every control as iOS draws them: sleep timer,
 * previous, play or pause, next and stop. It ends the flow here: nothing opens past it but
 * the reciters.
 */
struct ExpandedPlayer: View {
    let chooseReciter: () -> Void
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @State private var audio = QuranAudio.shared
    @State private var choosingSleep = false

    var body: some View {
        let state = audio.state
        VStack(spacing: 16) {
            ReciterRow(reciter: state.reciter, action: chooseReciter)
            VStack(spacing: 6) {
                PlayerProgress(state: state)
                HStack {
                    if !state.ayahs.isEmpty {
                        Text(tr("ayahOf", localNumber(state.currentIndex + 1), localNumber(state.ayahs.count)))
                            .settingsFont(.caption)
                            .monospacedDigit()
                            .foregroundStyle(p.subtitle)
                            .contentTransition(.numericText())
                            .animation(.smooth, value: state.currentIndex)
                    }
                    Spacer()
                    SleepLabel()
                }
            }
            HStack(spacing: 0) {
                PlayerControl(title: tr("sleepTimer"), symbol: audio.sleep == nil ? "moon.zzz" : "moon.zzz.fill", size: 20,
                              tint: audio.sleep == nil ? p.subtitle : p.accent) { choosingSleep = true }
                Spacer()
                PlayerControl(title: tr("previous"), symbol: "backward.fill", size: 26, tint: p.title,
                              enabled: state.canGoPrevious || state.canPlayPreviousSelection) {
                    audio.previousOrPreviousSelection()
                }
                Spacer()
                BigPlayButton(state: state)
                Spacer()
                PlayerControl(title: tr("next"), symbol: "forward.fill", size: 26, tint: p.title,
                              enabled: state.canGoNext || state.canPlayNextSelection) {
                    audio.nextOrNextSelection()
                }
                Spacer()
                PlayerControl(title: tr("stop"), symbol: "xmark", size: 18, tint: p.subtitle) {
                    audio.stop()
                    nav.pop()
                }
            }
        }
        .padding(18)
        .playerPanel(p.background)
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
        // The sleep timer set (or changed): a success.
        .haptic(trigger: audio.sleep) { _, new in new != nil ? .success : nil }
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

/// The reciter, photo and name, in the panel itself; tapping changes the reciter.
private struct ReciterRow: View {
    let reciter: Reciter
    let action: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                ReciterPhoto(reciter: reciter, size: 44)
                Text(language.rtl ? reciter.nativeName : reciter.englishName)
                    .settingsFont(.body).fontWeight(.semibold)
                    .foregroundStyle(p.title)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(p.subtitle)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(tr("changeReciter"))
    }
}

/// The ayah's progress, running on smoothly between the player's reports.
private struct PlayerProgress: View {
    let state: AudioState
    @Environment(\.palette) private var p
    @State private var reportedAt = Date()

    var body: some View {
        TimelineView(.animation(paused: !state.isPlaying)) { context in
            ProgressView(value: fraction(at: context.date))
                .progressViewStyle(.linear)
                .tint(p.accent)
        }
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
            Label(tr("sleepStopsAtEnd"), systemImage: "moon.zzz.fill")
                .settingsFont(.caption)
                .fontWeight(.medium)
                .foregroundStyle(p.accent)
                .lineLimit(1)
        case .minutes:
            if let ends = audio.sleepEnds {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let left = max(0, Int(ends.timeIntervalSince(context.date).rounded()))
                    let clock = "\(localNumber(left / 60)):\(left % 60 < 10 ? localNumber(0) : "")\(localNumber(left % 60))"
                    Label(tr("sleepStopsIn", clock), systemImage: "moon.zzz.fill")
                        .settingsFont(.caption)
                        .fontWeight(.medium)
                        .monospacedDigit()
                        .foregroundStyle(p.accent)
                        .lineLimit(1)
                }
            }
        case nil:
            EmptyView()
        }
    }
}

/// A control in the player as an SF Symbol; its name is read out.
private struct PlayerControl: View {
    let title: String
    let symbol: String
    let size: CGFloat
    let tint: Color
    var enabled = true
    let action: () -> Void
    @State private var taps = 0

    var body: some View {
        Button(title, systemImage: symbol) {
            taps += 1
            action()
        }
            .labelStyle(.iconOnly)
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(enabled ? tint : tint.opacity(0.3))
            .frame(width: 48, height: 48)
            .contentShape(.rect)
            .buttonStyle(.borderless)
            .disabled(!enabled)
            .contentTransition(.symbolEffect(.replace))
            .haptic(.impact(flexibility: .soft, intensity: 0.6), trigger: taps)
    }
}

/// The large round play button; the icon turns between play, pause and a spinner.
private struct BigPlayButton: View {
    let state: AudioState
    @Environment(\.palette) private var p
    @State private var taps = 0

    var body: some View {
        let waiting = state.isLoading || state.isBuffering
        Button {
            taps += 1
            QuranAudio.shared.togglePlayPause()
        } label: {
            ZStack {
                if waiting {
                    ProgressView().tint(p.background).transition(.opacity)
                } else {
                    Image(systemName: state.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(p.background)
                        .contentTransition(.symbolEffect(.replace))
                        .transition(.opacity)
                }
            }
            .frame(width: 68, height: 68)
            .background(p.accent, in: Circle())
            .shadow(color: p.accent.opacity(0.35), radius: 12, y: 5)
            .contentShape(Circle())
        }
        .buttonStyle(PressScale())
        .accessibilityLabel(tr(state.isPlaying ? "pause" : "play"))
        .animation(.smooth(duration: 0.25), value: waiting)
    }
}

/// Gives a little under the finger.
private struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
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
    private static let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appending(path: "reciters")

    /// The photo if it is already here (in the app, in memory or the caches folder), without
    /// fetching. Reciters with no freely licensed photo online carry a small one in the app.
    static func cached(_ reciter: Reciter) -> UIImage? {
        if let image = memory[reciter] { return image }
        if let image = UIImage(named: "Reciter-\(reciter)") {
            memory[reciter] = image
            return image
        }
        let file = folder.appending(path: "\(reciter.rawValue).img")
        guard let data = try? Data(contentsOf: file), let image = UIImage(data: data) else { return nil }
        memory[reciter] = image
        return image
    }

    static func image(for reciter: Reciter) async -> UIImage? {
        if let image = cached(reciter) { return image }
        guard let url = reciter.photoURL else { return nil }
        let file = folder.appending(path: "\(reciter.rawValue).img")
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
