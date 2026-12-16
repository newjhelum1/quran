import SwiftUI

/// An Explore item: its icon in the app's colour and its name on one line, on a card the
/// colour of a list's rows.
struct ExploreTile: View {
    let label: String
    let icon: SettingsIcon.Kind
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Button(action: action) {
            Label {
                Text(label)
                    .settingsFont(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(Color.primary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .multilineTextAlignment(.leading)
            } icon: {
                ExploreIcon(kind: icon)
                    .foregroundStyle(p.accent)
            }
            .labelStyle(ExploreLabelStyle())
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
            .contentShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(HomePress())
    }
}
