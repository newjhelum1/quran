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

    /// A soft drop shadow under [path].
    func shadow(_ g: GraphicsContext, _ path: Path, blur: CGFloat = 6, offset: CGPoint = CGPoint(x: 0, y: 4)) {
        var g = g
        g.addFilter(.blur(radius: blur))
        g.translateBy(x: offset.x, y: offset.y)
        g.fill(path, with: .color(.black.opacity(dark ? 0.35 : 0.12)))
    }

    /// A leaf from [base], [length] long, turned by [angle] radians.
    func leaf(_ g: GraphicsContext, _ base: CGPoint, _ length: CGFloat, _ angle: CGFloat) {
        var g = g
        g.translateBy(x: base.x, y: base.y)
        g.rotate(by: .radians(angle))
        var p = Path()
        p.move(to: .zero)
        p.addQuadCurve(to: pt(length, 0), control: pt(length * 0.5, -length * 0.32))
        p.addQuadCurve(to: .zero, control: pt(length * 0.5, length * 0.32))
        p.closeSubpath()
        fill(g, p, tealDark)
        line(g, teal.opacity(0.7), 1, .zero, pt(length * 0.85, 0))
    }

    /// [g] turned by [radians] about [pivot].
    func rotated(_ g: GraphicsContext, _ radians: CGFloat, _ pivot: CGPoint) -> GraphicsContext {
        var g = g
        g.translateBy(x: pivot.x, y: pivot.y)
        g.rotate(by: .radians(radians))
        g.translateBy(x: -pivot.x, y: -pivot.y)
        return g
    }

    /// [g] drawing only inside [path].
    func clipped(_ g: GraphicsContext, _ path: Path) -> GraphicsContext {
        var g = g
        g.clip(to: path)
        return g
    }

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

// ---------- Onboarding ----------

/// The onboarding illustrations.
enum OnboardingArt { case welcome, language, notifications, location, theme }

/// A 300 × 200 drawing scaled to fit, at most 300 tall.
struct OnboardingArtwork: View {
    let art: OnboardingArt
    @Environment(\.palette) private var palette

    var body: some View {
        let painter = Painter(c: ArtColors(palette: palette))
        Canvas { ctx, size in
            let s = min(size.width / 300, size.height / 200)
            var g = ctx
            g.translateBy(x: (size.width - 300 * s) / 2, y: (size.height - 200 * s) / 2)
            g.scaleBy(x: s, y: s)
            switch art {
            case .welcome, .language: painter.welcomeArt(g)
            case .notifications: painter.notificationsArt(g)
            case .location: painter.locationArt(g)
            case .theme: painter.themeArt(g)
            }
        }
        .aspectRatio(3 / 2, contentMode: .fit)
        .frame(maxHeight: 300)
    }
}

private func polygon(_ points: [CGPoint]) -> Path {
    Path { $0.addLines(points); $0.closeSubpath() }
}

private extension Painter {
    var cream: Color { c.cream }

    // Welcome: an open Quran on a rehal under three arches.

    func arch(_ left: CGFloat, _ right: CGFloat, _ spring: CGFloat, _ top: CGFloat, _ base: CGFloat) -> Path {
        let cx = (left + right) / 2, w = right - left
        var p = Path()
        p.move(to: pt(left, base))
        p.addLine(to: pt(left, spring))
        p.addCurve(to: pt(cx, top), control1: pt(left, spring - (spring - top) * 0.6), control2: pt(cx - w * 0.2, top + 10))
        p.addCurve(to: pt(right, spring), control1: pt(cx + w * 0.2, top + 10), control2: pt(right, spring - (spring - top) * 0.6))
        p.addLine(to: pt(right, base))
        p.closeSubpath()
        return p
    }

    func gate(_ g: GraphicsContext, _ left: CGFloat, _ right: CGFloat, _ spring: CGFloat, _ top: CGFloat, _ base: CGFloat) {
        let outer = arch(left, right, spring, top, base)
        shadow(g, outer)
        fill(g, outer, cream)
        strokePath(g, outer, creamDark, 1)
        fill(g, arch(left + 7, right - 7, spring + 3, top + 9, base), teal)
        fill(g, arch(left + 12, right - 12, spring + 6, top + 16, base), palette.background)
        strokePath(g, arch(left + 7, right - 7, spring + 3, top + 9, base), gold, 1)
        for x in [left, right - 9] {
            rect(g, gold, x - 1, spring, 11, 3)
            rect(g, gold, x - 1, base - 10, 11, 3)
            rect(g, tealDark, x - 1, base - 7, 11, 4)
        }
        let cx = (left + right) / 2
        rect(g, gold, cx - 1, top - 6, 2, 6)
        circleFill(g, gold, 3.2, pt(cx, top - 8))
    }

    func welcomeArt(_ g: GraphicsContext) {
        glow(g, pt(150, 100), 130, goldLight)
        gate(g, 48, 112, 88, 54, 158)
        gate(g, 188, 252, 88, 54, 158)
        gate(g, 92, 208, 72, 16, 150)

        // Hanging crescent.
        line(g, gold, 1, pt(150, 33), pt(150, 48))
        circleFill(g, gold, 1.8, pt(150, 49))
        glow(g, pt(150, 64), 24, gold)
        crescent(g, pt(148, 64), 13, gold)

        // Rehal: two crossed wooden boards.
        func board(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> Path {
            let dx = b.x - a.x, dy = b.y - a.y, length = hypot(dx, dy)
            let n = pt(-dy / length * t, dx / length * t)
            return polygon([a, b, b + n, a + n])
        }
        let back = board(pt(104, 128), pt(178, 194), 14)
        let front = board(pt(122, 194), pt(196, 128), 14)
        shadow(g, back)
        fill(g, back, c.woodDark)
        fill(g, front, wood)
        strokePath(g, front, gold.opacity(0.8), 1)

        // Book cover.
        let cover = polygon([pt(150, 142), pt(88, 130), pt(94, 104), pt(150, 114), pt(206, 104), pt(212, 130)])
        shadow(g, cover)
        fill(g, cover, tealDark)

        // Pages, slightly curled at the top edge.
        for sign: CGFloat in [1, -1] {
            var page = Path()
            page.move(to: pt(150, 136))
            page.addLine(to: pt(150 - 58 * sign, 124))
            page.addLine(to: pt(150 - 54 * sign, 96))
            page.addQuadCurve(to: pt(150, 106), control: pt(150 - 26 * sign, 92))
            page.closeSubpath()
            fill(g, page, cream)
            var frame = Path()
            frame.move(to: pt(150 - 8 * sign, 128))
            frame.addLine(to: pt(150 - 50 * sign, 119))
            frame.addLine(to: pt(150 - 47 * sign, 101))
            frame.addQuadCurve(to: pt(150 - 8 * sign, 108), control: pt(150 - 26 * sign, 98))
            frame.closeSubpath()
            strokePath(g, frame, teal, 1.2)
            strokePath(g, frame, gold, 0.5)
            let m = pt(150 - 28 * sign, 113)
            rect(rotated(g, .pi / 4, m), teal, m.x - 3.5, m.y - 3.5, 7, 7)
            circleFill(g, gold, 1.6, m)
        }
        line(g, creamDark, 1, pt(150, 106), pt(150, 136))

        // Bookmark ribbon.
        let ribbon = polygon([pt(146, 136), pt(154, 136), pt(154, 160), pt(150, 156), pt(146, 160)])
        fill(g, ribbon, teal)
        strokePath(g, ribbon, gold, 0.8)
    }

    // Notifications: a phone with prayer reminders, a bell and a clock.

    func appIcon(_ g: GraphicsContext, _ topLeft: CGPoint) {
        roundRect(g, tealDark, topLeft.x, topLeft.y, 22, 22, 6)
        let c = topLeft + pt(11, 17)
        var p = Path()
        p.move(to: pt(c.x - 7, c.y))
        p.addCurve(to: pt(c.x, c.y - 11), control1: pt(c.x - 7, c.y - 7), control2: pt(c.x - 1, c.y - 7))
        p.addCurve(to: pt(c.x + 7, c.y), control1: pt(c.x + 1, c.y - 7), control2: pt(c.x + 7, c.y - 7))
        p.closeSubpath()
        fill(g, p, cream)
        crescent(g, topLeft + pt(11, 4.5), 2.6, gold)
    }

    func notification(_ g: GraphicsContext, _ r: CGRect, _ dot: Color) {
        let shape = Path(roundedRect: r, cornerRadius: 9)
        shadow(g, shape, blur: 8)
        fill(g, shape, cream)
        let o = r.origin
        appIcon(g, o + pt(6, 6))
        line(g, creamDark, 4, o + pt(36, 12), o + pt(r.width * 0.62, 12))
        line(g, creamDark, 3, o + pt(36, 22), o + pt(r.width * 0.78, 22))
        circleFill(g, dot, 4, pt(r.maxX - 11, r.midY))
    }

    func bell(_ g: GraphicsContext, _ c: CGPoint, _ s: CGFloat, _ color: Color) {
        var g = g
        g.translateBy(x: c.x, y: c.y)
        g.scaleBy(x: s, y: s)
        var p = Path()
        p.move(to: pt(-12, 8))
        p.addCurve(to: pt(-9, -6), control1: pt(-10, 4), control2: pt(-10, -2))
        p.addCurve(to: pt(9, -6), control1: pt(-8, -14), control2: pt(8, -14))
        p.addCurve(to: pt(12, 8), control1: pt(10, -2), control2: pt(10, 4))
        p.closeSubpath()
        fill(g, p, color)
        roundRect(g, color, -14, 7, 28, 3.5, 2)
        circleFill(g, color, 3, pt(0, 12.5))
        circleFill(g, color, 2, pt(0, -13.5))
    }

    func notificationsArt(_ g: GraphicsContext) {
        glow(g, pt(150, 100), 135, gold)
        leaf(g, pt(120, 150), 40, -2.4)
        leaf(g, pt(118, 160), 34, -2.9)
        leaf(g, pt(186, 120), 30, -0.5)

        // Phone, tilted slightly.
        var phone = g
        phone.translateBy(x: 150, y: 100)
        phone.rotate(by: .radians(0.12))
        let body = Path(roundedRect: CGRect(x: -46, y: -89, width: 92, height: 178), cornerRadius: 18)
        shadow(phone, body, blur: 10)
        fill(phone, body, tealDark)
        let screen = Path(roundedRect: CGRect(x: -41.5, y: -84.5, width: 83, height: 169), cornerRadius: 13.5)
        fill(phone, screen, cream)
        let inside = clipped(phone, screen)
        mosque(inside, pt(-8, 70), 1, creamDark)
        mosque(inside, pt(24, 72), 0.6, creamDark)
        crescent(inside, pt(-6, 26), 4, gold)
        var hill = Path()
        hill.move(to: pt(-50, 72))
        hill.addQuadCurve(to: pt(8, 70), control: pt(-20, 58))
        hill.addQuadCurve(to: pt(50, 66), control: pt(30, 80))
        hill.addLine(to: pt(50, 92))
        hill.addLine(to: pt(-50, 92))
        hill.closeSubpath()
        fill(inside, hill, teal)
        roundRect(phone, tealDark, -15, -85, 30, 6, 3)
        bell(phone, pt(0, -56), 0.9, teal)
        line(phone, gold, 2, pt(-20, -62), pt(-25, -65))
        line(phone, gold, 2, pt(-21, -53), pt(-27, -53))
        line(phone, gold, 2, pt(20, -62), pt(25, -65))
        line(phone, gold, 2, pt(21, -53), pt(27, -53))
        line(phone, cream, 2, pt(-14, 80), pt(14, 80))

        notification(g, CGRect(x: 92, y: 52, width: 116, height: 34), gold)
        notification(g, CGRect(x: 118, y: 98, width: 116, height: 34), teal)

        // Golden bell on the left.
        glow(g, pt(66, 66), 34, gold)
        bell(rotated(g, -0.3, pt(66, 66)), pt(66, 66), 1.5, gold)
        line(g, gold, 2.5, pt(58, 32), pt(55, 24))
        line(g, gold, 2.5, pt(70, 31), pt(73, 23))

        crescent(g, pt(56, 118), 11, gold)
        sparkle(g, pt(40, 148), 6, gold)
        sparkle(g, pt(232, 34), 6, gold)
        sparkle(g, pt(262, 150), 7, gold)

        // Clock with a mosque.
        let clock = pt(254, 92)
        glow(g, clock, 40, gold)
        circleFill(g, gold, 25, clock)
        circleFill(g, cream, 21, clock)
        mosque(clipped(g, Path(ellipseIn: circle(clock, 21))), clock + pt(6, 21), 0.55, teal)
        for i in 0..<12 {
            let a = CGFloat(i) * .pi / 6
            let dir = pt(cos(a), sin(a))
            line(g, gold, 1.2, clock + dir * 16, clock + dir * 18.5)
        }
        line(g, gold, 1.8, clock, clock + pt(9, -10))
        line(g, gold, 1.8, clock, clock + pt(-4, -7))
        circleFill(g, gold, 2, clock)
    }

    // Location: a folded map, a pin, a route to a mosque and a compass.

    func mapCloud(_ g: GraphicsContext, _ c: CGPoint, _ s: CGFloat) {
        var p = Path()
        p.addEllipse(in: circle(c + pt(-9 * s, 2 * s), 7 * s))
        p.addEllipse(in: circle(c + pt(0, -3 * s), 9 * s))
        p.addEllipse(in: circle(c + pt(10 * s, 2 * s), 7 * s))
        p.addRoundedRect(in: CGRect(x: c.x - 16 * s, y: c.y, width: 33 * s, height: 9 * s), cornerSize: CGSize(width: 5 * s, height: 5 * s))
        shadow(g, p, blur: 4, offset: pt(0, 2))
        fill(g, p, dark ? creamDark : palette.background)
    }

    func locationArt(_ g: GraphicsContext) {
        glow(g, pt(150, 110), 140, gold)
        g.stroke(Path(ellipseIn: CGRect(x: 16, y: 66, width: 268, height: 104)), with: .color(gold.opacity(0.7)), lineWidth: 1.2)
        circleFill(g, gold, 3.5, pt(36, 104))
        circleFill(g, gold, 3.5, pt(270, 98))
        mapCloud(g, pt(68, 54), 1.1)
        mapCloud(g, pt(262, 132), 1)

        var map = Path()
        map.move(to: pt(52, 104))
        map.addQuadCurve(to: pt(150, 98), control: pt(110, 82))
        map.addQuadCurve(to: pt(256, 88), control: pt(200, 112))
        map.addLine(to: pt(244, 152))
        map.addQuadCurve(to: pt(140, 160), control: pt(190, 174))
        map.addQuadCurve(to: pt(38, 168), control: pt(90, 146))
        map.closeSubpath()
        shadow(g, map, blur: 8)
        fill(g, map, cream)
        let onMap = clipped(g, map)
        var river = Path()
        river.move(to: pt(120, 60))
        river.addCurve(to: pt(160, 190), control1: pt(150, 110), control2: pt(110, 130))
        river.addLine(to: pt(186, 190))
        river.addCurve(to: pt(146, 60), control1: pt(140, 130), control2: pt(178, 110))
        river.closeSubpath()
        fill(onMap, river, teal.opacity(0.85))
        fill(onMap, Path(ellipseIn: CGRect(x: 40, y: 140, width: 48, height: 26)), teal.opacity(0.7))
        strokePath(onMap, Path { $0.move(to: pt(40, 128)); $0.addQuadCurve(to: pt(250, 124), control: pt(120, 116)) }, gold, 1.2)
        strokePath(onMap, Path { $0.move(to: pt(200, 80)); $0.addQuadCurve(to: pt(196, 180), control: pt(214, 130)) }, gold, 1.2)
        g.stroke(map, with: .color(creamDark), lineWidth: 1.2)

        // Mosque on a green plot.
        fill(g, polygon([pt(196, 84), pt(250, 80), pt(246, 98), pt(198, 102)]), teal)
        rect(g, cream, 208, 64, 28, 28)
        fill(g, Path { $0.move(to: pt(210, 64)); $0.addCurve(to: pt(234, 64), control1: pt(210, 50), control2: pt(234, 50)); $0.closeSubpath() }, teal)
        rect(g, cream, 238, 44, 7, 48)
        fill(g, polygon([pt(237, 44), pt(241.5, 36), pt(246, 44)]), gold)
        crescent(g, pt(222, 47), 3, gold)
        crescent(g, pt(241.5, 32), 2.5, gold)
        fill(g, Path {
            $0.move(to: pt(217, 92))
            $0.addLine(to: pt(217, 82))
            $0.addQuadCurve(to: pt(227, 82), control: pt(222, 74))
            $0.addLine(to: pt(227, 92))
            $0.closeSubpath()
        }, gold)
        leaf(g, pt(202, 92), 14, -1.9)
        leaf(g, pt(202, 92), 14, -1.2)

        // Dashed route from pin to mosque.
        let route = Path { $0.move(to: pt(122, 126)); $0.addQuadCurve(to: pt(206, 104), control: pt(170, 132)) }
        g.stroke(route, with: .color(tealDark), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 4]))
        circleFill(g, gold, 3, pt(206, 104))

        // Main pin.
        g.stroke(Path(ellipseIn: CGRect(x: 83, y: 120, width: 54, height: 16)), with: .color(goldLight.opacity(0.8)), lineWidth: 1.4)
        fill(g, Path(ellipseIn: CGRect(x: 95, y: 122.5, width: 30, height: 9)), gold)
        var pin = Path()
        pin.move(to: pt(110, 124))
        pin.addCurve(to: pt(82, 64), control1: pt(98, 104), control2: pt(82, 86))
        pin.addArc(center: pt(110, 64), radius: 28, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
        pin.addCurve(to: pt(110, 124), control1: pt(138, 86), control2: pt(122, 104))
        pin.closeSubpath()
        glow(g, pt(110, 66), 48, teal)
        shadow(g, pin, blur: 8)
        fill(g, pin, teal)
        strokePath(g, Path { $0.move(to: pt(88, 58)); $0.addQuadCurve(to: pt(106, 38), control: pt(92, 42)) }, .white.opacity(0.35), 3)
        g.stroke(Path(ellipseIn: circle(pt(110, 64), 13)), with: .color(gold), lineWidth: 5)
        circleFill(g, goldLight.opacity(0.5), 9, pt(110, 64))

        // Compass.
        let compass = pt(64, 150)
        shadow(g, Path(ellipseIn: circle(compass, 22)))
        g.stroke(Path(ellipseIn: circle(compass + pt(0, -24), 4)), with: .color(gold), lineWidth: 2)
        circleFill(g, gold, 22, compass)
        circleFill(g, cream, 18, compass)
        for i in 0..<8 {
            let a = CGFloat(i) * .pi / 4
            let length: CGFloat = i % 2 == 0 ? 15 : 9
            let dir = pt(cos(a), sin(a))
            let side = pt(-dir.y, dir.x) * 2.5
            fill(g, polygon([compass + side, compass + dir * length, compass - side]), creamDark)
        }
        let needle = rotated(g, 0.6, compass)
        fill(needle, polygon([pt(compass.x - 3, compass.y), pt(compass.x, compass.y - 15), pt(compass.x + 3, compass.y)]), teal)
        fill(needle, polygon([pt(compass.x - 3, compass.y), pt(compass.x, compass.y + 15), pt(compass.x + 3, compass.y)]), gold)
        circleFill(g, tealDark, 2, compass)
        sparkle(g, pt(160, 40), 6, gold)
        sparkle(g, pt(46, 84), 5, gold)
    }

    // Theme: light, system and dark phones between a sun and a moon.

    func themePhone(_ g: GraphicsContext, _ center: CGPoint, _ angle: CGFloat, _ theme: Palette, castShadow: Bool = true) {
        let night = theme.dark
        let frame = theme.card.mix(theme.subtitle, 0.3)
        let wave = night ? theme.selectedCard : theme.accent
        var g = g
        g.translateBy(x: center.x, y: center.y)
        g.rotate(by: .radians(angle))
        let body = Path(roundedRect: CGRect(x: -42, y: -79, width: 84, height: 158), cornerRadius: 16)
        if castShadow { shadow(g, body, blur: 10) }
        fill(g, body, frame)
        fill(g, Path(roundedRect: CGRect(x: -39, y: -76, width: 78, height: 152), cornerRadius: 13), theme.background)
        roundRect(g, frame, -12, -72, 24, 6, 3)
        let hero = Path(roundedRect: CGRect(x: -33, y: -58, width: 66, height: 62), cornerRadius: 10)
        fill(g, hero, theme.card)
        let inHero = clipped(g, hero)
        fill(inHero, Path {
            $0.move(to: pt(-34, -14))
            $0.addQuadCurve(to: pt(6, -16), control: pt(-12, -28))
            $0.addQuadCurve(to: pt(34, -22), control: pt(22, -6))
            $0.addLine(to: pt(34, 6))
            $0.addLine(to: pt(-34, 6))
            $0.closeSubpath()
        }, wave.opacity(0.45))
        fill(inHero, Path {
            $0.move(to: pt(-34, -4))
            $0.addQuadCurve(to: pt(10, -6), control: pt(-10, -18))
            $0.addQuadCurve(to: pt(34, -8), control: pt(24, 2))
            $0.addLine(to: pt(34, 6))
            $0.addLine(to: pt(-34, 6))
            $0.closeSubpath()
        }, wave)
        if night {
            crescent(inHero, pt(16, -42), 7, gold)
            for star in [pt(-18, -46), pt(-6, -36), pt(2, -50)] { circleFill(inHero, goldLight, 1, star) }
        } else {
            circleFill(inHero, gold, 6, pt(16, -42))
        }
        for y: CGFloat in [12, 38] { roundRect(g, theme.card, -33, y, 66, 20, 8) }
        line(g, frame, 2, pt(-14, 72), pt(14, 72))
    }

    func themeArt(_ g: GraphicsContext) {
        glow(g, pt(150, 100), 140, gold)
        leaf(g, pt(84, 150), 32, 2.5)
        leaf(g, pt(86, 138), 28, -2.6)
        leaf(g, pt(216, 150), 32, 0.6)
        leaf(g, pt(214, 138), 28, -0.5)
        themePhone(g, pt(98, 104), -0.16, .light)
        themePhone(g, pt(202, 104), 0.16, .dark)
        glow(g, pt(150, 100), 70, goldLight)
        // The system phone is split down the middle: light on the left, dark on the right.
        let system = pt(150, 100)
        themePhone(g, system, 0, .light)
        themePhone(clipped(g, Path(CGRect(x: 150, y: 0, width: 150, height: 200))), system, 0, .dark, castShadow: false)
        g.stroke(Path(roundedRect: CGRect(x: 108, y: 21, width: 84, height: 158), cornerRadius: 16), with: .color(gold), lineWidth: 2)

        // Sun.
        let sun = pt(34, 84)
        glow(g, sun, 34, gold)
        for i in 0..<8 {
            let a = CGFloat(i) * .pi / 4
            let dir = pt(cos(a), sin(a))
            line(g, gold, 4, sun + dir * 17, sun + dir * 23)
        }
        circleFill(g, gold, 13, sun)
        circleFill(g, goldLight.opacity(0.7), 5, sun - pt(4, 4))
        circleFill(g, gold, 2.5, pt(30, 124))
        circleFill(g, gold, 2, pt(44, 136))

        // Moon.
        glow(g, pt(268, 104), 34, gold)
        crescent(g, pt(266, 106), 20, gold)
        sparkle(g, pt(258, 68), 7, gold)
        sparkle(g, pt(286, 140), 5, gold)
        circleFill(g, gold, 2, pt(246, 82))
    }
}
