import SwiftUI

/// One step: its symbol (or, to welcome, the app icon), a large title and what it is for,
/// then its rows, as a native grouped list that scrolls when they need the room.
struct OnboardingPage<Content: View>: View {
    let step: OnboardingStep
    /// On screen now: its symbol bounces as it arrives.
    let current: Bool
    let title: String
    let subtitle: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        List {
            Section {
                OnboardingHero(step: step, current: current, title: title, subtitle: subtitle)
                    .listRowInsets(EdgeInsets(top: 0, leading: 8, bottom: 8, trailing: 8))
                    .listRowBackground(Color.clear)
            }
            content()
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(.compact)
        .scrollContentBackground(.hidden)
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxWidth: 640)
        .frame(maxWidth: .infinity)
    }
}
