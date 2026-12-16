import SwiftUI

/// Under a compass: how far there is still to turn and which way, or a green tick on the Qibla.
struct QiblaTurnPill: View {
    /// Degrees from the Qibla, -180 to 180; negative means turn left.
    let off: Double
    let facing: Bool
    @Environment(\.palette) private var p

    var body: some View {
        HStack(spacing: 8) {
            if facing {
                Image(systemName: "checkmark.circle.fill")
            } else {
                Image(systemName: off < 0 ? "arrow.left" : "arrow.right")
                Text("\(Int(abs(off).rounded()))°").monospacedDigit()
            }
        }
        .font(.system(.headline, design: .rounded))
        .foregroundStyle(facing ? Color.white : Color.primary)
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(facing ? AnyShapeStyle(compassGreen(p)) : AnyShapeStyle(.thinMaterial), in: .capsule)
        .animation(.easeOut(duration: 0.25), value: facing)
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// The point of the compass a heading faces: N, NE, E and so on.
func compassPoint(_ degrees: Double) -> String {
    let names = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
    return names[Int((normalize(degrees) + 22.5) / 45) % 8]
}
