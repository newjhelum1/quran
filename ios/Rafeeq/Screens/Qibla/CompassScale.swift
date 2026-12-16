import SwiftUI

/// A compass scale drawn on a canvas, turning with the phone while its writing stays upright:
/// a tick every 2 degrees, longer every 10, figures every 30 and the four directions (N in
/// the given colour). [fade] dims the scale toward the bottom of the circle.
struct CompassScale: View {
    let heading: Double
    let ink: Color
    let north: Color
    var fade = false
    /// Where the figures and directions sit, as a share of the radius.
    var labelRadius: CGFloat = 0.74

    var body: some View {
        Canvas { context, canvas in
            let center = CGPoint(x: canvas.width / 2, y: canvas.height / 2)
            let outer = min(canvas.width, canvas.height) / 2 - 2
            func strength(_ a: Double) -> Double { fade ? 0.08 + 0.92 * pow((1 + cos(a)) / 2, 1.6) : 1 }
            for i in 0..<180 {
                let a = (Double(i * 2) - heading) * .pi / 180
                let major = i % 5 == 0
                let length: CGFloat = major ? outer * 0.085 : outer * 0.045
                let dx = CGFloat(sin(a)), dy = CGFloat(-cos(a))
                var tick = Path()
                tick.move(to: CGPoint(x: center.x + dx * (outer - length), y: center.y + dy * (outer - length)))
                tick.addLine(to: CGPoint(x: center.x + dx * outer, y: center.y + dy * outer))
                let colour = i == 0 ? north : ink.opacity((major ? 0.8 : 0.32) * strength(a))
                context.stroke(tick, with: .color(colour), style: StrokeStyle(lineWidth: major ? 1.8 : 1, lineCap: .round))
            }
            for degree in stride(from: 0, to: 360, by: 30) {
                let a = (Double(degree) - heading) * .pi / 180
                let cardinal = degree % 90 == 0
                let names = [0: "N", 90: "E", 180: "S", 270: "W"]
                let r = outer * (cardinal ? labelRadius - 0.02 : labelRadius + 0.03)
                let colour = degree == 0 ? north : ink.opacity((cardinal ? 1 : 0.5) * strength(a))
                let text = Text(names[degree] ?? "\(degree)")
                    .font(.system(size: cardinal ? outer * 0.13 : outer * 0.07, weight: cardinal ? .semibold : .medium, design: .rounded))
                    .foregroundStyle(colour)
                context.draw(text, at: CGPoint(x: center.x + r * CGFloat(sin(a)), y: center.y - r * CGFloat(cos(a))))
            }
        }
        .accessibilityHidden(true)
    }
}
