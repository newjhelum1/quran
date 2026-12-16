import RafeeqCore
import SwiftUI

/// The day's prayers on a sky drawn for the time of day, no photo: the time left until the
/// next prayer large at the top, the day's dates and the place beside it, then the sun's
/// path across the day with the five prayers on it, the sun (or the moon, below the horizon)
/// where now is, and the five names and times.
struct PrayerDayCard: View {
    let nextPrayer: String
    let countdown: String
    /// False when the clock jumps (back on Home after a while): the time is then set at once.
    let rolls: Bool
    let prayers: [TimelineItem]
    let position: Double
    let scene: PrayerScene
    /// The first time Home shows after the app opens (not on coming back to the tab), the sun
    /// sets off from Fajr and travels the day to now, the dots lighting up behind it.
    let intro: Bool
    /// The Hijri date, the Gregorian date and the place, on the trailing side.
    let hijri: String
    let date: String
    let place: String

    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var waiting: Bool
    @State private var started: Date?
    @State private var finished = false

    private static let length = 1.7

    init(nextPrayer: String, countdown: String, rolls: Bool, prayers: [TimelineItem], position: Double, scene: PrayerScene, intro: Bool,
         hijri: String, date: String, place: String) {
        self.nextPrayer = nextPrayer
        self.countdown = countdown
        self.rolls = rolls
        self.prayers = prayers
        self.position = position
        self.scene = scene
        self.intro = intro
        self.hijri = hijri
        self.date = date
        self.place = place
        _waiting = State(initialValue: intro && !HomeIntro.shared.played)
    }

    var body: some View {
        TimelineView(.animation(paused: started == nil || finished)) { timeline in
            card(reveal: reveal(at: timeline.date))
        }
        .task {
            guard waiting else { return }
            HomeIntro.shared.played = true
            if still {
                waiting = false
                return
            }
            try? await Task.sleep(for: .milliseconds(150))
            started = Date()
            waiting = false
            try? await Task.sleep(for: .seconds(Self.length))
            finished = true
        }
    }

    private func reveal(at date: Date) -> Double {
        if finished { return 1 }
        guard let started else { return waiting ? 0 : 1 }
        return drawerCurve(min(date.timeIntervalSince(started) / Self.length, 1))
    }

    @ViewBuilder private func card(reveal: Double) -> some View {
        let sky = DaySky(dark: p.dark)
        let ink = sky.ink
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [sky.top, sky.bottom], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 0) {
                // The next prayer's time is in the row below; the top keeps to the countdown.
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tr("timeUntilPrayer", nextPrayer))
                            .settingsFont(.subheadline).fontWeight(.semibold)
                            .foregroundStyle(ink.opacity(0.85))
                            .lineLimit(1)
                            .id(nextPrayer)
                            .transition(.opacity)
                        // The seconds roll down into place, as the Ramadan countdown's do.
                        Text(countdown)
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .contentTransition(still || !rolls ? .identity : .numericText(countsDown: true))
                            .animation(still || !rolls ? nil : .snappy(duration: 0.32, extraBounce: 0.12), value: countdown)
                    }
                    .layoutPriority(1)
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(hijri).settingsFont(.footnote).fontWeight(.semibold)
                        Text(date).settingsFont(.caption)
                            .foregroundStyle(ink.opacity(0.75))
                        HStack(spacing: 6) {
                            Image(systemName: "location.fill")
                                .imageScale(.small)
                                .accessibilityHidden(true)
                            Text(place)
                        }
                        .settingsFont(.caption)
                        .foregroundStyle(ink.opacity(0.75))
                    }
                    .foregroundStyle(ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .multilineTextAlignment(.trailing)
                }
                .padding(.horizontal, 16)
                .animation(Motion.easeOut(Motion.page), value: nextPrayer)
                SunPath(count: prayers.count, position: position * reveal, ink: ink, sky: sky.top)
                    .frame(maxHeight: .infinity)
                // The one in its time clear, the others softer.
                HStack(spacing: 0) {
                    ForEach(prayers.indices, id: \.self) { i in
                        let active = prayers[i].active
                        VStack(spacing: 2) {
                            Txt(prayers[i].label, 11, ink.opacity(active ? 1 : 0.7), active ? .bold : .medium, lines: 1)
                            Txt(prayers[i].time, 12, ink.opacity(active ? 1 : 0.75), active ? .bold : .semibold, lines: 1, align: .center, tabular: true)
                        }
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                        .animation(Motion.easeOut(Motion.page), value: active)
                    }
                }
                .padding(.horizontal, 6)
            }
            .padding(.top, 14)
            .padding(.bottom, 12)
        }
        .animation(.easeOut(duration: 1.6), value: scene)
        .frame(height: 208)
        // A hairline edge, the colour of a list's dividers.
        .homeCard(fill: Color.clear, edge: Color(uiColor: .separator), width: 1)
    }
}
