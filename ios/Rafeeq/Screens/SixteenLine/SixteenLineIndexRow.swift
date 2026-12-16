import SwiftUI

/// A surah or juz in the 16 line index: its number, name and the page it starts on; the one
/// the reader is in is ticked.
struct SixteenLineIndexRow: View {
    let number: Int
    let title: String
    let page: Int
    let current: Bool
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(localNumber(number))
                    .monospacedDigit()
                    .foregroundStyle(p.accent)
                    .frame(minWidth: 28, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(Color.primary)
                        .bold(current)
                    Text(tr("sixteenLinePageNumber", localNumber(page)))
                        .settingsFont(.subheadline)
                        .foregroundStyle(Color.secondary)
                }
                Spacer()
                if current {
                    Image(systemName: "checkmark").bold().foregroundStyle(p.accent)
                }
            }
            .settingsFont(.body)
            .contentShape(.rect)
        }
    }
}
