import RafeeqCore
import SwiftUI

/// Today's prayer times and the countdown's dates, worked out once a day rather than every second.
@MainActor
final class HomeCache {
    private var dayKey: String?
    private var cachedDay: PrayerDay?
    private var occasionsKey: String?
    private var cachedOccasions: [Countdown.Occasion] = []

    private func key(_ location: UserLocation?, _ date: LocalDate, _ s: RafeeqCore.Settings) -> String {
        "\(String(describing: location))|\(date)|\(s.calcMethod)|\(s.asrMethod)|\(s.highLatitude)"
    }

    func day(_ location: UserLocation?, _ date: LocalDate, _ s: RafeeqCore.Settings) -> PrayerDay? {
        let k = key(location, date, s)
        if k != dayKey {
            dayKey = k
            cachedDay = location.map { PrayerDay.of($0, date, s.calcMethod, s.asrMethod, s.highLatitude) }
        }
        return cachedDay
    }

    func occasions(_ location: UserLocation?, _ date: LocalDate, _ s: RafeeqCore.Settings, _ config: String) -> [Countdown.Occasion] {
        let k = key(location, date, s) + "|\(s.hijriCorrection)|\(config)"
        if k != occasionsKey {
            occasionsKey = k
            cachedOccasions = Countdown.occasions(today: date, correction: s.hijriCorrection, config: config) { d in
                guard let location else { return d.atTime(18, 0) }
                let day = PrayerDay.of(location, d, s.calcMethod, s.asrMethod, s.highLatitude)
                return day.local(day.today.maghrib)
            }
        }
        return cachedOccasions
    }
}
