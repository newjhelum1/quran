import SwiftUI

/// The month's days in weeks, Monday first.
struct CalendarDayGrid: View {
    /// 1 is Monday.
    let firstWeekday: Int
    let days: Int
    let gregorianDay: (Int) -> Int
    let isToday: (Int) -> Bool
    let isSelected: (Int) -> Bool
    let select: (Int) -> Void

    var body: some View {
        let offset = firstWeekday - 1
        let rows = (offset + days + 6) / 7
        VStack(spacing: 4) {
            ForEach(0..<rows, id: \.self) { r in
                HStack(spacing: 2) {
                    ForEach(0..<7, id: \.self) { c in
                        let day = r * 7 + c - offset + 1
                        Group {
                            if (1...days).contains(day) {
                                CalendarDayCell(day: day, gregorian: gregorianDay(day), today: isToday(day), selected: isSelected(day)) { select(day) }
                            } else {
                                Color.clear
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                    }
                }
            }
        }
    }
}
