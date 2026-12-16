import SwiftUI

/// The Horizon look: the heading in large light figures, and a tape of the directions
/// sliding under a fixed line as the phone turns, the Kaaba riding on it. On the Qibla the
/// Kaaba reaches the line and the reading and the line turn green.
struct HorizonDial: View {
    let width: CGFloat
    let heading: Double
    let bearing: Double
    let facing: Bool
    @Environment(\.palette) private var p

    var body: some View {
        let green = compassGreen(p)
        let off = gap(heading, bearing)
        VStack(spacing: 18) {
            VStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("\(Int(heading.rounded()) % 360)")
                        .font(.system(size: min(width * 0.26, 104), weight: .thin, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text("°")
                        .font(.system(size: min(width * 0.12, 48), weight: .thin, design: .rounded))
                }
                .foregroundStyle(facing ? green : Color.primary)
                Text(compassPoint(heading))
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(Color.secondary)
            }
            HorizonTape(heading: heading, bearing: bearing, facing: facing, green: green)
                .frame(width: width, height: 118)
            QiblaTurnPill(off: off, facing: facing)
        }
        .animation(.easeOut(duration: 0.25), value: facing)
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// The tape: ticks every 5 degrees, figures every 15, the directions, the Kaaba on its
/// bearing (or at the edge, pointing, when it is out of sight) and the fixed line.
private struct HorizonTape: View {
    let heading: Double
    let bearing: Double
    let facing: Bool
    let green: Color
    @Environment(\.palette) private var p

    var body: some View {
        Canvas { context, size in
            let span = 100.0
            let perDegree = size.width / span
            let mid = size.width / 2
            let base = size.height - 18
            let first = Int((heading - span / 2).rounded(.down))
            for degree in first...(first + Int(span) + 1) where degree % 5 == 0 {
                let x = mid + CGFloat(Double(degree) - heading) * perDegree
                let d = ((degree % 360) + 360) % 360
                let cardinal = d % 90 == 0
                let labelled = d % 15 == 0
                let length: CGFloat = cardinal ? 26 : (labelled ? 18 : 10)
                var tick = Path()
                tick.move(to: CGPoint(x: x, y: base))
                tick.addLine(to: CGPoint(x: x, y: base - length))
                context.stroke(tick, with: .color(Color.primary.opacity(cardinal ? 0.9 : (labelled ? 0.6 : 0.3))), lineWidth: cardinal ? 2 : 1.2)
                if labelled {
                    let names = [0: "N", 90: "E", 180: "S", 270: "W"]
                    let text = Text(names[d] ?? "\(d)")
                        .font(.system(size: cardinal ? 17 : 12, weight: cardinal ? .bold : .medium, design: .rounded))
                        .foregroundStyle(d == 0 ? Color(hex: 0xE5534B) : Color.primary.opacity(cardinal ? 1 : 0.6))
                    context.draw(text, at: CGPoint(x: x, y: base + 10))
                }
            }
            // The Kaaba on the tape.
            let off = gap(heading, bearing)
            let inSight = abs(off) < span / 2 - 4
            let kx = inSight ? mid + CGFloat(off) * perDegree : (off < 0 ? 18 : size.width - 18)
            if let kaaba = context.resolveSymbol(id: 0) {
                context.draw(kaaba, at: CGPoint(x: kx, y: 22))
            }
            if !inSight, let arrow = context.resolveSymbol(id: off < 0 ? 1 : 2) {
                context.draw(arrow, at: CGPoint(x: kx, y: 50))
            }
            // The fixed line: where the phone points.
            var line = Path()
            line.move(to: CGPoint(x: mid, y: 40))
            line.addLine(to: CGPoint(x: mid, y: base + 2))
            context.stroke(line, with: .color(facing ? green : p.accent), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        } symbols: {
            KaabaMarker(size: 36, facing: facing)
                .tag(0)
            Image(systemName: "chevron.left.2").font(.footnote.bold()).foregroundStyle(Color.secondary).tag(1)
            Image(systemName: "chevron.right.2").font(.footnote.bold()).foregroundStyle(Color.secondary).tag(2)
        }
        // The tape fades out at both ends.
        .mask {
            LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.18), .init(color: .black, location: 0.82), .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing)
        }
        .accessibilityHidden(true)
    }
}
