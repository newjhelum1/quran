import SwiftUI

/// A full-width capsule button, filled or tinted, with an optional icon (the Qibla dials' calibrate and guide).
struct Pill: View {
    let label: String
    let filled: Bool
    var icon: Glyph?
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        let fg = filled ? p.checkForeground : p.accent
        HStack(spacing: 8) {
            if let icon { Icon(icon, fg, 22) }
            Txt(label, 16, fg, .semibold, lines: 1)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 52)
        .background(filled ? p.accent : p.accent.opacity(0.1), in: Capsule())
        .pressable(scale: 0.97, action)
    }
}
