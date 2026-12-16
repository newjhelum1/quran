import SwiftUI

/// One thing the app does, on a card: its symbol on an accent tile, its name and a line on it.
/// Every card is the same size.
struct OnboardingFeatureCard: View {
    let feature: OnboardingFeature
    @Environment(\.palette) private var p

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: feature.symbol)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 50, height: 50)
                .background(
                    LinearGradient(colors: [p.accent.opacity(0.85), p.accent], startPoint: .top, endPoint: .bottom),
                    in: .rect(cornerRadius: 13, style: .continuous)
                )
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            Text(tr(feature.titleKey))
                .settingsFont(.title3)
                .bold()
                .lineLimit(1)
            Text(tr(feature.detailKey))
                .settingsFont(.subheadline)
                .foregroundStyle(Color.secondary)
                .lineLimit(2, reservesSpace: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 196)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
