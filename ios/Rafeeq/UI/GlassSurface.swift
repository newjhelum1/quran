import SwiftUI

/// Liquid Glass in [shape] where the system has it (it answers a press on its own), a soft
/// material with a hairline and a light shadow before.
struct GlassSurface<S: Shape>: ViewModifier {
    let shape: S

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.glassEffect(.regular.interactive(), in: shape)
        } else {
            content
                .background(.regularMaterial, in: shape)
                .overlay(shape.stroke(Color.primary.opacity(0.08), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.1), radius: 8, y: 2)
        }
    }
}

extension View {
    func glassSurface(_ shape: some Shape) -> some View {
        modifier(GlassSurface(shape: shape))
    }
}
