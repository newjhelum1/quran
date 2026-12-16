import SwiftUI

/// The icon in the middle of a slow ring of what the app does. The symbols fly out to the ring
/// one after another, it turns once a minute or so, and every few seconds one is picked out,
/// its name and a line on it showing under the ring; a tap picks one at once.
struct OnboardingOrbit: View {
    let shown: Bool
    let active: Bool
    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var picked = 0
    /// Bumped by a tap, to start the wait for the next pick afresh.
    @State private var taps = 0
    private let features = OnboardingFeature.all
    private let radius: CGFloat = 124

    var body: some View {
        VStack(spacing: 18) {
            TimelineView(.animation(paused: !active || still)) { context in
                let turn = still ? 0 : context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 90) / 90 * 360
                ZStack {
                    Circle()
                        .strokeBorder(p.accent.opacity(0.22), style: StrokeStyle(lineWidth: 1, dash: [2, 6]))
                        .frame(width: radius * 2, height: radius * 2)
                    Circle()
                        .strokeBorder(p.accent.opacity(0.10), lineWidth: 1)
                        .frame(width: radius * 1.42, height: radius * 1.42)
                    ZStack {
                        ForEach(features.indices, id: \.self) { i in
                            let angle = Double(i) / Double(features.count) * 2 * .pi - .pi / 2
                            bubble(i)
                                .rotationEffect(.degrees(-turn))
                                .offset(x: cos(angle) * radius * (shown ? 1 : 0), y: sin(angle) * radius * (shown ? 1 : 0))
                                .opacity(shown ? 1 : 0)
                                .animation(still ? .easeOut(duration: 0.3) : .spring(response: 0.8, dampingFraction: 0.72).delay(0.3 + Double(i) * 0.06), value: shown)
                        }
                    }
                    .rotationEffect(.degrees(turn))
                    OnboardingWelcomeIcon(shown: shown, size: 92)
                }
                .scaleEffect(shown || still ? 1 : 0.85)
                .opacity(shown ? 1 : 0)
                .animation(.smooth(duration: 0.9), value: shown)
                .frame(width: radius * 2 + 60, height: radius * 2 + 60)
            }
            ZStack {
                VStack(spacing: 4) {
                    Text(tr(features[picked].titleKey))
                        .settingsFont(.headline)
                        .foregroundStyle(p.accent)
                    Text(tr(features[picked].detailKey))
                        .settingsFont(.subheadline)
                        .foregroundStyle(Color.secondary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2, reservesSpace: true)
                }
                .id(picked)
                .transition(.opacity.combined(with: .offset(y: 8)))
            }
            .padding(.horizontal, 32)
            .onboardingRise(shown, 0.9)
        }
        .task(id: "\(active && shown)/\(taps)") {
            guard active, shown, !still else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2.6))
                guard !Task.isCancelled else { return }
                withAnimation(.smooth(duration: 0.5)) { picked = (picked + 1) % features.count }
            }
        }
    }

    private func bubble(_ i: Int) -> some View {
        let on = i == picked
        return Button {
            withAnimation(.smooth(duration: 0.4)) { picked = i }
            taps += 1
        } label: {
            Image(systemName: features[i].symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(on ? Color.white : p.accent)
                .frame(width: 50, height: 50)
                .background(on ? AnyShapeStyle(p.accent) : AnyShapeStyle(Color(uiColor: .secondarySystemGroupedBackground)), in: .circle)
                .shadow(color: .black.opacity(on ? 0.18 : 0.08), radius: on ? 10 : 5, y: on ? 5 : 2)
                .scaleEffect(on ? 1.14 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tr(features[i].titleKey))
        .haptic(.selection, trigger: picked)
    }
}
