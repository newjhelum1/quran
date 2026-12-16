import SwiftUI

/// A tab's icon drawn in one colour, in the bottom bar and in its preview in Settings.
struct TabIconView: View {
    let icon: TabIcon
    let color: Color
    let size: CGFloat

    var body: some View {
        switch icon {
        case .glyph(let glyph): Icon(glyph, color, size)
        case .symbol(let name):
            Image(systemName: name)
                .font(.system(size: size * 0.9))
                .foregroundStyle(color)
                .frame(width: size, height: size)
        case .wordmark: CalligraphyMark(color: color).frame(width: size * 1.4, height: size)
        // Round, so a little over the others' size to weigh the same.
        case .quranMark: CalligraphyShape(quranMark: true).fill(color, style: FillStyle(eoFill: true)).frame(width: size + 3, height: size + 3)
        }
    }
}
