import Foundation
import RafeeqCore

/// A time of the day, in the order the day runs: Suhoor (in Ramadan), the five prayers with
/// sunrise, noon and sunset between them (each a short span), Iftar (in Ramadan) and Tahajjud.
/// Home's Today, Customize Today and Prayer Times list them; the Android app's DayTime.
enum DayTime: String, CaseIterable, Identifiable {
    case suhoor, fajr, sunrise, noon, dhuhr, asr, sunset, iftar, maghrib, isha, tahajjud

    var id: String { rawValue }

    var isPrayer: Bool { [.fajr, .dhuhr, .asr, .maghrib, .isha].contains(self) }

    /// The prayer this time is, or none.
    var prayer: Prayer {
        switch self {
        case .fajr: .fajr
        case .dhuhr: .dhuhr
        case .asr: .asr
        case .maghrib: .maghrib
        case .isha: .isha
        default: .none
        }
    }
    var ramadanOnly: Bool { self == .suhoor || self == .iftar }

    /// Its name's string key; Dhuhr is Jumma on a Friday.
    func labelKey(friday: Bool = false) -> String {
        switch self {
        case .suhoor: "homeSuhurEnd"
        case .fajr: "prayerFajr"
        case .sunrise: "prayerSunrise"
        case .noon: "homeNoon"
        case .dhuhr: friday ? "prayerJumma" : "prayerDhuhr"
        case .asr: "prayerAsr"
        case .sunset: "homeSunset"
        case .iftar: "iftar"
        case .maghrib: "prayerMaghrib"
        case .isha: "prayerIsha"
        case .tahajjud: "homeTahajjud"
        }
    }

    /// What it is, under its switch in Customize Today.
    var subtitleKey: String? {
        switch self {
        case .sunrise: "todaySunriseSubtitle"
        case .noon: "todayNoonSubtitle"
        case .sunset: "todaySunsetSubtitle"
        case .tahajjud: "todayTahajjudSubtitle"
        case .suhoor, .iftar: "todayRamadanSubtitle"
        default: nil
        }
    }

    var icon: Glyph {
        switch self {
        case .fajr, .sunrise, .sunset, .maghrib, .suhoor: .twilight
        case .noon, .dhuhr, .iftar: .sunny
        case .asr: .cloudy
        case .isha, .tahajjud: .nightlight
        }
    }

    /// Its reminder; every time has one.
    var notifKey: NotifKey {
        switch self {
        case .suhoor: .suhoor
        case .fajr: .fajr
        case .sunrise: .sunrise
        case .noon: .noon
        case .dhuhr: .dhuhr
        case .asr: .asr
        case .sunset: .sunset
        case .iftar: .iftar
        case .maghrib: .maghrib
        case .isha: .isha
        case .tahajjud: .tahajjud
        }
    }

    /// On Today unless turned off: the prayers (always), sunrise, and Suhoor and Iftar (in Ramadan).
    var onTodayByDefault: Bool { isPrayer || self == .sunrise || ramadanOnly }
}

/// One time of the day: when it starts, and for a span (sunrise, noon, sunset, Tahajjud) when it ends.
struct DayTimeEntry: Identifiable {
    let time: DayTime
    let start: LocalDateTime
    var end: LocalDateTime?
    var id: String { time.rawValue }
}

extension PrayerDay {
    /**
     * The day's times in order. Sunrise lasts 15 minutes, noon is the 10 before Dhuhr and sunset
     * the 15 before Maghrib; Tahajjud runs from its start to the next Fajr; Suhoor ends a minute
     * before Fajr and Iftar is at Maghrib, in Ramadan only.
     */
    func times(ramadan: Bool) -> [DayTimeEntry] {
        let t = today
        let sunrise = local(t.sunrise), dhuhr = local(t.dhuhr), maghrib = local(t.maghrib)
        var list: [DayTimeEntry] = []
        if ramadan { list.append(DayTimeEntry(time: .suhoor, start: local(t.fajr).plusMinutes(-1))) }
        list += [
            DayTimeEntry(time: .fajr, start: local(t.fajr)),
            DayTimeEntry(time: .sunrise, start: sunrise, end: sunrise.plusMinutes(15)),
            DayTimeEntry(time: .noon, start: dhuhr.plusMinutes(-10), end: dhuhr),
            DayTimeEntry(time: .dhuhr, start: dhuhr),
            DayTimeEntry(time: .asr, start: local(t.asr)),
            DayTimeEntry(time: .sunset, start: maghrib.plusMinutes(-15), end: maghrib),
        ]
        if ramadan { list.append(DayTimeEntry(time: .iftar, start: maghrib)) }
        list += [
            DayTimeEntry(time: .maghrib, start: maghrib),
            DayTimeEntry(time: .isha, start: local(t.isha)),
            DayTimeEntry(time: .tahajjud, start: tahajjudStart, end: local(tomorrow.fajr)),
        ]
        return list
    }
}

/// Whether [date] falls in Ramadan, by the Hijri calendar with the person's correction.
@MainActor func isRamadan(_ date: LocalDate) -> Bool {
    RafeeqCore.Settings.shared.hijriCorrection.hijri(date)?.month == 9
}

/// "07:15 – 07:30 AM": AM or PM once when both ends share it.
@MainActor func timeRange(_ start: LocalDateTime, _ end: LocalDateTime) -> String {
    let a = time(start), b = time(end)
    if let space = a.lastIndex(of: " "), let other = b.lastIndex(of: " "),
       a[a.index(after: space)...] == b[b.index(after: other)...] {
        return "\(a[..<space]) – \(b)"
    }
    return "\(a) – \(b)"
}

/// A day time as Today and Prayer Times show it: one time, or a span.
@MainActor func timeText(_ entry: DayTimeEntry) -> String {
    entry.end.map { timeRange(entry.start, $0) } ?? time(entry.start)
}
