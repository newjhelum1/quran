import Foundation

/// The text key of [prayer]'s name; Dhuhr is Jumma on Fridays, as on the Android home screen.
public func prayerNameKey(_ prayer: Prayer, today: LocalDate) -> String {
    switch prayer {
    case .fajr: "prayerFajr"
    case .sunrise: "prayerSunrise"
    case .dhuhr: today.isFriday ? "prayerJumma" : "prayerDhuhr"
    case .asr: "prayerAsr"
    case .maghrib: "prayerMaghrib"
    case .isha: "prayerIsha"
    case .none: "prayerNone"
    }
}

/// "06:31 PM" or "18:31" in English digits. In Urdu the time is isolated left to
/// right so AM/PM stays after the digits.
public func formatTime(_ time: LocalDateTime?, _ format: TimeFormat, rtl: Bool) -> String {
    guard let time else { return "--:-- --" }
    let value: String
    if format == .twelveHour {
        let h = time.hour % 12 == 0 ? 12 : time.hour % 12
        value = String(format: "%02d:%02d %@", h, time.minute, time.hour < 12 ? "AM" : "PM")
    } else {
        value = String(format: "%02d:%02d", time.hour, time.minute)
    }
    return rtl ? "\u{2066}\(value)\u{2069}" : value
}

/// "HH:MM:SS", never negative.
public func formatCountdown(millis: Int?) -> String {
    guard let millis else { return "--:--:--" }
    let seconds = max(millis, 0) / 1000
    return String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
}

/// The home screen's view of the day: the prayer just passed, the next one, how
/// far along between them, and when Tahajjud starts (the Android app's PrayerDay).
public struct PrayerDay: Sendable {
    public let yesterday: PrayerTimes
    public let today: PrayerTimes
    public let tomorrow: PrayerTimes
    let zone: TimeZone

    public init(yesterday: PrayerTimes, today: PrayerTimes, tomorrow: PrayerTimes, zone: TimeZone = .current) {
        self.yesterday = yesterday
        self.today = today
        self.tomorrow = tomorrow
        self.zone = zone
    }

    public static func of(
        _ location: UserLocation, _ date: LocalDate, _ method: PrayerCalcMethod, _ asr: AsrMethod, _ highLatitude: HighLatitude,
        zone: TimeZone = .current
    ) -> PrayerDay {
        PrayerDay(
            yesterday: prayerTimes(location, date.minusDays(1), method, asr, highLatitude, zone: zone),
            today: prayerTimes(location, date, method, asr, highLatitude, zone: zone),
            tomorrow: prayerTimes(location, date.plusDays(1), method, asr, highLatitude, zone: zone),
            zone: zone
        )
    }

    /// A prayer time on the local clock.
    public func local(_ millis: Int) -> LocalDateTime { LocalDateTime(epochMillis: millis, zone: zone) }

    public typealias Timed = (prayer: Prayer, time: LocalDateTime)

    public func previousAndNext(_ now: LocalDateTime) -> (previous: Timed, next: Timed) {
        let prayers: [Timed] = [
            (.fajr, local(today.fajr)),
            (.dhuhr, local(today.dhuhr)),
            (.asr, local(today.asr)),
            (.maghrib, local(today.maghrib)),
            (.isha, local(today.isha)),
        ]
        var previous: Timed = (.isha, local(yesterday.isha))
        var next = prayers[0]
        for prayer in prayers {
            if !(prayer.time > now) {
                previous = prayer
            } else {
                next = prayer
                break
            }
        }
        if !(now < local(today.isha)) {
            previous = (.isha, local(today.isha))
            next = (.fajr, local(tomorrow.fajr))
        }
        return (previous, next)
    }

    public func progress(_ now: LocalDateTime) -> Double {
        let (previous, next) = previousAndNext(now)
        let interval = previous.time.millis(until: next.time)
        let elapsed = previous.time.millis(until: now)
        return interval <= 0 ? 0 : min(max(Double(elapsed) / Double(interval), 0), 1)
    }

    /// Two thirds of the way from Maghrib to tomorrow's Fajr.
    public var tahajjudStart: LocalDateTime {
        let night = tomorrow.fajr - today.maghrib
        return local(today.maghrib + Int((Double(night) * 2 / 3.0 + 0.5).rounded(.down)))
    }
}
