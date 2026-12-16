import RafeeqCore
import SwiftUI

/// The chosen day: its Hijri and Gregorian dates, and the main day of the year it is, if one.
struct CalendarDaySection: View {
    let day: DayKey
    let date: LocalDate?
    @Environment(\.appLanguage) private var language
    @Environment(\.palette) private var p

    var body: some View {
        let special = IslamicDay.allCases.first { $0.month == day.month && $0.day == day.day }
        Section {
            if let special {
                Label {
                    Text(tr(special.title)).bold()
                } icon: {
                    Icon(special.icon, p.accent, 20)
                }
                .settingsFont(.body)
            }
            LabeledContent(tr("calendarHijri"), value: "\(localNumber(day.day)) \(hijriMonth(day.month)) \(localNumber(day.year))")
                .settingsFont(.body)
            if let date {
                LabeledContent(tr("calendarGregorian"), value: gregorianLong(date, language))
                    .settingsFont(.body)
            }
        }
    }
}
