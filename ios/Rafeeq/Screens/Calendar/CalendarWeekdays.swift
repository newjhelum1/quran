import SwiftUI

/// The weekdays' short names, Monday first, in the app's language.
struct CalendarWeekdays: View {
    @Environment(\.appLanguage) private var language

    var body: some View {
        var calendar = Calendar(identifier: .gregorian)
        let locale = Locale(identifier: language.code)
        calendar.locale = locale
        let symbols = calendar.shortWeekdaySymbols
        // Foundation starts on Sunday; the calendar starts on Monday.
        let monday = Array(symbols[1...] + symbols[..<1])
        return HStack(spacing: 0) {
            ForEach(monday.indices, id: \.self) { i in
                Text(monday[i].uppercased(with: locale))
                    .settingsFont(.caption2)
                    .bold()
                    .foregroundStyle(Color.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}
