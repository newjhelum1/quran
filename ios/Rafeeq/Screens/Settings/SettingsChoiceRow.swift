import SwiftUI

/// One choice in a list of them: its title (and a line under it), with a tick when chosen.
struct SettingsChoiceRow: View {
    let title: String
    var subtitle: String?
    let selected: Bool
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Button(action: action) {
            LabeledContent {
                if selected {
                    Image(systemName: "checkmark").foregroundStyle(p.accent).bold()
                }
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).settingsFont(.body).foregroundStyle(Color.primary)
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle).settingsFont(.subheadline).foregroundStyle(Color.secondary)
                    }
                }
            }
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
