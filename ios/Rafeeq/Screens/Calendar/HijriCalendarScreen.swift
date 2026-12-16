import RafeeqCore
import SwiftUI

/// The Hijri calendar as a native iOS page: a month at a time on a card (each day with its
/// Gregorian date, Monday first; the chevrons or a sideways swipe turn the months), the chosen
/// day's dates under it, and the main days of the coming year, a tap on one turning the
/// calendar to it. Today and the Hijri correction sit in the system bar.
struct HijriCalendarScreen: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var shown: HijriMonth?
    @State private var selected: DayKey?
    @State private var forward = true
    /// The Hijri correction, as in Settings.
    @State private var correcting: SettingSheet?

    var body: some View {
        let correction = RafeeqCore.Settings.shared.hijriCorrection
        let today = correction.hijri(LocalDate.today())
        let todayMonth = today.map { HijriMonth(year: $0.year, month: $0.month) } ?? HijriMonth(year: 1448, month: 1)
        let todayKey = today.map { DayKey(year: $0.year, month: $0.month, day: $0.day) }
        let month = shown ?? todayMonth
        let chosen = selected ?? todayKey
        // The corrected Hijri day falls on a different Gregorian day than the table says.
        let gregorian = { (m: HijriMonth, day: Int) -> LocalDate? in
            HijriDate.toGregorian(m.year, m.month, day)?.minusDays(correction.days)
        }
        let upcoming = upcomingDays(today: today, now: LocalDate.today()) { gregorian($0, $1) }
        ScrollViewReader { scroll in
            List {
                Section {
                    CalendarMonthCard(
                        month: month,
                        forward: forward,
                        gregorian: { gregorian(month, $0) },
                        isToday: { DayKey(year: month.year, month: month.month, day: $0) == todayKey },
                        isSelected: { DayKey(year: month.year, month: month.month, day: $0) == chosen },
                        select: { selected = DayKey(year: month.year, month: month.month, day: $0) },
                        step: { step($0, from: month) }
                    )
                    .id("top")
                }
                if let chosen {
                    CalendarDaySection(day: chosen, date: gregorian(HijriMonth(year: chosen.year, month: chosen.month), chosen.day))
                }
                if !upcoming.isEmpty {
                    Section {
                        ForEach(upcoming) { day in
                            CalendarUpcomingRow(day: day, soonest: day.id == upcoming.first?.id) {
                                forward = day.month.index > month.index
                                withAnimation(still ? nil : .smooth(duration: 0.3)) {
                                    shown = day.month
                                    selected = DayKey(year: day.month.year, month: day.month.month, day: day.day)
                                }
                                withAnimation(.smooth(duration: 0.4)) { scroll.scrollTo("top", anchor: .top) }
                            }
                        }
                    } header: {
                        SettingsSectionHeader(title: tr("calendarUpcoming"))
                    }
                }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(.compact)
            .contentMargins(.horizontal, 12, for: .scrollContent)
        }
        .settingsPageTitle(tr("hijriCalendarTitle"))
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if month != todayMonth || selected != nil && selected != todayKey {
                    Button(tr("homeToday")) {
                        forward = todayMonth.index > month.index
                        withAnimation(still ? nil : .smooth(duration: 0.3)) {
                            shown = todayMonth
                            selected = todayKey
                        }
                    }
                }
                // The Hijri correction, here as well as in Settings: the calendar moves with it.
                Button(tr("hijriCorrection"), systemImage: "slider.horizontal.3") { correcting = .hijriCorrection }
            }
        }
        .sheet(item: $correcting) { SettingSheetView(sheet: $0) }
        // Each visit opens on this month, not the one looked at last time.
        .onAppear {
            shown = nil
            selected = nil
        }
    }

    private func step(_ n: Int, from month: HijriMonth) {
        forward = n > 0
        withAnimation(still ? nil : .smooth(duration: 0.3)) { shown = month.plus(n) }
    }
}
