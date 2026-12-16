import SwiftUI

/// A switch row: an icon, a title with an optional line under it, and the system switch.
/// [isOn] reads the setting, [set] changes it; a change the setting refuses (Explore's last
/// three, or all reminders off, which asks first) springs the switch back.
struct SettingsToggleRow: View {
    let title: String
    var subtitle: String?
    let icon: SettingsIcon.Kind
    let isOn: () -> Bool
    let set: (Bool) -> Void
    @State private var on = false

    var body: some View {
        let current = isOn()
        Toggle(isOn: $on) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).settingsFont(.body).foregroundStyle(Color.primary)
                    if let subtitle {
                        Text(subtitle).settingsFont(.subheadline).foregroundStyle(Color.secondary)
                    }
                }
            } icon: {
                SettingsIcon(kind: icon)
            }
        }
        .onAppear { on = current }
        .onChange(of: current) { _, new in on = new }
        .onChange(of: on) { _, new in
            guard new != isOn() else { return }
            set(new)
            if isOn() != new { on = isOn() }
        }
    }
}
