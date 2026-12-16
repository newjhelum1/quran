import SwiftUI

/// A time in Prayer Times: its icon and name, the time, and its reminder's bell (filled in the
/// app's colour when on). Every row alike, none picked out.
struct PrayerTimeRow: View {
    let icon: Glyph
    let name: String
    let time: String
    /// Its reminder is on.
    let bell: Bool
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Label {
                    Text(name)
                        .foregroundStyle(Color.primary)
                } icon: {
                    Icon(icon, p.accent, 20)
                }
                Spacer(minLength: 8)
                Text(time)
                    .monospacedDigit()
                    .foregroundStyle(Color.secondary)
                    .minimumScaleFactor(0.8)
                Image(systemName: bell ? "bell.fill" : "bell.slash")
                    .foregroundStyle(bell ? p.accent : Color(uiColor: .tertiaryLabel))
                    .frame(width: 24)
                    .accessibilityLabel(tr(bell ? "reminderOn" : "reminderOff"))
            }
            .settingsFont(.body)
            .lineLimit(1)
            .contentShape(.rect)
        }
    }
}
