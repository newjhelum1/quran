import RafeeqCore
import SwiftUI

private func soundTitle(_ urdu: Bool) -> String { urdu ? "آواز" : "Sound" }
private func timingTitle(_ urdu: Bool) -> String { urdu ? "اطلاع کا وقت" : "Notification Time" }
private func timingLabel(_ timing: NotificationTiming, _ urdu: Bool) -> String {
    if timing.minutesEarlier == 0 { return urdu ? "وقت پر" : "On time" }
    return "\(timing.minutesEarlier) \(urdu ? "منٹ پہلے" : "minutes earlier")"
}

/// Shown when notifications are off for Rafeeq in the iPhone's settings; tapping opens them.
private struct DisabledBanner: View {
    @Environment(\.palette) private var p
    @State private var reminders = Reminders.shared

    var body: some View {
        if reminders.allowed == false {
            HStack(spacing: 12) {
                Icon(.notifications, p.selectedTitle, 22)
                Txt(tr("notificationsDisabledBanner"), 14, p.selectedTitle, .semibold)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
            .background(p.selectedCard, in: RoundedRectangle(cornerRadius: 12))
            .pressable { reminders.openSettings() }
        }
    }
}

/// Watches for a return from the iPhone's settings, where notifications may have been allowed.
private struct PermissionWatch: ViewModifier {
    @Environment(\.scenePhase) private var phase

    func body(content: Content) -> some View {
        content
            .task { await Reminders.shared.refreshPermission() }
            .onChange(of: phase) {
                if phase == .active { Task { await Reminders.shared.schedule() } }
            }
    }
}

struct NotificationSettingsScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let settings = RafeeqCore.Settings.shared.notifications
        let all = NotifKey.allCases.allSatisfy(settings.isEnabled)
        let urdu = language.rtl
        PushedScreen(title: tr("notification")) {
            DisabledBanner()
            SettingsCard(icon: .notificationsActive, title: tr("notificationEnabled"), subtitle: tr("notificationPermissionDescription"), toggle: all) {
                for key in NotifKey.allCases where settings.isEnabled(key) == all { Reminders.shared.set(key, !all) }
            }
            SettingsCard(icon: .schedule, title: timingTitle(urdu), subtitle: timingLabel(settings.timing, urdu)) { nav.push(.notificationTiming) }
            #if DEBUG
            // Debug builds: hear the azan as a reminder without waiting for a prayer.
            SettingsCard(icon: .volumeUp, title: tr("testNotification"), subtitle: "Debug · an azan reminder in 10 seconds") {
                Task {
                    await Reminders.shared.scheduleTest(seconds: 10)
                    Toast.show("Azan in 10 seconds")
                }
            }
            #endif
            Txt(tr("prayerAndFastingReminders"), 15, p.title, .semibold)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 8)
            ForEach(NotifKey.allCases, id: \.self) { key in
                HStack(spacing: 12) {
                    Icon(.notifications, p.accent, 23)
                    Txt(tr(key.labelKey), 15, p.title, .semibold).frame(maxWidth: .infinity, alignment: .leading)
                    AppSwitch(on: settings.isEnabled(key)) { Reminders.shared.set(key, !settings.isEnabled(key)) }
                }
                .padding(.leading, 14)
                .padding(.trailing, 8)
                .padding(.vertical, 12)
                .background(p.card, in: RoundedRectangle(cornerRadius: 12))
                .pressable { nav.push(.notificationEditor(key.stored)) }
            }
        }
        .modifier(PermissionWatch())
    }
}

struct NotificationEditorScreen: View {
    let key: NotifKey
    @Environment(Navigator.self) private var nav
    @Environment(\.appLanguage) private var language

    var body: some View {
        let settings = RafeeqCore.Settings.shared.notifications
        let urdu = language.rtl
        let on = settings.isEnabled(key)
        PushedScreen(title: tr(key.labelKey)) {
            DisabledBanner()
            SettingsCard(icon: .notificationsActive, title: tr("notificationEnabled"), subtitle: tr(on ? "notificationEnabledOn" : "notificationEnabledOff"), toggle: on) {
                Reminders.shared.set(key, !on)
            }
            SettingsCard(icon: .volumeUp, title: soundTitle(urdu), subtitle: tr(settings.sound(key).labelKey)) { nav.push(.notificationSound(key.stored)) }
            SettingsCard(icon: .schedule, title: timingTitle(urdu), subtitle: timingLabel(settings.timing, urdu)) { nav.push(.notificationTiming) }
        }
        .modifier(PermissionWatch())
    }
}

struct NotificationSoundScreen: View {
    let key: NotifKey
    @Environment(\.appLanguage) private var language

    var body: some View {
        let current = RafeeqCore.Settings.shared.notifications.sound(key)
        PushedScreen(title: "\(tr(key.labelKey)) · \(soundTitle(language.rtl))") {
            ForEach(key.availableSounds, id: \.self) { sound in
                PickerTile(title: tr(sound.labelKey), selected: current == sound) { RafeeqCore.Settings.shared.setNotificationSound(key, sound) }
            }
        }
    }
}

struct NotificationTimingScreen: View {
    @Environment(\.appLanguage) private var language

    var body: some View {
        let current = RafeeqCore.Settings.shared.notifications.timing
        PushedScreen(title: timingTitle(language.rtl)) {
            ForEach(NotificationTiming.allCases, id: \.self) { timing in
                PickerTile(title: timingLabel(timing, language.rtl), selected: current == timing) { RafeeqCore.Settings.shared.setNotificationTiming(timing) }
            }
        }
    }
}
