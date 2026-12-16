import SwiftUI

/// Home's card corners, for a card's fill, clipping and edge alike.
let homeCardShape = HomeCardShape()

/// Home's card outline. On iOS 26 a list clips each row to its section's own rounded corners,
/// rounder than the card's, which trimmed a card's edge on the bends; there the card takes the
/// row's corners (never under 22 points), so its edge runs all the way round. Before iOS 26,
/// a 22-point continuous rounded rectangle.
struct HomeCardShape: Shape {
    func path(in rect: CGRect) -> Path {
        RoundedRectangle(cornerRadius: 22, style: .continuous).path(in: rect)
    }
}

extension View {
    /// The card's fill, its edge drawn on its very outline (half of it clipped away), and the
    /// clip, in Home's card shape.
    @ViewBuilder
    func homeCard(fill: some ShapeStyle, edge: some ShapeStyle, width: CGFloat) -> some View {
        if #available(iOS 26, *) {
            let shape = ConcentricRectangle(corners: .concentric(minimum: 22), isUniform: true)
            background(fill, in: shape)
                .overlay { shape.stroke(edge, lineWidth: width * 2) }
                .clipShape(shape)
                .contentShape(shape)
        } else {
            background(fill, in: homeCardShape)
                .overlay { homeCardShape.stroke(edge, lineWidth: width * 2) }
                .clipShape(homeCardShape)
                .contentShape(homeCardShape)
        }
    }
}
