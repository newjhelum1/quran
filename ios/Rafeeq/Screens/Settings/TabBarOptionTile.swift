import SwiftUI

/// One bottom bar style to choose, as a row: the bar's preview across the row, then its name
/// with a selection circle.
struct TabBarOptionTile: View {
    let iconsOnly: Bool
    let title: String
    let selected: Bool
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                TabBarPreview(iconsOnly: iconsOnly)
                HStack {
                    Text(title)
                        .settingsFont(.body)
                        .foregroundStyle(Color.primary)
                    Spacer()
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(selected ? p.accent : Color.secondary)
                }
            }
            .padding(.vertical, 6)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }
}
