import SwiftUI

/// Stacks the Arabic over the translation, the pair centred together. Each gets its
/// share of the height to fit in, and room one leaves unused goes to the other.
struct SharedColumn: Layout {
    let firstShare: CGFloat
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    private func heights(_ width: CGFloat, _ height: CGFloat, _ subviews: Subviews) -> [CGFloat] {
        guard subviews.count == 2 else {
            return subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: height)).height }
        }
        let room = height - spacing
        let first = subviews[0].sizeThatFits(ProposedViewSize(width: width, height: room * firstShare)).height
        let second = subviews[1].sizeThatFits(ProposedViewSize(width: width, height: room - first)).height
        // The first may grow into what the second left.
        let grown = subviews[0].sizeThatFits(ProposedViewSize(width: width, height: room - second)).height
        return [grown, second]
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let sizes = heights(bounds.width, bounds.height, subviews)
        let total = sizes.reduce(0, +) + spacing * CGFloat(max(0, sizes.count - 1))
        var y = bounds.midY - total / 2
        for (view, height) in zip(subviews, sizes) {
            view.place(at: CGPoint(x: bounds.midX, y: y), anchor: .top, proposal: ProposedViewSize(width: bounds.width, height: height))
            y += height + spacing
        }
    }
}
