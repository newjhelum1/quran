import SwiftUI

extension View {
    /// Comes up into place, out of a soft blur, once [shown], after [delay]; simply fades in with
    /// Reduce Motion.
    func onboardingRise(_ shown: Bool, _ delay: Double) -> some View {
        modifier(OnboardingRise(shown: shown, delay: delay))
    }
}

private struct OnboardingRise: ViewModifier {
    let shown: Bool
    let delay: Double
    @Environment(\.accessibilityReduceMotion) private var still

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || still ? 0 : 22)
            .blur(radius: shown || still ? 0 : 8)
            .animation(still ? .easeOut(duration: 0.3) : .smooth(duration: 0.8).delay(delay), value: shown)
    }
}
