import SwiftUI

/// A settings row's icon, plain in the app's colour: an SF Symbol, one of the app's own icons,
/// or a brand's mark.
struct SettingsIcon: View {
    enum Kind {
        case symbol(String)
        case glyph(Glyph)
        /// A brand's mark from the assets, black in light and white in dark, like the text.
        case mark(String)
    }

    let kind: Kind
    @Environment(\.palette) private var p
    /// Marks and the app's own icons, sized to sit like a symbol beside body text.
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 22

    private var isSymbol: Bool {
        if case .symbol = kind { true } else { false }
    }

    var body: some View {
        Group {
            switch kind {
            case .symbol(let name):
                // As a list Label draws its symbol (the Developer screen's look): the row's
                // text size, in the app's colour.
                Image(systemName: name)
                    .foregroundStyle(p.accent)
            case .glyph(let glyph):
                Icon(glyph, p.accent, size)
            case .mark(let name):
                Image(name)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(p.dark ? Color.white : Color.black)
                    .padding(size * 0.08)
            }
        }
        .frame(width: isSymbol ? nil : size, height: isSymbol ? nil : size)
        .accessibilityHidden(true)
    }
}
