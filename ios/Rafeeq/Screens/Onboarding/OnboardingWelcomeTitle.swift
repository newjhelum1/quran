import SwiftUI

/// "Welcome", then the app's store name ("Rafeeq: Quran & Prayer Times") with the name in the
/// accent, and a line on what it is, each rising in a moment after the last.
struct OnboardingWelcomeTitle: View {
    let shown: Bool
    let delay: Double
    @Environment(\.palette) private var p

    var body: some View {
        VStack(spacing: 8) {
            Text(tr("onboardingWelcomeShort"))
                .settingsFont(.headline)
                .foregroundStyle(Color.secondary)
                .onboardingRise(shown, delay)
            title
                .settingsFont(.largeTitle)
                .bold()
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .onboardingRise(shown, delay + 0.08)
            Text(tr("onboardingWelcomeDescription"))
                .settingsFont(.body)
                .foregroundStyle(Color.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .onboardingRise(shown, delay + 0.16)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .accessibilityElement(children: .combine)
    }

    /// The name before the colon in the accent, the rest as it is.
    private var title: Text {
        let full = tr("onboardingStoreName")
        guard let colon = full.firstIndex(of: ":") else { return Text(full) }
        return Text(full[..<colon]).foregroundStyle(p.accent) + Text(full[colon...])
    }
}
