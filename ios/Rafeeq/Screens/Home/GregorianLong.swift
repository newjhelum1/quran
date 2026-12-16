import RafeeqCore
import SwiftUI

/// "Friday, 11 December 2026", in the app's language.
@MainActor func gregorianLong(_ date: LocalDate, _ language: AppLanguage) -> String {
    let calendar = Calendar(identifier: .gregorian)
    let day = calendar.date(from: DateComponents(year: date.year, month: date.month, day: date.day)) ?? Date()
    let style = Date.FormatStyle(locale: Locale(identifier: language.code), calendar: calendar)
    return "\(day.formatted(style.weekday(.wide))), \(localNumber(date.day)) \(day.formatted(style.month(.wide))) \(localNumber(date.year))"
}
