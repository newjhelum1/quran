import SwiftUI

/// The way on, held at the bottom: Continue (or Get Started, or Finish), and, where the step
/// can be put off, Not Now under it.
struct OnboardingButtons: View {
    let title: String
    let loading: Bool
    let next: () -> Void
    var later: (() -> Void)?

    var body: some View {
        VStack(spacing: 6) {
            Button {
                if !loading { next() }
            } label: {
                ZStack {
                    Text(title).opacity(loading ? 0 : 1)
                    if loading { ProgressView().tint(.white) }
                }
                .settingsFont(.headline)
                .frame(maxWidth: .infinity, minHeight: 34)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            if let later {
                Button(tr("notNow"), action: later)
                    .settingsFont(.body)
                    .disabled(loading)
                    .padding(.vertical, 6)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: 520)
        .padding(.horizontal, 24)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .animation(.smooth, value: later == nil)
    }
}
