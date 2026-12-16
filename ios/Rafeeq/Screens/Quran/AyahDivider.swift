import SwiftUI

/// The hairline between an ayah's Arabic, transliteration and translation, the width and
/// colour of the lines between iOS list rows.
struct AyahDivider: View {
    @Environment(\.displayScale) private var scale

    var body: some View {
        Rectangle()
            .fill(Color(uiColor: .separator))
            .frame(height: 1 / scale)
            .accessibilityHidden(true)
    }
}
