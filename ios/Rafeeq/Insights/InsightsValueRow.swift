import SwiftUI

/// A title with its time on the trailing side and, when given, how it stands against the
/// period before.
struct InsightsValueRow: View {
    let title: String
    let seconds: Int
    var before: Int?

    var body: some View {
        LabeledContent {
            VStack(alignment: .trailing, spacing: 2) {
                Text(durationText(seconds))
                    .monospacedDigit()
                    .foregroundStyle(Color.primary)
                if let before {
                    InsightsChange(now: seconds, before: before)
                }
            }
        } label: {
            Text(title).settingsFont(.body)
        }
    }
}
