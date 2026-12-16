import SwiftUI

/// Shown when notifications are off for the app in the iPhone's settings; a tap opens them.
struct NotificationsOffSection: View {
    @State private var reminders = Reminders.shared

    var body: some View {
        if reminders.allowed == false {
            Section {
                Button { reminders.openSettings() } label: {
                    Label {
                        Text(tr("notificationsDisabledBanner")).settingsFont(.body).foregroundStyle(Color.primary)
                    } icon: {
                        Image(systemName: "bell.slash.fill").foregroundStyle(.red)
                    }
                }
            }
        }
    }
}
