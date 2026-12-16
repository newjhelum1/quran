import RafeeqCore
import SwiftUI

/// Settings › Notifications: every reminder at once, when they come, the daily ayah, then
/// each prayer and time of the day, which opens its own page.
struct NotificationSettingsScreen: View {
    @Environment(\.appLanguage) private var language
    @State private var sheet: SettingSheet?
    /// Asks before turning every reminder off at once.
    @State private var confirmOff = false

    var body: some View {
        let settings = RafeeqCore.Settings.shared.notifications
        let urdu = language.rtl
        List {
            NotificationsOffSection()
            Section {
                // Every reminder at once; turning them all off asks first.
                SettingsToggleRow(title: tr("notifAll"), subtitle: tr("notifAllSubtitle"), icon: .symbol("bell.badge"), isOn: {
                    NotifKey.allCases.allSatisfy(settings.isEnabled)
                }) { on in
                    if on {
                        for key in NotifKey.allCases where !settings.isEnabled(key) { Reminders.shared.set(key, true) }
                    } else {
                        confirmOff = true
                    }
                }
                Button { sheet = .notificationTiming } label: {
                    SettingsRowLabel(title: timingTitle(urdu), icon: .symbol("clock"), value: timingLabel(settings.timing, urdu))
                }
                SettingsToggleRow(title: tr("dailyAyah"), subtitle: tr("dailyAyahNotificationSubtitle"), icon: .symbol("book"), isOn: { DailyAyah.shared.notify }) {
                    DailyAyah.shared.setNotify($0)
                }
                #if DEBUG
                // Debug builds: hear the azan as a reminder without waiting for a prayer.
                Button {
                    Task {
                        await Reminders.shared.scheduleTest(seconds: 10)
                        Toast.show("Azan in 10 seconds")
                    }
                } label: {
                    SettingsRowLabel(title: tr("testNotification"), icon: .symbol("speaker.wave.2"), value: "Debug")
                }
                #endif
            }

            Section {
                ForEach(NotifKey.dayOrder, id: \.self) { key in
                    NavigationLink(value: Route.notificationEditor(key.stored)) {
                        SettingsRowLabel(title: tr(key.labelKey), icon: .symbol("bell"), value: tr(settings.isEnabled(key) ? "stateOn" : "stateOff"))
                    }
                }
            } header: {
                SettingsSectionHeader(title: tr("notifTimesTitle"))
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .settingsPageTitle(tr("notification"))
        .confirmationDialog(tr("notifAllOffTitle"), isPresented: $confirmOff, titleVisibility: .visible) {
            Button(tr("notifAllOffConfirm"), role: .destructive) {
                for key in NotifKey.allCases where settings.isEnabled(key) { Reminders.shared.set(key, false) }
            }
            Button(tr("cancel"), role: .cancel) {}
        } message: {
            Text(tr("notifAllOffBody"))
        }
        .modifier(NotificationPermissionWatch())
        .sheet(item: $sheet) { SettingSheetView(sheet: $0) }
    }
}
