import RafeeqCore
import SwiftUI

/// A prayer reminder as it will arrive: an iOS notification banner, with another faintly
/// stacked behind it.
struct OnboardingNotificationBanner: View {
    @Environment(\.appLanguage) private var language

    var body: some View {
        ZStack(alignment: .top) {
            banner
                .scaleEffect(0.92)
                .offset(y: 14)
                .opacity(0.45)
                .accessibilityHidden(true)
            banner
        }
        .padding(.bottom, 14)
    }

    private var banner: some View {
        HStack(alignment: .top, spacing: 12) {
            AppLogo(size: 40, corner: 9)
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline) {
                    Text(tr("onboardingNotificationTitle"))
                        .settingsFont(.subheadline)
                        .bold()
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(formatTime(.now(), .twelveHour, rtl: language.rtl))
                        .settingsFont(.footnote)
                        .foregroundStyle(Color.secondary)
                }
                Text(tr("onboardingNotificationBody"))
                    .settingsFont(.subheadline)
                    .foregroundStyle(Color.primary.opacity(0.85))
            }
        }
        .padding(14)
        .background(.regularMaterial, in: .rect(cornerRadius: 24, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color(uiColor: .separator).opacity(0.4), lineWidth: 0.5) }
        .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
    }
}
