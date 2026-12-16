import RafeeqCore
import SwiftUI

/// The sounds one reminder can come with, the one in use ticked.
struct NotificationSoundScreen: View {
    let key: NotifKey
    @Environment(\.appLanguage) private var language

    var body: some View {
        let current = RafeeqCore.Settings.shared.notifications.sound(key)
        List {
            Section {
                ForEach(key.availableSounds, id: \.self) { sound in
                    SettingsChoiceRow(title: tr(sound.labelKey), selected: current == sound) {
                        RafeeqCore.Settings.shared.setNotificationSound(key, sound)
                    }
                }
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .settingsPageTitle(soundTitle(language.rtl), large: false)
    }
}
