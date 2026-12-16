import SwiftUI

/// A name in Arabic on one line, shrinking to fit.
struct AsmaArabic: View {
    let text: String
    let size: CGFloat
    var min: CGFloat = 14

    var body: some View {
        Text(verbatim: text)
            .font(AppFont.quran(size))
            .foregroundStyle(Color.primary)
            .lineLimit(1)
            .minimumScaleFactor(min / size)
            .multilineTextAlignment(.center)
            .environment(\.layoutDirection, .rightToLeft)
    }
}
