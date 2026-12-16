import RafeeqCore

/// The main days of the Islamic year, by Hijri month and day.
enum IslamicDay: CaseIterable {
    case newYear, ashura, rabiulAwwal, shabeBarat, ramadan, eidUlFitr, arafah, eidUlAdha

    var month: Int { switch self { case .newYear, .ashura: 1; case .rabiulAwwal: 3; case .shabeBarat: 8; case .ramadan: 9; case .eidUlFitr: 10; case .arafah, .eidUlAdha: 12 } }
    var day: Int { switch self { case .newYear, .eidUlFitr, .ramadan: 1; case .ashura, .eidUlAdha: 10; case .arafah: 9; case .rabiulAwwal: 12; case .shabeBarat: 14 } }
    var title: String {
        switch self {
        case .newYear: "islamicNewYear"
        case .ashura: "ashura"
        case .rabiulAwwal: "rabiulAwwal12"
        // The night falls on the evening of 14 Sha'ban, as Pakistan's calendars mark it.
        case .shabeBarat: "shabeBarat"
        case .ramadan: "ramadanBegins"
        case .eidUlFitr: "eidUlFitr"
        case .arafah: "dayOfArafah"
        case .eidUlAdha: "eidUlAdha"
        }
    }
    var icon: Glyph {
        switch self {
        case .newYear: .islamicCalendar
        case .ashura: .calendar
        case .ramadan, .shabeBarat: .nightlight
        case .rabiulAwwal: .muhammadSolid
        case .eidUlFitr, .eidUlAdha: .mosque
        case .arafah: .kaabaSolid
        }
    }
}

/// One of them in a given year, with the Gregorian day it falls on.
struct UpcomingDay: Identifiable {
    let kind: IslamicDay
    let month: HijriMonth
    let day: Int
    let date: LocalDate
    let daysLeft: Int
    var id: String { "\(month.year)-\(kind)" }
}

/// The main days of the coming year, soonest first: this Hijri year's still to come, then next year's.
func upcomingDays(today: HijriDate?, now: LocalDate, gregorian: (HijriMonth, Int) -> LocalDate?) -> [UpcomingDay] {
    guard let today else { return [] }
    let days = [today.year, today.year + 1].flatMap { year in
        IslamicDay.allCases.compactMap { kind -> UpcomingDay? in
            let month = HijriMonth(year: year, month: kind.month)
            guard let date = gregorian(month, kind.day) else { return nil }
            let left = date.epochDay - now.epochDay
            return left < 0 ? nil : UpcomingDay(kind: kind, month: month, day: kind.day, date: date, daysLeft: left)
        }
    }
    return Array(days.sorted { $0.date.epochDay < $1.date.epochDay }.prefix(IslamicDay.allCases.count))
}
