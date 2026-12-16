import RafeeqCore
import SwiftUI

/// Today's times as an iOS list: the times chosen in Customize Today (the prayers always),
/// Suhoor and Iftar in Ramadan, every row alike. A tap opens Prayer Times.
struct TodaySection: View {
    let day: PrayerDay
    let now: LocalDateTime
    @Environment(Navigator.self) private var nav

    var body: some View {
        let date = now.date
        let layout = HomeLayout.shared
        let times = day.times(ramadan: isRamadan(date)).filter { layout.showsOnToday($0.time) }
        let rows = times.map { entry in
            TodayRow(id: entry.time.rawValue, icon: entry.time.icon, label: tr(entry.time.labelKey(friday: date.isFriday)),
                     time: timeText(entry))
        }
        Section {
            ForEach(rows) { row in
                Button(action: openPrayerTimes) {
                    TodayTimeRow(row: row)
                }
                .contextMenu {
                    Button(tr("todayMenuEdit"), systemImage: "slider.horizontal.3", action: customize)
                    Button(tr("todayMenuOpen"), systemImage: "clock", action: openPrayerTimes)
                }
            }
        } header: {
            HomeSectionHeader(title: tr("homeToday"), edit: customize)
        }
    }

    private func openPrayerTimes() { nav.push(.prayerTimes) }
    private func customize() { nav.push(.customizeToday) }
}
