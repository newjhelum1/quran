import SwiftUI

/// The app icon as the welcome's centrepiece: it springs up out of a blur, with a soft glow of
/// the accent breathing slowly behind it.
struct OnboardingWelcomeIcon: View {
    let shown: Bool
    var size: CGFloat = 108
    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let corner = size * 0.232
        ZStack {
            glow
                .opacity(shown ? 1 : 0)
                .animation(.easeOut(duration: 1.2).delay(0.2), value: shown)
            AppLogo(size: size, corner: corner)
                .overlay {
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
                }
                .shadow(color: .black.opacity(0.10), radius: 4, y: 2)
                .shadow(color: .black.opacity(0.14), radius: 18, y: 10)
                .scaleEffect(shown || still ? 1 : 0.6)
                .opacity(shown ? 1 : 0)
                .blur(radius: shown || still ? 0 : 10)
                .animation(still ? .easeOut(duration: 0.3) : .spring(response: 0.75, dampingFraction: 0.7), value: shown)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var glow: some View {
        let circle = Circle()
            // Faded out well inside the room above the icon, so the page's edge never cuts it.
            .fill(RadialGradient(colors: [p.accent.opacity(0.4), p.accent.opacity(0)], center: .center, startRadius: 0, endRadius: size * 0.95))
            .frame(width: size * 1.9, height: size * 1.9)
        if still {
            circle
        } else {
            circle.phaseAnimator([false, true]) { view, wide in
                view.scaleEffect(wide ? 1.1 : 0.9).opacity(wide ? 1 : 0.65)
            } animation: { _ in .easeInOut(duration: 2.8) }
        }
    }
}
