import SwiftUI

/// Back on the left, from the second step on, and the step dots on the right, the current one
/// drawn out in the accent and those done a little stronger than those to come.
struct OnboardingTopBar: View {
    let step: OnboardingStep
    let back: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        HStack {
            if step != .welcome {
                backButton.transition(.opacity.combined(with: .scale(0.8)))
            }
            Spacer()
            HStack(spacing: 6) {
                ForEach(OnboardingStep.allCases) { each in
                    Capsule()
                        .fill(each == step ? p.accent : Color.primary.opacity(each.rawValue < step.rawValue ? 0.35 : 0.16))
                        .frame(width: each == step ? 20 : 7, height: 7)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: step)
            .accessibilityElement()
            .accessibilityLabel("\(step.rawValue + 1) / \(OnboardingStep.allCases.count)")
        }
        .frame(height: 52)
        .padding(.horizontal, 20)
        .animation(.smooth, value: step == .welcome)
    }

    @ViewBuilder
    private var backButton: some View {
        let label = Label(tr("back"), systemImage: "chevron.backward")
            .labelStyle(.iconOnly)
            .font(.body.weight(.semibold))
            .frame(width: 30, height: 30)
        if #available(iOS 26, *) {
            Button(action: back) { label }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
        } else {
            Button(action: back) { label }
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
                .tint(.primary)
        }
    }
}
