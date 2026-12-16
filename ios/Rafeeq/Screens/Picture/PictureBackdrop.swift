import SwiftUI

/// What a picture is drawn on, in its style.
struct PictureBackdrop: View {
    let style: PictureStyle

    var body: some View {
        switch style {
        case .vintage: AgedPaper()
        case .torn: TornPaper()
        case .manuscript: ManuscriptPaper()
        case .watercolor: Watercolor()
        case .starry: StarryNight()
        case .geometric: GeometricStars()
        default: style.background
        }
    }
}

/// A fixed sequence of numbers between 0 and 1, so a drawn picture comes out the same every
/// time, and a shared picture as its preview was.
struct Seeded {
    private var state: UInt64

    init(_ seed: UInt64) { state = seed }

    mutating func next() -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat(state >> 33) / CGFloat(UInt32.max >> 1)
    }
}

/// Old paper: a warm parchment gradient, a fine grain, a few faint stains and a darker rim.
struct AgedPaper: View {
    /// A paler sheet, for the torn paper and the manuscript.
    var light = false

    var body: some View {
        let base: [Color] = light ? [Color(hex: 0xF6EBD2), Color(hex: 0xE6D2AC)] : [Color(hex: 0xF1E0BC), Color(hex: 0xDCC195)]
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let side = min(size.width, size.height)
            context.fill(Path(rect), with: .linearGradient(Gradient(colors: base), startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))
            // Stains: soft brown blooms where the paper has aged unevenly.
            let stains: [(CGFloat, CGFloat, CGFloat, Double)] = [(0.18, 0.22, 0.28, 0.10), (0.82, 0.70, 0.34, 0.09), (0.62, 0.12, 0.18, 0.07), (0.30, 0.86, 0.22, 0.08)]
            for (x, y, r, a) in stains {
                let center = CGPoint(x: x * size.width, y: y * size.height)
                let radius = r * side
                context.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                             with: .radialGradient(Gradient(colors: [Color(hex: 0x8A5A22).opacity(a), .clear]), center: center, startRadius: 0, endRadius: radius))
            }
            // Grain: many tiny specks.
            var random = Seeded(0x9E3779B97F4A7C15)
            for _ in 0..<Int(size.width * size.height / 90) {
                let x = random.next() * size.width, y = random.next() * size.height
                let r = 0.3 + random.next() * 0.9
                let dark = random.next() > 0.35
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)),
                             with: .color(dark ? Color(hex: 0x6B4520).opacity(0.05 + random.next() * 0.10) : Color.white.opacity(0.10 + random.next() * 0.15)))
            }
            // The rim, browner where the edges have been handled.
            context.fill(Path(rect), with: .radialGradient(
                Gradient(stops: [.init(color: .clear, location: 0.55), .init(color: Color(hex: 0x7A4E1E).opacity(light ? 0.22 : 0.32), location: 1)]),
                center: CGPoint(x: size.width / 2, y: size.height / 2), startRadius: 0, endRadius: max(size.width, size.height) * 0.75))
        }
    }
}

/// A sheet of old paper torn out, ragged all the way round, on nothing at all: its pale torn
/// fibres show along the edge, and it casts a soft shadow.
struct TornPaper: View {
    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            AgedPaper(light: true)
                .clipShape(TornPaperShape())
                .overlay { TornPaperShape().stroke(Color(hex: 0xFBF4E2), lineWidth: max(1, side * 0.005)) }
                .shadow(color: .black.opacity(0.35), radius: side * 0.018, y: side * 0.008)
                .padding(side * 0.025)
        }
    }
}

/// The outline of a torn sheet: every edge ragged, wandering in and out a little, with a few
/// deeper bites taken out of it here and there.
struct TornPaperShape: Shape {
    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        var random = Seeded(0xC0FFEE)
        // Clockwise from the top left: each edge's start, end and the way into the sheet.
        let corners = [CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY),
                       CGPoint(x: rect.maxX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.maxY)]
        let inward = [CGVector(dx: 0, dy: 1), CGVector(dx: -1, dy: 0), CGVector(dx: 0, dy: -1), CGVector(dx: 1, dy: 0)]
        // Deeper tears: edge, where along it, how wide and how deep.
        let bites: [(Int, CGFloat, CGFloat, CGFloat)] = [(0, 0.72, 0.09, 0.055), (1, 0.30, 0.06, 0.04), (2, 0.18, 0.11, 0.06), (3, 0.58, 0.07, 0.035)]
        var points: [CGPoint] = []
        for edge in 0..<4 {
            let a = corners[edge], b = corners[(edge + 1) % 4], n = inward[edge]
            let length = hypot(b.x - a.x, b.y - a.y)
            let steps = max(Int(length / max(side, 1) * 110), 40)
            var walk = side * 0.012
            for i in 0..<steps {
                let t = CGFloat(i) / CGFloat(steps)
                // A wandering tear line, kept inside the sheet.
                walk = min(max(walk + (random.next() - 0.5) * side * 0.006, side * 0.004), side * 0.03)
                var depth = walk + random.next() * side * 0.004
                for bite in bites where bite.0 == edge {
                    let reach = 1 - abs(t - bite.1) / bite.2
                    if reach > 0 { depth += bite.3 * side * reach * (0.75 + random.next() * 0.25) }
                }
                // The corners come away too.
                let corner = min(t, 1 - t)
                if corner < 0.05 { depth += (0.05 - corner) * side * 0.5 }
                points.append(CGPoint(x: a.x + (b.x - a.x) * t + n.dx * depth, y: a.y + (b.y - a.y) * t + n.dy * depth))
            }
        }
        var path = Path()
        path.addLines(points)
        path.closeSubpath()
        return path
    }
}

/// An old manuscript page: pale parchment inside a ruled double frame with small ornaments at
/// its corners.
struct ManuscriptPaper: View {
    var body: some View {
        ZStack {
            AgedPaper(light: true)
            Canvas { context, size in
                let side = min(size.width, size.height)
                let ink = Color(hex: 0x7A5523)
                let outer = CGRect(origin: .zero, size: size).insetBy(dx: side * 0.035, dy: side * 0.035)
                let inner = outer.insetBy(dx: side * 0.013, dy: side * 0.013)
                context.stroke(Path(outer), with: .color(ink.opacity(0.85)), lineWidth: side * 0.006)
                context.stroke(Path(inner), with: .color(ink.opacity(0.7)), lineWidth: side * 0.0022)
                // A small diamond with a dot at each corner, set where the two rules meet.
                for corner in [CGPoint(x: outer.minX, y: outer.minY), CGPoint(x: outer.maxX, y: outer.minY),
                               CGPoint(x: outer.maxX, y: outer.maxY), CGPoint(x: outer.minX, y: outer.maxY)] {
                    let r = side * 0.024
                    var diamond = Path()
                    diamond.addLines([CGPoint(x: corner.x, y: corner.y - r), CGPoint(x: corner.x + r, y: corner.y),
                                      CGPoint(x: corner.x, y: corner.y + r), CGPoint(x: corner.x - r, y: corner.y)])
                    diamond.closeSubpath()
                    context.fill(diamond, with: .color(Color(hex: 0xF1E3C4)))
                    context.stroke(diamond, with: .color(ink), lineWidth: side * 0.004)
                    let d = r * 0.32
                    context.fill(Path(ellipseIn: CGRect(x: corner.x - d, y: corner.y - d, width: d * 2, height: d * 2)), with: .color(ink))
                }
            }
        }
    }
}

/// Soft washes of colour bleeding into white paper.
struct Watercolor: View {
    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let side = max(size.width, size.height)
            context.fill(Path(rect), with: .color(Color(hex: 0xFFFDF8)))
            let washes: [(CGFloat, CGFloat, CGFloat, UInt32, Double)] = [
                (0.12, 0.16, 0.55, 0x7FC8C0, 0.38), (0.88, 0.26, 0.50, 0xF6B89A, 0.34),
                (0.74, 0.92, 0.58, 0xB9A7E8, 0.32), (0.16, 0.88, 0.42, 0xF3DD8C, 0.26),
            ]
            for (x, y, r, color, a) in washes {
                let center = CGPoint(x: x * size.width, y: y * size.height)
                let radius = r * side
                context.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                             with: .radialGradient(Gradient(stops: [.init(color: Color(hex: color).opacity(a), location: 0),
                                                                    .init(color: Color(hex: color).opacity(a * 0.5), location: 0.45),
                                                                    .init(color: .clear, location: 1)]),
                                                   center: center, startRadius: 0, endRadius: radius))
            }
            // The paper's tooth.
            var random = Seeded(0xABCDEF)
            for _ in 0..<Int(size.width * size.height / 140) {
                let x = random.next() * size.width, y = random.next() * size.height
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 0.8, height: 0.8)), with: .color(Color.black.opacity(0.03)))
            }
        }
    }
}

/// A deep night sky: scattered stars, a few bright ones glowing, and a thin crescent.
struct StarryNight: View {
    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let side = min(size.width, size.height)
            context.fill(Path(rect), with: .linearGradient(Gradient(colors: PictureStyle.starry.colors), startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))
            var random = Seeded(0x5EED)
            for i in 0..<Int(size.width * size.height / 1400) {
                let x = random.next() * size.width, y = random.next() * size.height
                let bright = i % 14 == 0
                let r = bright ? 1.6 + random.next() * 1.2 : 0.5 + random.next() * 1.0
                if bright {
                    context.fill(Path(ellipseIn: CGRect(x: x - r * 4, y: y - r * 4, width: r * 8, height: r * 8)),
                                 with: .radialGradient(Gradient(colors: [.white.opacity(0.35), .clear]), center: CGPoint(x: x, y: y), startRadius: 0, endRadius: r * 4))
                }
                context.fill(Path(ellipseIn: CGRect(x: x - r / 2, y: y - r / 2, width: r, height: r)), with: .color(.white.opacity(0.4 + random.next() * 0.6)))
            }
            // A crescent, small, high in the middle.
            let r = side * 0.04
            let c = CGPoint(x: size.width / 2, y: side * 0.075)
            var moon = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            moon = moon.subtracting(Path(ellipseIn: CGRect(x: c.x - r * 0.55, y: c.y - r * 1.15, width: r * 2, height: r * 2)))
            context.fill(moon, with: .color(Color(hex: 0xF5E6B8)))
        }
    }
}

/// Deep blue tiled with eight-pointed stars in faint gold, as on old tiles and doors.
struct GeometricStars: View {
    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let side = min(size.width, size.height)
            context.fill(Path(rect), with: .linearGradient(Gradient(colors: PictureStyle.geometric.colors), startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))
            let gold = Color(hex: 0xD9B86A)
            let step = side / 5
            let half = step * 0.3
            var y = -step / 2
            var row = 0
            while y < size.height + step {
                var x = (row % 2 == 0 ? 0 : step / 2) - step / 2
                while x < size.width + step {
                    // Two squares, one turned 45°, make the star.
                    for turn in [0.0, Double.pi / 4] {
                        var square = Path()
                        for k in 0..<4 {
                            let angle = turn + Double(k) * .pi / 2 + .pi / 4
                            let point = CGPoint(x: x + cos(angle) * half * 1.414, y: y + sin(angle) * half * 1.414)
                            if k == 0 { square.move(to: point) } else { square.addLine(to: point) }
                        }
                        square.closeSubpath()
                        context.stroke(square, with: .color(gold.opacity(0.22)), lineWidth: max(0.6, side * 0.0025))
                    }
                    context.fill(Path(ellipseIn: CGRect(x: x - half * 0.18, y: y - half * 0.18, width: half * 0.36, height: half * 0.36)), with: .color(gold.opacity(0.25)))
                    x += step
                }
                y += step / 2
                row += 1
            }
            // A soft light where the words sit.
            context.fill(Path(rect), with: .radialGradient(Gradient(colors: [Color(hex: 0x10304A).opacity(0.85), .clear]),
                                                           center: CGPoint(x: size.width / 2, y: size.height / 2), startRadius: 0, endRadius: side * 0.55))
        }
    }
}
