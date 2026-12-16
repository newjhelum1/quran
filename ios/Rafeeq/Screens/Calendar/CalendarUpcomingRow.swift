import RafeeqCore
import SwiftUI

/// A coming day: its icon and name, its Hijri and Gregorian dates, and how soon (the soonest
/// in the app's colour). A tap turns the calendar to it.
struct CalendarUpcomingRow: View {
    let day: UpcomingDay
    let soonest: Bool
    let action: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let soon = switch day.daysLeft {
        case 0: tr("homeToday")
        case 1: tr("calendarTomorrow")
        default: tr("calendarInDays", localNumber(day.daysLeft))
        }
        let calendar = Calendar(identifier: .gregorian)
        let date = calendar.date(from: DateComponents(year: day.date.year, month: day.date.month, day: day.date.day)) ?? Date()
        let gregorian = date.formatted(Date.FormatStyle(locale: Locale(identifier: language.code), calendar: calendar).weekday(.abbreviated).day().month(.abbreviated).year())
        Button(action: action) {
            HStack(spacing: 12) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tr(day.kind.title))
                            .settingsFont(.body)
                            .foregroundStyle(Color.primary)
                        Text("\(localNumber(day.day)) \(hijriMonth(day.month.month)) \(localNumber(day.month.year)) · \(gregorian)")
                            .settingsFont(.footnote)
                            .foregroundStyle(Color.secondary)
                    }
                } icon: {
                    Icon(day.kind.icon, p.accent, 20)
                }
                Spacer(minLength: 8)
                Text(soon)
                    .settingsFont(.caption)
                    .bold()
                    .foregroundStyle(soonest ? Color.white : p.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(soonest ? p.accent : p.accent.opacity(0.12), in: Capsule())
            }
            .lineLimit(1)
            .contentShape(.rect)
        }
    }
}
