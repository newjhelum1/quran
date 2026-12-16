import SwiftUI

extension View {
    /// Tells [action] whether the list has scrolled down from its top, for a large title to
    /// shrink; from iOS 18 (on iOS 17 the title stays large).
    func onScrolledDown(_ action: @escaping (Bool) -> Void) -> some View {
        modifier(ScrollCollapse(action: action))
    }
}

private struct ScrollCollapse: ViewModifier {
    let action: (Bool) -> Void

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 12 } action: { _, down in
                action(down)
            }
        } else {
            content
        }
    }
}
