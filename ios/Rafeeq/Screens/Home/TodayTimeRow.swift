import SwiftUI

/// One of Today's times: the icon and name, and the time on the trailing side, all alike.
struct TodayTimeRow: View {
    let row: TodayRow
    @Environment(\.palette) private var p

    var body: some View {
        LabeledContent {
            Text(row.time)
                .monospacedDigit()
                .foregroundStyle(Color.secondary)
        } label: {
            Label {
                Text(row.label)
                    .foregroundStyle(Color.primary)
            } icon: {
                Icon(row.icon, p.accent, 20)
            }
        }
        .settingsFont(.body)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .accessibilityElement(children: .combine)
    }
}
