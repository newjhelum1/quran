import RafeeqCore
import SwiftUI

/// A month on the calendar's card: its Hijri name and the Gregorian months it spans, the
/// chevrons that turn it, the weekdays and the days. A sideways swipe turns it too, the next
/// month lying the way the language reads.
struct CalendarMonthCard: View {
    let month: HijriMonth
    let forward: Bool
    let gregorian: (Int) -> LocalDate?
    let isToday: (Int) -> Bool
    let isSelected: (Int) -> Bool
    let select: (Int) -> Void
    let step: (Int) -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @Environment(\.layoutDirection) private var direction
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let days = HijriDate.daysInMonth(month.year, month.month) ?? 30
        VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(hijriMonth(month.month)) \(localNumber(month.year))")
                        .settingsFont(.title3)
                        .bold()
                        .contentTransition(.opacity)
                    Text(span(gregorian(1), gregorian(days)))
                        .settingsFont(.subheadline)
                        .foregroundStyle(Color.secondary)
                }
                Spacer()
                HStack(spacing: 4) {
                    Button(tr("previous"), systemImage: "chevron.backward") { step(-1) }
                    Button(tr("next"), systemImage: "chevron.forward") { step(1) }
                }
                .labelStyle(.iconOnly)
                .font(.title3.weight(.semibold))
                .buttonStyle(.borderless)
                .tint(p.accent)
                .frame(minHeight: 44)
            }
            CalendarWeekdays()
            CalendarDayGrid(
                firstWeekday: gregorian(1)?.dayOfWeek ?? 1,
                days: days,
                gregorianDay: { gregorian($0)?.day ?? 0 },
                isToday: isToday,
                isSelected: isSelected,
                select: select
            )
            .id(month)
            .transition(still ? .opacity : .asymmetric(
                insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
                removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)
            ))
        }
        .padding(.vertical, 8)
        .clipped()
        .contentShape(.rect)
        .gesture(DragGesture(minimumDistance: 20).onEnded { value in
            let dx = value.translation.width
            if abs(dx) > 64 { step((direction == .rightToLeft ? dx > 0 : dx < 0) ? 1 : -1) }
        })
        .haptic(.selection, trigger: month)
    }

    /// "December 2026 – January 2027", or one month when the Hijri month sits in one.
    private func span(_ first: LocalDate?, _ last: LocalDate?) -> String {
        guard let first, let last else { return "" }
        let calendar = Calendar(identifier: .gregorian)
        let style = Date.FormatStyle(locale: Locale(identifier: language.code), calendar: calendar).month(.wide).year()
        func text(_ d: LocalDate) -> String {
            (calendar.date(from: DateComponents(year: d.year, month: d.month, day: d.day)) ?? .now).formatted(style)
        }
        let a = text(first), b = text(last)
        return a == b ? a : "\(a) – \(b)"
    }
}
