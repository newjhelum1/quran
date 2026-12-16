import RafeeqCore
import SwiftUI

/// The list of Prayer Times: the day and the times (the settings that make them are in the menu at the top).
struct PrayerTimesList: View {
    let location: UserLocation
    @Environment(Navigator.self) private var nav
    @Environment(\.appLanguage) private var language

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        let date = LocalDate.today()
        let day = PrayerDay.of(location, date, settings.calcMethod, settings.asrMethod, settings.highLatitude)
        let t = day.today
        let entries = day.times(ramadan: isRamadan(date))
        let hijri = settings.hijriCorrection.hijri(date)
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(hijriLong(hijri))
                        .settingsFont(.title3)
                        .bold()
                    Text(gregorianLong(date, language))
                        .settingsFont(.subheadline)
                        .foregroundStyle(Color.secondary)
                }
                .padding(.vertical, 4)
                Button(action: LocationSheet.shared.show) {
                    SettingsRowLabel(title: tr("location"), icon: .symbol("location"), value: location.city.flatMap { $0.isEmpty ? nil : $0 } ?? location.country)
                }
            }
            Section {
                ForEach(entries) { entry in
                    PrayerTimeRow(icon: entry.time.icon, name: tr(entry.time.labelKey(friday: date.isFriday)), time: timeText(entry),
                                  bell: settings.notifications.isEnabled(entry.time.notifKey)) {
                        nav.push(.notificationEditor(entry.time.notifKey.stored))
                    }
                }
                // Eid prayer, half an hour after sunrise, from the last days of Ramadan to 1 Shawwal.
                if let hijri, (hijri.month == 9 && hijri.day >= 29) || (hijri.month == 10 && hijri.day == 1) {
                    PrayerTimeRow(icon: DayTime.sunrise.icon, name: tr("eidPrayer"), time: time(day.local(t.sunrise).plusMinutes(30)),
                                  bell: settings.notifications.isEnabled(.eid)) {
                        nav.push(.notificationEditor(NotifKey.eid.stored))
                    }
                }
            } header: {
                SettingsSectionHeader(title: tr("insightsToday"))
            } footer: {
                Text(tr("prayerTimesFooter")).settingsFont(.footnote)
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(.compact)
        .contentMargins(.horizontal, 12, for: .scrollContent)
    }
}
