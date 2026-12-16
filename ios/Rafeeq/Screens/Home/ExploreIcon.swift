import SwiftUI

/// An Explore item's icon, plain: an SF Symbol, or the app's own glyph for what SF Symbols
/// does not draw (the Quran, the Kaaba, the names).
struct ExploreIcon: View {
    let kind: SettingsIcon.Kind
    @Environment(\.palette) private var p

    var body: some View {
        switch kind {
        case .symbol(let name):
            Image(systemName: name)
                .font(.system(size: 20, weight: .medium))
                .accessibilityHidden(true)
        case .glyph(let glyph):
            Icon(glyph, p.accent, 24)
                .accessibilityHidden(true)
        case .mark(let name):
            Image(name).resizable().scaledToFit().frame(width: 22, height: 22)
                .accessibilityHidden(true)
        }
    }
}
