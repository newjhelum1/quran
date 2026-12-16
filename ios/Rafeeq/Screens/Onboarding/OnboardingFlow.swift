import Observation

/// Where the first run has got to. Kept outside the screen, which is built afresh when the
/// language changes, so choosing one does not send the person back to the start.
@MainActor @Observable
final class OnboardingFlow {
    static let shared = OnboardingFlow()
    var step = OnboardingStep.welcome
    /// The theme was set back to the system's, once, as onboarding began.
    var began = false
}
