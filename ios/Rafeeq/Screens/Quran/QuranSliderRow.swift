import SwiftUI

/// A size to set with a slider: the name and the value on one line, the slider under them.
struct QuranSliderRow: View {
    let title: String
    let icon: String
    let value: Double
    let range: ClosedRange<Double>
    let set: (Double) -> Void
    @State private var current: Double = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            LabeledContent {
                Text(localNumber(Int(current))).monospacedDigit().foregroundStyle(Color.secondary)
            } label: {
                Label {
                    Text(title).settingsFont(.body).foregroundStyle(Color.primary)
                } icon: {
                    SettingsIcon(kind: .symbol(icon))
                }
            }
            Slider(value: $current, in: range, step: 1)
        }
        .onAppear { current = value }
        .onChange(of: value) { _, new in current = new }
        .onChange(of: current) { _, new in if new != value { set(new) } }
    }
}
