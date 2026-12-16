import SwiftUI

/// Text in a system text style: San Francisco in English, Noto Nastaliq in Urdu at the
/// matching size. Both follow Dynamic Type.
struct SettingsFont: ViewModifier {
    let style: Font.TextStyle
    @Environment(\.appLanguage) private var language

    func body(content: Content) -> some View {
        if language == .urdu {
            content.font(.custom("NotoNastaliqUrdu-Regular", size: urduSize, relativeTo: style))
        } else {
            content.font(.system(style))
        }
    }

    /// Nastaliq runs tall, so it sits a little under the system size.
    private var urduSize: CGFloat {
        switch style {
        case .largeTitle: 28
        case .title, .title2, .title3: 20
        case .headline: 16
        case .subheadline, .footnote, .caption, .caption2: 13
        default: 15
        }
    }
}

extension View {
    func settingsFont(_ style: Font.TextStyle) -> some View { modifier(SettingsFont(style: style)) }
}
