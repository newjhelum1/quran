import SwiftUI

/// The Kaaba on a compass, [size] across, with nothing round it; green once facing it.
struct KaabaMarker: View {
    let size: CGFloat
    var facing = false
    @Environment(\.palette) private var p

    var body: some View {
        Icon(.kaabaSolid, facing ? compassGreen(p) : p.title, size * 0.85)
            .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
            .frame(width: size, height: size)
            .scaleEffect(facing ? 1.12 : 1)
            .animation(.spring(response: 0.35, dampingFraction: 0.55), value: facing)
    }
}
