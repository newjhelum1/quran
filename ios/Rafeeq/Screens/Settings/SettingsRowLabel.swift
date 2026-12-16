import SwiftUI

/// A settings row's content: the icon tile and title, and on the trailing side the current
/// value, or an arrow for a link that leaves the app.
struct SettingsRowLabel: View {
    let title: String
    let icon: SettingsIcon.Kind
    var value: String?
    var external = false
    /// The value under the title rather than beside it, for long values (calculation methods).
    var stacked = false

    var body: some View {
        if stacked {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).settingsFont(.body).foregroundStyle(Color.primary)
                    if let value {
                        Text(value).settingsFont(.subheadline).foregroundStyle(Color.secondary)
                    }
                }
            } icon: {
                SettingsIcon(kind: icon)
            }
        } else {
            beside
        }
    }

    private var beside: some View {
        LabeledContent {
            if let value {
                Text(value)
                    .settingsFont(.body)
                    .foregroundStyle(Color.secondary)
                    .lineLimit(1)
            } else if external {
                Image(systemName: "arrow.up.right")
                    .font(.footnote.bold())
                    .foregroundStyle(Color.secondary)
                    .accessibilityHidden(true)
            }
        } label: {
            Label {
                Text(title)
                    .settingsFont(.body)
                    .foregroundStyle(Color.primary)
            } icon: {
                SettingsIcon(kind: icon)
            }
        }
    }
}
