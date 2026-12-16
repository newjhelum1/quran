import SwiftUI

/// The sun's path over the day: low at Fajr, on the horizon at sunrise, highest at Dhuhr, down
/// to the horizon at Maghrib and under it by Isha. The six times are dots on it, above their columns; the
/// path is drawn solid up to now and dashed after, with the sun (or the moon, under the
/// horizon) glowing where now is.

struct SunPath: View {
    let count: Int
    let position: Double
    let ink: Color
    /// The sky behind, for the moon's dark side.
    let sky: Color
    @Environment(\.appLanguage) private var language

    /// Each time's height over the horizon, Fajr, sunrise, Dhuhr, Asr, Maghrib and Isha, as a share of the arc's height.
    private static let heights: [CGFloat] = [-0.14, 0, 1, 0.58, 0, -0.3]

    var body: some View {
        GeometryReader { geo in
            let rtl = language.rtl
            let width = geo.size.width - 12
            let column = width / CGFloat(count)
            let horizon = geo.size.height * 0.68
            let lift = geo.size.height * 0.56
            let point = { (i: Int) -> CGPoint in
                let i = min(max(i, 0), count - 1)
                let ltr = 6 + column / 2 + column * CGFloat(i)
                return CGPoint(x: rtl ? geo.size.width - ltr : ltr, y: horizon - Self.heights[i] * lift)
            }
            // A smooth curve through the five points (Catmull-Rom).
            let along = { (s: Double) -> CGPoint in
                let s = min(max(s, 0), Double(count - 1))
                let i = min(Int(s), count - 2)
                let t = CGFloat(s - Double(i))
                let p0 = point(i - 1), p1 = point(i), p2 = point(i + 1), p3 = point(i + 2)
                func c(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
                    0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
                }
                return CGPoint(x: c(p0.x, p1.x, p2.x, p3.x), y: c(p0.y, p1.y, p2.y, p3.y))
            }
            let reached = min(max(position, 0), Double(count - 1))
            let sun = along(reached)
            let up = sun.y < horizon
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    // The land under the horizon, a shade darker.
                    context.fill(Path(CGRect(x: 0, y: horizon, width: size.width, height: size.height - horizon)),
                                 with: .linearGradient(Gradient(colors: [ink.opacity(0.10), ink.opacity(0.02)]),
                                                       startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: size.height)))
                    var line = Path()
                    line.move(to: CGPoint(x: 0, y: horizon))
                    line.addLine(to: CGPoint(x: size.width, y: horizon))
                    context.stroke(line, with: .color(ink.opacity(0.22)), lineWidth: 1)

                    func curve(from a: Double, to b: Double) -> Path {
                        var path = Path()
                        guard b > a else { return path }
                        path.move(to: along(a))
                        var s = a
                        while s < b { s = min(s + 0.04, b); path.addLine(to: along(s)) }
                        return path
                    }
                    context.stroke(curve(from: reached, to: Double(count - 1)), with: .color(ink.opacity(0.35)),
                                   style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [3, 5]))
                    context.stroke(curve(from: 0, to: reached), with: .color(ink.opacity(0.9)),
                                   style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                    for i in 0..<count {
                        let at = point(i)
                        let r: CGFloat = 2.6
                        // A dot fades as the sun or moon comes near it, and back as it moves on.
                        let near = min(abs(reached - Double(i)) / 0.35, 1)
                        let base = Double(i) <= reached + 0.001 ? 1 : 0.4
                        context.fill(Path(ellipseIn: CGRect(x: at.x - r, y: at.y - r, width: r * 2, height: r * 2)),
                                     with: .color(ink.opacity(base * (0.2 + 0.8 * near))))
                    }
                }
                // The sun, warm and bright; or the moon, pale, once it is under the horizon.
                Group {
                    if up {
                        Circle()
                            .fill(RadialGradient(colors: [Color(hex: 0xFFF4C9), Color(hex: 0xFFB648)], center: .center, startRadius: 0, endRadius: 8))
                            .frame(width: 16, height: 16)
                    } else {
                        // A crescent: pale and glowing on the night sky, slate on the day sky so it shows.
                        let night = ink == .white
                        CardCrescent()
                            .fill(night ? Color(hex: 0xF3F0E4) : Color(hex: 0x4F5F80))
                            .frame(width: 13, height: 13)
                    }
                }
                .position(sun)
                    .animation(Motion.easeOut(Motion.page), value: up)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}
