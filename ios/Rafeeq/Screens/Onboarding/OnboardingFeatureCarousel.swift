import SwiftUI

/// What the app does, a card at a time, as wide as the app's other rows. It alone moves on by
/// itself, every few seconds while the welcome is on screen (not with Reduce Motion); it can be
/// swiped through, or simply left, and a swipe holds it a while before it moves on again.
struct OnboardingFeatureCarousel: View {
    let active: Bool
    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var position: String?
    @State private var dragging = false
    private let features = OnboardingFeature.all

    var body: some View {
        let index = features.firstIndex { $0.id == position } ?? 0
        VStack(spacing: 12) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 12) {
                    ForEach(features) { feature in
                        OnboardingFeatureCard(feature: feature)
                            .containerRelativeFrame(.horizontal)
                            .scrollTransition(.interactive, axis: .horizontal) { card, phase in
                                card.scaleEffect(phase.isIdentity ? 1 : 0.94).opacity(phase.isIdentity ? 1 : 0.6)
                            }
                            .id(feature.id)
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, 0, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $position)
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
            .modifier(WatchDrag(dragging: $dragging))
            HStack(spacing: 6) {
                ForEach(features.indices, id: \.self) { i in
                    Circle()
                        .fill(i == index ? p.accent : Color.primary.opacity(0.18))
                        .frame(width: 6, height: 6)
                }
            }
            .animation(.smooth, value: index)
            .accessibilityHidden(true)
        }
        .onAppear { if position == nil { position = features.first?.id } }
        // Restarted by every move, the person's own included.
        .task(id: "\(position ?? "")/\(active)/\(dragging)") {
            guard active, !dragging, !still else { return }
            try? await Task.sleep(for: .seconds(3.2))
            guard !Task.isCancelled else { return }
            let next = features[(index + 1) % features.count].id
            withAnimation(.smooth(duration: 0.6)) { position = next }
        }
    }
}

/// Notes when a finger is on the carousel, so it does not move on under it (iOS 18 and later).
private struct WatchDrag: ViewModifier {
    @Binding var dragging: Bool

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.onScrollPhaseChange { _, phase in dragging = phase == .interacting }
        } else {
            content
        }
    }
}
