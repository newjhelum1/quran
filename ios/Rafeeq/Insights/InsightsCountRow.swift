import SwiftUI

/// A count with its icon and name, the number on the trailing side.
struct InsightsCountRow: View {
    let title: String
    let symbol: String
    let value: Int

    var body: some View {
        LabeledContent {
            Text(localNumber(value)).monospacedDigit()
        } label: {
            Label(title, systemImage: symbol).settingsFont(.body)
        }
    }
}
