import SwiftUI

/// A phone tracing a figure 8, the motion that calibrates the compass. Still, with the path
/// alone, when Reduce Motion is on.
struct FigureEight: View {
    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        TimelineView(.animation(paused: still)) { context in
            Canvas { canvas, size in
                let width = size.width * 0.36
                let height = size.height * 0.34
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                // A figure 8 lying on its side: x = sin t, y = sin t cos t.
                func point(_ t: Double) -> CGPoint {
                    CGPoint(x: center.x + width * sin(t), y: center.y + height * 2 * sin(t) * cos(t))
                }
                var path = Path()
                path.move(to: point(0))
                for i in 1...120 { path.addLine(to: point(Double(i) / 120 * 2 * .pi)) }
                canvas.stroke(path, with: .color(p.accent.opacity(0.35)), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [6, 8]))

                let t = still ? .pi / 4 : context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3) / 3 * 2 * .pi
                let here = point(t)
                let ahead = point(t + 0.01)
                let tilt = atan2(ahead.y - here.y, ahead.x - here.x)
                if let phone = canvas.resolveSymbol(id: 0) {
                    canvas.translateBy(x: here.x, y: here.y)
                    canvas.rotate(by: .radians(tilt * 0.35))
                    canvas.draw(phone, at: .zero)
                }
            } symbols: {
                Image(systemName: "iphone")
                    .font(.system(size: 34))
                    .foregroundStyle(p.accent)
                    .tag(0)
            }
        }
        .frame(height: 150)
        .accessibilityHidden(true)
    }
}
