import SwiftUI

/// A round glass button with an SF Symbol, as the system's own bar buttons are drawn: it stays
/// over the content at the top of a tab, scrolled or not. Its name is read out.
struct GlassIconButton: View {
    let item: InlineBarButton

    var body: some View {
        Button(item.title, systemImage: item.symbol, action: item.action)
            .labelStyle(.iconOnly)
            .font(.system(size: 19, weight: .medium))
            .foregroundStyle(.primary)
            .frame(width: 46, height: 46)
            .contentShape(Circle())
            .glassSurface(Circle())
            .buttonStyle(.plain)
    }
}
