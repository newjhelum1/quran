import RafeeqCore
import SwiftUI

/// The day's prayers as Home's main card: the time left until the next prayer, the dates and
/// the place, and the sun's path; a tap opens Prayer Times, a long press also offers the Hijri
/// correction and the location.
struct HomePrayerSection: View {
    let day: PrayerDay
    let now: LocalDateTime
    /// Whether the countdown rolls to this second: not when the clock catches up after a rest.
    let rolls: Bool
    let correctHijri: () -> Void
    @Environment(Navigator.self) private var nav
    @Environment(\.appLanguage) private var language

    private static let six: [DayTime] = [.fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha]

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        let date = now.date
        let location = settings.location
        // Fajr, sunrise and the other four, each in its place all day: the one in its time is
        // lit until the next comes, Isha's until the next Fajr.
        let all = day.times(ramadan: false)
        let at = Self.six.map { kind in all.first { $0.time == kind }?.start ?? now }
        let current = at.lastIndex { $0 <= now } ?? Self.six.count - 1
        let next = at.firstIndex { $0 > now }
        let nextAt = next.map { at[$0] } ?? day.local(day.tomorrow.fajr)
        let nextKind = next.map { Self.six[$0] } ?? .fajr
        Section {
            Button(action: openPrayerTimes) {
                PrayerDayCard(
                    nextPrayer: tr(nextKind.labelKey(friday: date.isFriday)),
                    countdown: formatCountdown(millis: now.millis(until: nextAt)),
                    rolls: rolls,
                    prayers: Self.six.indices.map { i in
                        TimelineItem(label: tr(Self.six[i].labelKey(friday: date.isFriday)), time: time(at[i]), active: i == current)
                    },
                    position: dayPosition(at),
                    scene: PrayerScene.at(now, day),
                    intro: true,
                    hijri: hijriLong(settings.hijriCorrection.hijri(date)),
                    date: gregorianLong(date, language),
                    place: location?.city ?? location?.country ?? tr("locationNotSet")
                )
            }
            .buttonStyle(HomePress(scale: 0.98))
            .contextMenu {
                Button(tr("prayerTimes"), systemImage: "clock", action: openPrayerTimes)
                Button(tr("hijriCorrection"), systemImage: "calendar", action: correctHijri)
                Button(tr("location"), systemImage: "location", action: LocationSheet.shared.show)
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    private func openPrayerTimes() { nav.push(.prayerTimes) }

    /// Where now sits on the day's line of [times] (Fajr, sunrise, Dhuhr, Asr, Maghrib, Isha):
    /// 0 at Fajr, in between by time, and at Isha from Isha until the next Fajr.
    private func dayPosition(_ times: [LocalDateTime]) -> Double {
        guard let first = times.first, let last = times.last, now >= first, now < last else { return Double(max(times.count - 1, 0)) }
        for i in 0..<(times.count - 1) where now < times[i + 1] {
            let span = Double(times[i].millis(until: times[i + 1]))
            return Double(i) + (span > 0 ? Double(times[i].millis(until: now)) / span : 0)
        }
        return Double(times.count - 1)
    }
}
