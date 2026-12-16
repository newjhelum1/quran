import SwiftUI

/// How [now] stands against [before]: up or down by how much, in green or orange, or the same.
struct InsightsChange: View {
    let now: Int
    let before: Int

    var body: some View {
        let difference = now - before
        let symbol = difference > 0 ? "arrow.up.right" : difference < 0 ? "arrow.down.right" : "equal"
        let tint: Color = difference > 0 ? .green : difference < 0 ? .orange : .secondary
        Label {
            Text(difference == 0 ? tr("insightsSame") : durationText(abs(difference)))
                .monospacedDigit()
        } icon: {
            Image(systemName: symbol)
        }
        .settingsFont(.footnote)
        .bold()
        .foregroundStyle(tint)
        .labelStyle(InsightsChangeLabelStyle())
    }
}
