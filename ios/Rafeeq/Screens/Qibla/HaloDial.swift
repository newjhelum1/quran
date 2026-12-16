import SwiftUI

/// The Halo look (the default): Horizon's large reading in the middle of a ring of directions
/// with no edge, crisp at the top and fading away toward the bottom. The Kaaba rides outside
/// the ring and a faint arc shows how far there is to turn; under it, as on Horizon, a pill
/// gives the degrees left and turns into a green tick on the Qibla.
struct HaloDial: View {
    let size: CGFloat
    let heading: Double
    let bearing: Double
    let facing: Bool
    @Environment(\.palette) private var p

    var body: some View {
        let green = compassGreen(p)
        let off = gap(heading, bearing)
        // The dial leaves room for the pill under it.
        let dial = size * 0.86
        let scale = dial * 0.8
        VStack(spacing: 14) {
            ZStack {
                CompassScale(heading: heading, ink: p.title, north: Color(hex: 0xE5534B), fade: true, labelRadius: 0.76)
                    .frame(width: scale, height: scale)
                // How far there is still to turn, along the ring.
                if !facing {
                    Circle()
                        .trim(from: 0, to: abs(off) / 360)
                        .stroke(LinearGradient(colors: [green.opacity(0.7), green.opacity(0.15)], startPoint: .top, endPoint: .bottom), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .scaleEffect(x: off < 0 ? -1 : 1)
                        .frame(width: scale + 14, height: scale + 14)
                }
                // The fixed mark: where the phone points.
                Capsule()
                    .fill(facing ? green : p.accent)
                    .frame(width: 4, height: dial * 0.07)
                    .offset(y: -scale / 2 + dial * 0.02)
                // The Kaaba just outside the ring, upright, at its bearing.
                let a = off * .pi / 180
                let r = scale / 2 + dial * 0.07
                KaabaMarker(size: dial * 0.11, facing: facing)
                    .offset(x: r * sin(a), y: -r * cos(a))
                // The reading.
                VStack(spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 1) {
                        Text("\(Int(heading.rounded()) % 360)")
                            .font(.system(size: dial * 0.2, weight: .thin, design: .rounded))
                            .monospacedDigit()
                        Text("°").font(.system(size: dial * 0.09, weight: .thin, design: .rounded))
                    }
                    Text(compassPoint(heading))
                        .font(.system(size: dial * 0.055, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.secondary)
                }
            }
            .frame(width: dial, height: dial)
            QiblaTurnPill(off: off, facing: facing)
        }
        .frame(width: size)
        .animation(.easeOut(duration: 0.3), value: facing)
        .environment(\.layoutDirection, .leftToRight)
    }
}
