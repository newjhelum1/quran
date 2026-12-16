import SwiftUI

/// "Follow Along", floating over the reader once the reader has scrolled away from the ayah
/// being recited; the arrow points to it. A tap goes back to it and follows again.
struct FollowAlongButton: View {
    let up: Bool
    let action: () -> Void
    @Environment(\.palette) private var p
    @State private var taps = 0

    var body: some View {
        Button {
            taps += 1
            action()
        } label: {
            Label(tr("followAlong"), systemImage: up ? "arrow.up" : "arrow.down")
                .settingsFont(.subheadline).fontWeight(.semibold)
                .contentTransition(.symbolEffect(.replace))
                .padding(.horizontal, 18)
                .padding(.vertical, 11)
                .foregroundStyle(p.accent)
                .modifier(FollowAlongSurface())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .animation(.smooth(duration: 0.25), value: up)
        .haptic(.impact(weight: .light), trigger: taps)
    }
}

/// Liquid Glass where the system has it, a soft material capsule before.
private struct FollowAlongSurface: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.glassEffect(.regular.interactive(), in: Capsule())
        } else {
            content
                .background(.regularMaterial, in: Capsule())
                .shadow(color: .black.opacity(0.12), radius: 10, y: 3)
        }
    }
}
