import SwiftUI

/// The top of a step: the app icon or the step's symbol, which bounces once as it arrives,
/// the title, large, and a line on what the step is for, centred as iOS's own setup is.
struct OnboardingHero: View {
    let step: OnboardingStep
    let current: Bool
    let title: String
    let subtitle: String
    @Environment(\.palette) private var p
    @State private var arrivals = 0

    var body: some View {
        VStack(spacing: 14) {
            Group {
                if step == .welcome {
                    // The icon with its own continuous corners, a hairline edge and a soft lift.
                    AppLogo(size: 112, corner: 26)
                        .overlay {
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
                        }
                        .shadow(color: .black.opacity(0.10), radius: 4, y: 2)
                        .shadow(color: .black.opacity(0.12), radius: 16, y: 8)
                } else {
                    Image(systemName: step.symbol)
                        .font(.system(size: 66))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(p.accent)
                        .symbolEffect(.bounce, value: arrivals)
                }
            }
            .frame(height: 118)
            .accessibilityHidden(true)
            Text(title)
                .settingsFont(.largeTitle)
                .bold()
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text(subtitle)
                .settingsFont(.body)
                .foregroundStyle(Color.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 20)
        .padding(.bottom, 8)
        .task(id: current) {
            guard current else { return }
            try? await Task.sleep(for: .milliseconds(200))
            arrivals += 1
        }
    }
}
