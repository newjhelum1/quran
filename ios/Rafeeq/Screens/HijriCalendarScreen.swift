import RafeeqCore
import SwiftUI

/// A Hijri month, counted from year 0 so months compare and step simply.
private struct HijriMonth: Hashable {
    let year: Int
    let month: Int

    var index: Int { year * 12 + (month - 1) }

    func plus(_ n: Int) -> HijriMonth {
        let i = index + n
        return HijriMonth(year: i / 12, month: i % 12 + 1)
    }
}

private struct DayKey: Hashable {
    let year, month, day: Int
}

/// The Hijri calendar: a month at a time, each day with its Gregorian date, Monday first.
struct HijriCalendarScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.layoutDirection) private var direction
    @Environment(\.accessibilityReduceMotion) private var still

    @State private var shown: HijriMonth?
    @State private var selected: DayKey?
    @State private var forward = true

    var body: some View {
        let correction = RafeeqCore.Settings.shared.hijriCorrection
        let today = correction.hijri(LocalDate.today())
        let todayMonth = today.map { HijriMonth(year: $0.year, month: $0.month) } ?? HijriMonth(year: 1448, month: 1)
        let todayKey = today.map { DayKey(year: $0.year, month: $0.month, day: $0.day) }
        let month = shown ?? todayMonth
        let rtl = direction == .rightToLeft
        // The corrected Hijri day falls on a different Gregorian day than the table says.
        let gregorian = { (m: HijriMonth, day: Int) -> LocalDate? in
            HijriDate.toGregorian(m.year, m.month, day)?.minusDays(correction.days)
        }
        let step = { (n: Int) in
            forward = n > 0
            withAnimation(still ? nil : .easeOut(duration: 0.28)) { shown = month.plus(n) }
        }

        VStack(spacing: 0) {
            AppBar(tr("hijriCalendarTitle"), onBack: { nav.pop() })
            ScrollView {
                VStack(spacing: 12) {
                    MonthHeader(
                        month: month, first: gregorian(month, 1), isCurrent: month == todayMonth,
                        previous: { step(-1) }, next: { step(1) },
                        today: {
                            forward = todayMonth.index > month.index
                            withAnimation(.easeOut(duration: 0.28)) {
                                shown = todayMonth
                                selected = todayKey
                            }
                        }
                    )
                    VStack(spacing: 8) {
                        WeekDays()
                        DayGrid(
                            firstWeekday: gregorian(month, 1)?.dayOfWeek ?? 1,
                            days: HijriDate.daysInMonth(month.year, month.month) ?? 30,
                            gregorianDay: { gregorian(month, $0)?.day ?? 0 },
                            isToday: { DayKey(year: month.year, month: month.month, day: $0) == todayKey },
                            isSelected: { DayKey(year: month.year, month: month.month, day: $0) == (selected ?? todayKey) },
                            select: { selected = DayKey(year: month.year, month: month.month, day: $0) }
                        )
                        .id(month)
                        .transition(still ? .opacity : .asymmetric(
                            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
                            removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)
                        ))
                    }
                    .padding(.horizontal, 8)
                    .padding(.top, 14)
                    .padding(.bottom, 8)
                    .clipped()
                    .background(p.card, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.divider, lineWidth: 1))
                    // Swipe for the next or previous month; the next one lies the way the language reads.
                    .gesture(DragGesture(minimumDistance: 20).onEnded { value in
                        let dx = value.translation.width
                        if abs(dx) > 64 { step((rtl ? dx > 0 : dx < 0) ? 1 : -1) }
                    })
                }
                .padding(12)
                .padding(.bottom, screenBottomPadding)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
        }
        .background(p.background)
    }
}

private struct MonthHeader: View {
    let month: HijriMonth
    let first: LocalDate?
    let isCurrent: Bool
    let previous: () -> Void
    let next: () -> Void
    let today: () -> Void

    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let gregorian: String = first.map { d in
            let calendar = Calendar(identifier: .gregorian)
            let date = calendar.date(from: DateComponents(year: d.year, month: d.month, day: d.day)) ?? Date()
            return date.formatted(Date.FormatStyle(locale: Locale(identifier: language.code), calendar: calendar).month(.wide).year())
        } ?? ""
        HStack(spacing: 8) {
            // Chevrons are mirrored with the layout in Urdu.
            StepButton(icon: .chevronLeft, action: previous)
            VStack(spacing: 2) {
                Txt("\(hijriMonth(month.month)) \(localNumber(month.year))", 18, p.title, .bold, lines: 1, align: .center)
                Txt(gregorian, 13, p.subtitle, .medium, lines: 1, align: .center)
                if !isCurrent {
                    Txt(tr("homeToday"), 13, p.selectedTitle, .semibold)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 4)
                        .background(p.selectedCard, in: Capsule())
                        .pressable(scale: 0.92, today)
                        .padding(.top, 6)
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isCurrent)
            StepButton(icon: .chevronRight, action: next)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(p.card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.divider, lineWidth: 1))
    }
}

private struct StepButton: View {
    let icon: Glyph
    let action: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        Icon(icon, p.title, 24)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .frame(width: 40, height: 40)
            .background(p.background, in: Circle())
            .pressable(scale: 0.88, action)
    }
}

/// MON to SUN, in the app's language.
private struct WeekDays: View {
    @Environment(\.palette) private var p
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
                Txt(monday[i].uppercased(with: locale), 12, p.subtitle, .bold, lines: 1, align: .center).frame(maxWidth: .infinity)
            }
        }
    }
}

private struct DayGrid: View {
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
                HStack(spacing: 4) {
                    ForEach(0..<7, id: \.self) { c in
                        let day = r * 7 + c - offset + 1
                        Group {
                            if (1...days).contains(day) {
                                DayCell(day: day, gregorian: gregorianDay(day), today: isToday(day), selected: isSelected(day)) { select(day) }
                            } else {
                                Color.clear
                            }
                        }
                        .aspectRatio(0.85, contentMode: .fit)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(.horizontal, 2)
    }
}

/// A day: the Hijri date over the Gregorian one. Choosing it pops it into the accent colour.
private struct DayCell: View {
    let day: Int
    let gregorian: Int
    let today: Bool
    let selected: Bool
    let action: () -> Void

    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var pop: CGFloat = 1

    var body: some View {
        let fill = selected ? p.accent : (today ? p.accent.opacity(0.1) : p.background)
        VStack(spacing: 2) {
            Txt(localNumber(day), 14, selected ? p.background : p.title, .bold, family: .sans)
            Txt(String(gregorian), 12, selected ? p.background.opacity(0.82) : p.subtitle, family: .sans)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(fill, in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(today && !selected ? p.accent : p.divider, lineWidth: today && !selected ? 1.5 : 1)
        )
        .animation(.easeInOut(duration: 0.18), value: selected)
        .scaleEffect(pop)
        .pressable(scale: 0.94, action)
        .onChange(of: selected) { _, now in
            guard now, !still else { return }
            pop = 0.86
            withAnimation(.spring(response: 0.25, dampingFraction: 0.45)) { pop = 1 }
        }
    }
}
