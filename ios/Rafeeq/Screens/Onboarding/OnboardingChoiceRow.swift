import SwiftUI

/// A choice in a list, ticked when it is the one chosen.
struct OnboardingChoiceRow: View {
    let title: String
    let chosen: Bool
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .settingsFont(.body)
                    .foregroundStyle(Color.primary)
                Spacer()
                if chosen {
                    Image(systemName: "checkmark")
                        .bold()
                        .foregroundStyle(p.accent)
                }
            }
            .contentShape(.rect)
        }
        .accessibilityAddTraits(chosen ? .isSelected : [])
        .haptic(.selection, trigger: chosen)
    }
}
