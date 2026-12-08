import SwiftUI

/*
 * The app's hand-painted illustrations, drawn with the same shapes and coordinates
 * as the Android app's ui/Art.kt (from the Flutter app's art_painter.dart).
 */

/// The illustration colours, from the palette: teal and gold in both themes.
struct ArtColors {
    let palette: Palette
    var dark: Bool { palette.dark }
    var teal: Color { dark ? palette.selectedCard : palette.accent }
    var gold: Color { Palette.dark.accent }
    var cream: Color { palette.card }
    var creamDark: Color { dark ? palette.card.mix(palette.subtitle, 0.22) : palette.card.mix(palette.selectedCard, 0.2) }
    var wood: Color { dark ? Palette.dark.accent.mix(.black, 0.45) : palette.selectedCard }
    var tealDark: Color { teal.mix(.black, 0.3) }
    var goldLight: Color { gold.mix(.white, 0.45) }
    var woodDark: Color { wood.mix(.black, 0.3) }
    /// Light masonry for mosque walls and minarets.
    var stone: Color { goldLight.mix(.white, 0.55) }
    var silhouette: Color { tealDark.mix(.black, 0.45) }
}

enum SceneArt { case makkah, madinah, sunrise, noon, sunset, mosque }

/// A scene drawn on a 300 × 200 canvas, scaled to fit and centred.
struct SceneArtwork: View {
    let scene: SceneArt
    @Environment(\.palette) private var palette

    var body: some View {
        let art = Painter(c: ArtColors(palette: palette))
        Canvas { ctx, size in
            let s = min(size.width / 300, size.height / 200)
            var g = ctx
            g.translateBy(x: (size.width - 300 * s) / 2, y: (size.height - 200 * s) / 2)
            g.scaleBy(x: s, y: s)
            switch scene {
            case .makkah: art.makkah(g)
            case .madinah: art.madinah(g)
            case .sunrise: art.framed(g, art.sunrise)
            case .noon: art.framed(g, art.noon)
            case .sunset: art.framed(g, art.sunset)
            case .mosque: art.mosqueScene(g)
            }
        }
    }
}

private func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

private extension CGPoint {
    static func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
    static func - (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x - b.x, y: a.y - b.y) }
    static func * (a: CGPoint, k: CGFloat) -> CGPoint { CGPoint(x: a.x * k, y: a.y * k) }
    func lerp(_ to: CGPoint, _ t: CGFloat) -> CGPoint { CGPoint(x: x + (to.x - x) * t, y: y + (to.y - y) * t) }
}

/// A circle's bounding square.
private func circle(_ c: CGPoint, _ r: CGFloat) -> CGRect { CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2) }

private struct Painter {
    let c: ArtColors
    var dark: Bool { c.dark }
    var palette: Palette { c.palette }
    var teal: Color { c.teal }
    var tealDark: Color { c.tealDark }
    var gold: Color { c.gold }
    var goldLight: Color { c.goldLight }
    var creamDark: Color { c.creamDark }
    var wood: Color { c.wood }
    var stone: Color { c.stone }
    var silhouette: Color { c.silhouette }

    // ---------- Helpers ----------

    func fill(_ g: GraphicsContext, _ path: Path, _ color: Color) { g.fill(path, with: .color(color)) }

    func circleFill(_ g: GraphicsContext, _ color: Color, _ r: CGFloat, _ center: CGPoint) {
        g.fill(Path(ellipseIn: circle(center, r)), with: .color(color))
    }

    func rect(_ g: GraphicsContext, _ color: Color, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
        g.fill(Path(CGRect(x: x, y: y, width: w, height: h)), with: .color(color))
    }

    func roundRect(_ g: GraphicsContext, _ color: Color, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) {
        g.fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r), with: .color(color))
    }

    func line(_ g: GraphicsContext, _ color: Color, _ width: CGFloat, _ from: CGPoint, _ to: CGPoint, round: Bool = true) {
        var p = Path()
        p.move(to: from)
        p.addLine(to: to)
        g.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: round ? .round : .butt))
    }

    func strokePath(_ g: GraphicsContext, _ path: Path, _ color: Color, _ width: CGFloat) {
        g.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    func glow(_ g: GraphicsContext, _ center: CGPoint, _ radius: CGFloat, _ color: Color) {
        let alpha = dark ? 0.45 : 0.28
        g.fill(
            Path(ellipseIn: circle(center, radius)),
            with: .radialGradient(Gradient(colors: [color.opacity(alpha), color.opacity(0)]), center: center, startRadius: 0, endRadius: radius)
        )
    }

    func verticalGradient(_ g: GraphicsContext, _ r: CGRect, _ colors: [Color], _ stops: [CGFloat]? = nil) {
        let gradient = stops.map { s in Gradient(stops: zip(colors, s).map { Gradient.Stop(color: $0, location: $1) }) } ?? Gradient(colors: colors)
        g.fill(Path(r), with: .linearGradient(gradient, startPoint: pt(r.minX, r.minY), endPoint: pt(r.minX, r.maxY)))
    }

    func sparkle(_ g: GraphicsContext, _ c: CGPoint, _ r: CGFloat, _ color: Color) {
        let inner = r * 0.28
        var p = Path()
        p.move(to: pt(c.x, c.y - r))
        p.addQuadCurve(to: pt(c.x + r, c.y), control: pt(c.x + inner, c.y - inner))
        p.addQuadCurve(to: pt(c.x, c.y + r), control: pt(c.x + inner, c.y + inner))
        p.addQuadCurve(to: pt(c.x - r, c.y), control: pt(c.x - inner, c.y + inner))
        p.addQuadCurve(to: pt(c.x, c.y - r), control: pt(c.x - inner, c.y - inner))
        p.closeSubpath()
        fill(g, p, color)
    }

    func crescent(_ g: GraphicsContext, _ c: CGPoint, _ r: CGFloat, _ color: Color) {
        let disc = CGPath(ellipseIn: circle(c, r), transform: nil)
        let bite = CGPath(ellipseIn: circle(c + pt(r * 0.45, -r * 0.3), r * 0.85), transform: nil)
        fill(g, Path(disc.subtracting(bite)), color)
    }

    /// A small mosque silhouette whose dome sits on [base].
    func mosque(_ g: GraphicsContext, _ base: CGPoint, _ s: CGFloat, _ color: Color) {
        var g = g
        g.translateBy(x: base.x, y: base.y)
        g.scaleBy(x: s, y: s)
        rect(g, color, -18, -12, 36, 12)
        var dome = Path()
        dome.move(to: pt(-13, -12))
        dome.addCurve(to: pt(0, -34), control1: pt(-13, -26), control2: pt(-2, -26))
        dome.addCurve(to: pt(13, -12), control1: pt(2, -26), control2: pt(13, -26))
        dome.closeSubpath()
        fill(g, dome, color)
        rect(g, color, -24, -34, 5, 34)
        rect(g, color, 19, -34, 5, 34)
        fill(g, Path { $0.addLines([pt(-24, -34), pt(-21.5, -40), pt(-19, -34)]); $0.closeSubpath() }, color)
        fill(g, Path { $0.addLines([pt(19, -34), pt(21.5, -40), pt(24, -34)]); $0.closeSubpath() }, color)
    }

    /// Rolling hills through [crest], filled down to [bottom].
    func hills(_ g: GraphicsContext, _ crest: [CGPoint], _ color: Color, bottom: CGFloat = 200) {
        var p = Path()
        p.move(to: pt(crest[0].x, bottom))
        p.addLine(to: crest[0])
        for i in 1..<crest.count {
            let prev = crest[i - 1], cur = crest[i]
            let half = (cur.x - prev.x) / 2
            p.addCurve(to: cur, control1: pt(prev.x + half, prev.y), control2: pt(cur.x - half, cur.y))
        }
        p.addLine(to: pt(crest[crest.count - 1].x, bottom))
        p.closeSubpath()
        fill(g, p, color)
    }

    func cloud(_ g: GraphicsContext, _ c: CGPoint, _ s: CGFloat, _ color: Color) {
        var p = Path()
        p.addEllipse(in: circle(c + pt(-9 * s, 2 * s), 7 * s))
        p.addEllipse(in: circle(c + pt(0, -3 * s), 9 * s))
        p.addEllipse(in: circle(c + pt(10 * s, 2 * s), 7 * s))
        p.addRoundedRect(in: CGRect(x: c.x - 16 * s, y: c.y, width: 33 * s, height: 9 * s), cornerSize: CGSize(width: 5 * s, height: 5 * s))
        fill(g, p, color)
    }

    func palm(_ g: GraphicsContext, _ base: CGPoint, _ height: CGFloat, _ lean: CGFloat, _ color: Color) {
        let top = base + pt(lean, -height)
        var trunk = Path()
        trunk.move(to: base)
        trunk.addQuadCurve(to: top, control: pt(base.x + lean * 0.2, base.y - height * 0.5))
        strokePath(g, trunk, color, height * 0.07)
        let length = height * 0.55
        for degrees in [195.0, 228, 258, 288, 318, 348] {
            let a = degrees * .pi / 180
            let dir = pt(cos(a), sin(a))
            let tip = top + dir * length + pt(0, length * 0.3)
            let mid = top + dir * (length * 0.5)
            var leaf = Path()
            leaf.move(to: top)
            leaf.addQuadCurve(to: tip, control: pt(mid.x, mid.y - length * 0.22))
            leaf.addQuadCurve(to: top, control: pt(mid.x, mid.y + length * 0.04))
            leaf.closeSubpath()
            fill(g, leaf, color)
        }
    }

    func minaret(_ g: GraphicsContext, _ x: CGFloat, _ base: CGFloat, _ height: CGFloat, _ width: CGFloat, _ body: Color, _ cap: Color, pointed: Bool = false) {
        let top = base - height
        let half = width / 2
        rect(g, body, x - half, top, width, height)
        for f in [0.38, 0.72] {
            let y = base - height * f
            rect(g, cap, x - half - 2, y - 2.5, width + 4, 3.5)
        }
        let finial: CGFloat
        if pointed {
            finial = top - width * 2.6
            fill(g, Path { $0.addLines([pt(x - half, top), pt(x, finial), pt(x + half, top)]); $0.closeSubpath() }, cap)
        } else {
            finial = top - width * 1.4
            var p = Path()
            p.move(to: pt(x - half - 1, top))
            p.addCurve(to: pt(x, finial), control1: pt(x - half - 1, top - width * 0.9), control2: pt(x - 1, top - width * 0.9))
            p.addCurve(to: pt(x + half + 1, top), control1: pt(x + 1, top - width * 0.9), control2: pt(x + half + 1, top - width * 0.9))
            p.closeSubpath()
            fill(g, p, cap)
        }
        line(g, gold, 1.2, pt(x, finial), pt(x, finial - 5))
        crescent(g, pt(x, finial - 7.5), 2.6, gold)
    }

    /// The soft cloud-shaped backdrop behind the Makkah and Madinah scenes.
    func backdrop(_ g: GraphicsContext) {
        let color = dark ? palette.card.mix(gold, 0.1) : palette.card.mix(palette.background, 0.25)
        var p = Path()
        p.addEllipse(in: circle(pt(150, 96), 72))
        p.addEllipse(in: circle(pt(88, 118), 48))
        p.addEllipse(in: circle(pt(212, 118), 48))
        p.addEllipse(in: circle(pt(46, 144), 30))
        p.addEllipse(in: circle(pt(254, 144), 30))
        p.addRect(CGRect(x: 46, y: 140, width: 208, height: 34))
        g.fill(p, with: .color(color), style: FillStyle(eoFill: false))
    }

    func floor(_ g: GraphicsContext, _ center: CGPoint, _ width: CGFloat) {
        let color = dark ? palette.card.mix(palette.subtitle, 0.18) : palette.card.mix(.white, 0.45)
        fill(g, Path(ellipseIn: CGRect(x: center.x - width / 2, y: center.y - 13, width: width, height: 26)), color)
    }

    /// A row of arched openings between [left] and [right].
    func arcade(_ g: GraphicsContext, _ left: CGFloat, _ right: CGFloat, _ top: CGFloat, _ bottom: CGFloat, _ count: Int, _ wall: Color, _ opening: Color) {
        rect(g, wall, left, top, right - left, bottom - top)
        rect(g, gold, left, top, right - left, 2)
        let pitch = (right - left) / CGFloat(count)
        for i in 0..<count {
            let l = left + CGFloat(i) * pitch + pitch * 0.2
            let r = left + CGFloat(i + 1) * pitch - pitch * 0.2
            let w = r - l
            var p = Path()
            p.move(to: pt(l, bottom))
            p.addLine(to: pt(l, top + 6 + w * 0.5))
            p.addQuadCurve(to: pt((l + r) / 2, top + 5), control: pt(l, top + 6))
            p.addQuadCurve(to: pt(r, top + 6 + w * 0.5), control: pt(r, top + 6))
            p.addLine(to: pt(r, bottom))
            p.closeSubpath()
            fill(g, p, opening)
        }
    }

    func framed(_ g: GraphicsContext, _ content: (GraphicsContext) -> Void) {
        var g = g
        g.clip(to: Path(roundedRect: CGRect(x: 0, y: 0, width: 300, height: 200), cornerRadius: 26))
        content(g)
    }

    // ---------- Scenes ----------

    /// The Kaaba in the Masjid al-Haram, flanked by arcades and two minarets.
    func makkah(_ g: GraphicsContext) {
        backdrop(g)
        glow(g, pt(150, 74), 70, gold)
        circleFill(g, goldLight.opacity(0.55), 32, pt(150, 74))
        cloud(g, pt(84, 92), 1, stone.opacity(0.7))
        cloud(g, pt(220, 84), 0.9, stone.opacity(0.7))
        minaret(g, 64, 146, 70, 10, stone, gold)
        minaret(g, 236, 146, 70, 10, stone, gold)
        let opening = tealDark.mix(palette.background, 0.15)
        arcade(g, 22, 116, 140, 166, 5, stone, opening)
        arcade(g, 184, 278, 140, 166, 5, stone, opening)
        floor(g, pt(150, 170), 236)

        // The Kaaba as an isometric cube.
        let a = pt(106, 90), b = pt(150, 102), e = pt(196, 88), gg = pt(152, 78)
        let h: CGFloat = 66
        let black = Palette.light.title
        fill(g, Path(ellipseIn: CGRect(x: 152 - 55, y: 166 - 7, width: 110, height: 14)), Color.black.opacity(dark ? 0.4 : 0.14))
        func quad(_ p1: CGPoint, _ p2: CGPoint, _ p3: CGPoint, _ p4: CGPoint) -> Path {
            Path { $0.addLines([p1, p2, p3, p4]); $0.closeSubpath() }
        }
        let down = pt(0, h)
        fill(g, quad(a, b, b + down, a + down), black)
        fill(g, quad(b, e, e + down, b + down), black.mix(.white, 0.1))
        fill(g, quad(a, gg, e, b), black.mix(.white, 0.2))

        // The gold band (hizam) wrapping both faces.
        func band(_ from: CGPoint, _ to: CGPoint, _ y0: CGFloat, _ y1: CGFloat) -> Path {
            quad(from + pt(0, y0), to + pt(0, y0), to + pt(0, y1), from + pt(0, y1))
        }
        fill(g, band(a, b, 13, 20), gold)
        fill(g, band(b, e, 13, 20), gold)
        // Calligraphy panels hanging below the band.
        func onFace(_ from: CGPoint, _ to: CGPoint, _ u: CGFloat, _ v: CGFloat) -> CGPoint { from.lerp(to, u) + pt(0, v) }
        for u in [0.2, 0.5, 0.8] {
            for (from, to) in [(a, b), (b, e)] {
                let p = onFace(from, to, u, 26)
                var r = g
                r.translateBy(x: p.x, y: p.y)
                r.rotate(by: .degrees(45))
                rect(r, gold, -1.75, -1.75, 3.5, 3.5)
            }
        }
        // Door on the right face.
        fill(g, quad(onFace(b, e, 0.55, 32), onFace(b, e, 0.74, 32), onFace(b, e, 0.74, 58), onFace(b, e, 0.55, 58)), gold)
        // Marble base (shadharwan).
        fill(g, band(a, b, h - 3, h), stone)
        fill(g, band(b, e, h - 3, h), stone)
        line(g, gold.opacity(0.35), 0.8, b, b + down)
    }

    private func umbrella(_ g: GraphicsContext, _ top: CGPoint, _ span: CGFloat) {
        rect(g, wood, top.x - 1.2, top.y + 9, 2.4, 168 - top.y - 9)
        var p = Path()
        p.move(to: pt(top.x - span / 2, top.y))
        p.addQuadCurve(to: pt(top.x + span / 2, top.y), control: pt(top.x, top.y + 4))
        p.addLine(to: pt(top.x, top.y + 11))
        p.closeSubpath()
        fill(g, p, stone)
        for f in [-0.3, 0, 0.3] {
            line(g, creamDark, 0.8, top + pt(span * f, 1.5), top + pt(0, 11))
        }
    }

    private func lantern(_ g: GraphicsContext, _ x: CGFloat, _ height: CGFloat) {
        let base: CGFloat = 168
        let top = base - height
        rect(g, wood, x - 1.6, top, 3.2, height)
        rect(g, wood, x - 3.5, base - 3, 7, 3)
        roundRect(g, gold, x - 4, top - 9, 8, 9, 1.5)
        rect(g, goldLight, x - 2.4, top - 7.5, 4.8, 6)
        fill(g, Path { $0.addLines([pt(x - 4.5, top - 9), pt(x, top - 14), pt(x + 4.5, top - 9)]); $0.closeSubpath() }, gold)
    }

    /// Masjid an-Nabawi with the Green Dome, minarets, umbrellas and lanterns.
    func madinah(_ g: GraphicsContext) {
        backdrop(g)
        glow(g, pt(178, 80), 70, gold)
        circleFill(g, goldLight.opacity(0.55), 36, pt(178, 80))
        cloud(g, pt(112, 100), 1, stone.opacity(0.7))
        cloud(g, pt(236, 104), 0.9, stone.opacity(0.7))
        for (x, h) in [(56.0, 82.0), (98, 70), (220, 68)] {
            minaret(g, x, 132, h, 9, stone, teal, pointed: true)
        }
        minaret(g, 260, 132, 88, 12, stone, gold)

        // Small white dome.
        fill(g, Path { $0.move(to: pt(110, 128)); $0.addCurve(to: pt(132, 128), control1: pt(110, 112), control2: pt(132, 112)); $0.closeSubpath() }, stone)

        // The Green Dome on its drum.
        rect(g, stone, 152, 110, 52, 18)
        rect(g, tealDark, 150, 108, 56, 5)
        var dome = Path()
        dome.move(to: pt(152, 109))
        dome.addCurve(to: pt(178, 60), control1: pt(148, 82), control2: pt(170, 76))
        dome.addCurve(to: pt(204, 109), control1: pt(186, 76), control2: pt(208, 82))
        dome.closeSubpath()
        fill(g, dome, teal)
        var clipped = g
        clipped.clip(to: dome)
        for x in [160.0, 169, 178, 187, 196] {
            line(clipped, tealDark.opacity(0.45), 1, pt(x, 110), pt(178 + (x - 178) * 0.2, 62))
        }
        strokePath(g, Path { $0.move(to: pt(158, 100)); $0.addQuadCurve(to: pt(170, 76), control: pt(158, 84)) }, Color.white.opacity(0.3), 2.5)
        line(g, gold, 1.4, pt(178, 60), pt(178, 52))
        crescent(g, pt(178, 48), 3.4, gold)

        // Main facade with a crenellated parapet and arched windows.
        rect(g, stone, 64, 128, 180, 38)
        var x: CGFloat = 64
        while x < 244 {
            rect(g, stone, x, 125, 3.5, 3)
            x += 6
        }
        rect(g, creamDark.opacity(0.8), 64, 133, 180, 1.5)
        let window = stone.mix(wood, 0.35)
        for i in 0..<12 {
            let wx = 72 + CGFloat(i) * 14.5
            if abs(wx - 147) < 8 { continue }
            var p = Path()
            p.move(to: pt(wx, 160))
            p.addLine(to: pt(wx, 146))
            p.addQuadCurve(to: pt(wx + 4, 139), control: pt(wx, 140))
            p.addQuadCurve(to: pt(wx + 8, 146), control: pt(wx + 8, 140))
            p.addLine(to: pt(wx + 8, 160))
            p.closeSubpath()
            fill(g, p, window)
        }
        rect(g, wood, 144, 148, 12, 18)
        floor(g, pt(150, 170), 250)
        umbrella(g, pt(30, 138), 52)
        umbrella(g, pt(270, 138), 52)
        for lx in [86.0, 128, 186, 228] { lantern(g, lx, 26) }
    }

    func sunrise(_ g: GraphicsContext) {
        verticalGradient(g, CGRect(x: 0, y: 0, width: 300, height: 200), [
            dark ? palette.background.mix(teal, 0.3) : palette.background.mix(teal, 0.14),
            dark ? palette.background.mix(gold, 0.45) : palette.background.mix(goldLight, 0.75),
        ])
        let sun = pt(120, 148)
        glow(g, sun, 130, gold)
        for i in 0..<9 {
            let a = Double.pi + (Double(i) + 0.5) * Double.pi / 9
            let dir = pt(cos(a), sin(a))
            let side = pt(-dir.y, dir.x) * 5
            let reach: CGFloat = i % 2 == 0 ? 100 : 76
            fill(g, Path {
                $0.addLines([
                    pt(sun.x + dir.x * 40 + side.x, sun.y + dir.y * 40 + side.y),
                    pt(sun.x + dir.x * reach, sun.y + dir.y * reach),
                    pt(sun.x + dir.x * 40 - side.x, sun.y + dir.y * 40 - side.y),
                ])
                $0.closeSubpath()
            }, gold.opacity(0.5))
        }
        circleFill(g, gold, 32, sun)
        circleFill(g, goldLight.opacity(0.6), 24, sun)
        let cloudColor = dark ? palette.card.mix(gold, 0.3) : Color.white.opacity(0.85)
        cloud(g, pt(236, 50), 1.1, cloudColor)
        cloud(g, pt(46, 64), 0.8, cloudColor)
        hills(g, [pt(0, 146), pt(60, 130), pt(124, 150), pt(196, 124), pt(260, 140), pt(300, 132)], teal.mix(palette.background, 0.45))
        hills(g, [pt(0, 166), pt(70, 150), pt(150, 168), pt(230, 152), pt(300, 164)], teal)
        mosque(g, pt(232, 156), 0.95, tealDark)
        minaret(g, 262, 158, 50, 7, tealDark, tealDark)
        hills(g, [pt(0, 186), pt(80, 174), pt(170, 190), pt(250, 178), pt(300, 186)], tealDark)
        palm(g, pt(34, 186), 42, -4, tealDark)
        palm(g, pt(58, 190), 30, 5, tealDark)
    }

    func noon(_ g: GraphicsContext) {
        verticalGradient(g, CGRect(x: 0, y: 0, width: 300, height: 200), [
            dark ? palette.background.mix(teal, 0.45) : Color.white.mix(teal, 0.3),
            dark ? palette.background.mix(teal, 0.15) : palette.background.mix(teal, 0.06),
        ])
        let sun = pt(150, 42)
        // A beam falling straight down marks the sun at its highest point.
        g.fill(
            Path { $0.addLines([pt(138, 60), pt(162, 60), pt(196, 172), pt(104, 172)]); $0.closeSubpath() },
            with: .linearGradient(Gradient(colors: [goldLight.opacity(0.45), goldLight.opacity(0)]), startPoint: pt(0, 60), endPoint: pt(0, 172))
        )
        glow(g, sun, 90, gold)
        for i in 0..<12 {
            let a = Double(i) * Double.pi / 6
            let dir = pt(cos(a), sin(a))
            line(g, gold, 3.5, sun + dir * 28, sun + dir * 38)
        }
        circleFill(g, gold, 22, sun)
        circleFill(g, goldLight.opacity(0.6), 15, sun)
        let cloudColor = dark ? palette.card.mix(palette.subtitle, 0.3) : Color.white
        cloud(g, pt(58, 54), 1, cloudColor)
        cloud(g, pt(246, 70), 0.85, cloudColor)
        // Ground.
        rect(g, palette.card.mix(gold, dark ? 0.15 : 0.25), 0, 170, 300, 30)
        palm(g, pt(46, 174), 46, -3, teal)
        palm(g, pt(256, 174), 46, 3, teal)
        // Mosque directly beneath the sun.
        minaret(g, 100, 172, 68, 10, stone, teal)
        minaret(g, 200, 172, 68, 10, stone, teal)
        rect(g, stone, 112, 134, 76, 38)
        rect(g, stone, 124, 128, 52, 8)
        var dome = Path()
        dome.move(to: pt(126, 130))
        dome.addCurve(to: pt(150, 92), control1: pt(124, 108), control2: pt(142, 104))
        dome.addCurve(to: pt(174, 130), control1: pt(158, 104), control2: pt(176, 108))
        dome.closeSubpath()
        fill(g, dome, teal)
        line(g, gold, 1.4, pt(150, 92), pt(150, 84))
        crescent(g, pt(150, 80), 3.2, gold)
        var door = Path()
        door.move(to: pt(141, 172))
        door.addLine(to: pt(141, 156))
        door.addQuadCurve(to: pt(150, 146), control: pt(141, 148))
        door.addQuadCurve(to: pt(159, 156), control: pt(159, 148))
        door.addLine(to: pt(159, 172))
        door.closeSubpath()
        fill(g, door, tealDark)
        for wx in [120.0, 170] { roundRect(g, tealDark, wx - 3.5, 146, 7, 12, 3.5) }
        // The shortest shadow of the day, right under the building.
        fill(g, Path(ellipseIn: CGRect(x: 150 - 48, y: 173 - 2.5, width: 96, height: 5)), Color.black.opacity(dark ? 0.35 : 0.14))
    }

    func sunset(_ g: GraphicsContext) {
        let horizon: CGFloat = 140
        verticalGradient(
            g, CGRect(x: 0, y: 0, width: 300, height: horizon),
            [tealDark.mix(.black, dark ? 0.35 : 0.05), wood.mix(gold, 0.35), gold.mix(goldLight, 0.3)],
            [0, 0.62, 1]
        )
        for star in [pt(30, 26), pt(84, 18), pt(120, 34), pt(250, 22)] { circleFill(g, goldLight, 1.3, star) }
        crescent(g, pt(54, 38), 8, goldLight)
        let sun = pt(196, horizon)
        glow(g, sun, 110, gold)
        circleFill(g, gold.mix(goldLight, 0.2), 34, sun)
        for r in [CGRect(x: 46, y: 92, width: 92, height: 6), CGRect(x: 178, y: 84, width: 84, height: 6), CGRect(x: 150, y: 104, width: 66, height: 5)] {
            roundRect(g, goldLight.opacity(0.45), r.minX, r.minY, r.width, r.height, 3)
        }
        hills(g, [pt(0, 134), pt(90, 122), pt(160, 138), pt(300, 139)], tealDark.mix(wood, 0.45).opacity(0.85), bottom: horizon)
        // Water with the sun's reflection.
        verticalGradient(g, CGRect(x: 0, y: horizon, width: 300, height: 200 - horizon), [tealDark.mix(gold, 0.3), tealDark.mix(.black, 0.3)])
        for i in 0..<6 {
            let w = 64 - CGFloat(i) * 10
            let y = horizon + 6 + CGFloat(i) * 7
            line(g, goldLight.opacity(0.8 - Double(i) * 0.11), 2.4, pt(sun.x - w / 2, y), pt(sun.x + w / 2, y))
        }
        // Shore with a mosque silhouette.
        hills(g, [pt(0, 148), pt(70, 144), pt(130, 146), pt(150, 156)], silhouette, bottom: 162)
        rect(g, silhouette, 0, 156, 150, 6)
        mosque(g, pt(70, 148), 1.3, silhouette)
        for wx in [60.0, 70, 80] { roundRect(g, goldLight, wx - 2, 136, 4, 8, 2) }
        minaret(g, 116, 150, 66, 8, silhouette, silhouette)
        palm(g, pt(22, 152), 46, -4, silhouette)
        palm(g, pt(138, 154), 34, 4, silhouette)
    }

    /// The sun breaking over the hills, rays rising, with a mosque on the skyline.
    func mosqueScene(_ g: GraphicsContext) {
        let sun = pt(206, 118)
        glow(g, sun, 50, gold)
        circleFill(g, gold.mix(goldLight, 0.25), 22, sun)
        roundRect(g, goldLight.opacity(0.8), 160, 124, 44, 4, 2)
        hills(g, [pt(120, 200), pt(170, 170), pt(232, 162), pt(300, 150)], teal.mix(palette.background, 0.35))
        // Mosque body.
        rect(g, stone, 194, 146, 62, 40)
        rect(g, stone, 200, 138, 50, 9)
        rect(g, tealDark, 198, 136, 54, 3)
        var dome = Path()
        dome.move(to: pt(202, 137))
        dome.addCurve(to: pt(225, 92), control1: pt(198, 112), control2: pt(218, 108))
        dome.addCurve(to: pt(248, 137), control1: pt(232, 108), control2: pt(252, 112))
        dome.closeSubpath()
        fill(g, dome, teal)
        line(g, gold, 1.4, pt(225, 92), pt(225, 84))
        crescent(g, pt(225, 80), 3.2, gold)
        for wx in [206.0, 214, 236, 244] { roundRect(g, gold, wx - 2, 140, 4, 6, 2) }
        func arch(_ l: CGFloat, _ r: CGFloat, _ springY: CGFloat, _ peak: CGFloat, _ ctrlY: CGFloat) -> Path {
            var p = Path()
            p.move(to: pt(l, 186))
            p.addLine(to: pt(l, springY))
            p.addQuadCurve(to: pt((l + r) / 2, peak), control: pt(l, ctrlY))
            p.addQuadCurve(to: pt(r, springY), control: pt(r, ctrlY))
            p.addLine(to: pt(r, 186))
            p.closeSubpath()
            return p
        }
        fill(g, arch(216, 234, 166, 152, 156), tealDark)
        fill(g, arch(220, 230, 168, 158, 161), goldLight)
        minaret(g, 276, 186, 116, 14, stone, teal)
        rect(g, goldLight, 273.5, 98, 5, 9)
        palm(g, pt(182, 190), 62, -6, tealDark)
        palm(g, pt(262, 192), 70, 8, teal)
        hills(g, [pt(110, 200), pt(170, 182), pt(240, 190), pt(300, 184)], gold.mix(palette.background, 0.25))
        hills(g, [pt(210, 200), pt(256, 188), pt(300, 194)], tealDark)
    }
}
