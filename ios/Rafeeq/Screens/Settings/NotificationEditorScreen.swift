import RafeeqCore
import SwiftUI

/// One prayer's or time's reminder: on or off, its sound, and when it comes.
struct NotificationEditorScreen: View {
    let key: NotifKey
    @Environment(\.appLanguage) private var language
    @State private var sheet: SettingSheet?

    var body: some View {
        let settings = RafeeqCore.Settings.shared.notifications
        let urdu = language.rtl
        let on = settings.isEnabled(key)
        List {
            NotificationsOffSection()
            Section {
                SettingsToggleRow(title: tr("notificationEnabled"), icon: .symbol("bell.badge"), isOn: { settings.isEnabled(key) }) {
                    Reminders.shared.set(key, $0)
                }
            } footer: {
                Text(tr(on ? "notificationEnabledOn" : "notificationEnabledOff")).settingsFont(.footnote)
            }

            Section {
                if key.availableSounds.count > 1 {
                    NavigationLink(value: Route.notificationSound(key.stored)) {
                        SettingsRowLabel(title: soundTitle(urdu), icon: .symbol("speaker.wave.2"), value: tr(settings.sound(key).labelKey))
                    }
                } else {
                    // Sunrise, noon and sunset: the default sound, no choice.
                    SettingsRowLabel(title: soundTitle(urdu), icon: .symbol("speaker.wave.2"), value: tr(settings.sound(key).labelKey))
                }
                Button { sheet = .notificationTiming } label: {
                    SettingsRowLabel(title: timingTitle(urdu), icon: .symbol("clock"), value: timingLabel(settings.timing, urdu))
                }
            } footer: {
                if key.availableSounds.count <= 1 {
                    Text(tr("notifSunTimeNote")).settingsFont(.footnote)
                }
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .settingsPageTitle(tr(key.labelKey))
        .modifier(NotificationPermissionWatch())
        .sheet(item: $sheet) { SettingSheetView(sheet: $0) }
    }
}
