import SwiftUI

/// The first thing anyone sees, once: the icon springs up with a glow, the store name and a
/// line on the app rise in after it, and then what the app does, in the chosen design.
struct OnboardingWelcome: View {
    let current: Bool
    @State private var shown = false
    private let design = OnboardingWelcomeDesign.current

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                switch design {
                case .carousel:
                    OnboardingWelcomeIcon(shown: shown)
                        .padding(.top, 60)
                    OnboardingWelcomeTitle(shown: shown, delay: 0.25)
                        .padding(.top, 36)
                    OnboardingFeatureCarousel(active: current && shown)
                        .padding(.horizontal, 12)
                        .padding(.top, 28)
                        .onboardingRise(shown, 0.55)
                case .orbit:
                    OnboardingOrbit(shown: shown, active: current)
                        .padding(.top, 8)
                    OnboardingWelcomeTitle(shown: shown, delay: 0.45)
                        .padding(.top, 8)
                case .marquee:
                    OnboardingWelcomeIcon(shown: shown)
                        .padding(.top, 60)
                    OnboardingWelcomeTitle(shown: shown, delay: 0.25)
                        .padding(.top, 36)
                    OnboardingMarquee(shown: shown, active: current)
                        .padding(.top, 32)
                }
            }
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
            .padding(.bottom, 16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .task(id: current) {
            guard current, !shown else { return }
            try? await Task.sleep(for: .milliseconds(150))
            shown = true
        }
    }
}
