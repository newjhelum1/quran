import RafeeqCore
import SwiftUI

/// Ramadan 2027: the app icon, the splash, onboarding and the first note wear the Ramadan
/// night sky (a dawn sky in light mode), lantern, crescent and ribbon. After Eid ul-Fitr set
/// this to false, and ASSETCATALOG_COMPILER_APPICON_NAME in project.yml back to AppIcon.
enum Ramadan {
    static let on = true
}

/// The skies behind the splash, onboarding and the first note: Ramadan's or the everyday
/// one, each in a dark and a light version that follow the app's theme.
struct SkyColors {
    let top: Color
    let middle: Color
    let bottom: Color
    /// Stars, the crescent and its glow.
    let star: Color
    let moon: Color
    /// The calligraphy and words over the sky.
    let ink: Color
    let inkSoft: Color

    static func of(dark: Bool) -> SkyColors {
        switch (Ramadan.on, dark) {
        case (true, true):
            SkyColors(top: Color(hex: 0x1D2C55), middle: Color(hex: 0x122247), bottom: Color(hex: 0x033736),
                      star: Color(hex: 0xF2D98F), moon: Color(hex: 0xF2D98F), ink: Color(hex: 0xF5E5C8), inkSoft: Color(hex: 0xF5E5C8, opacity: 0.6))
        case (true, false):
            SkyColors(top: Color(hex: 0xFFFBF1), middle: Color(hex: 0xF8ECCF), bottom: Color(hex: 0xDCEBE3),
                      star: Color(hex: 0xC9A75A), moon: Color(hex: 0xD9A93F), ink: Color(hex: 0x033736), inkSoft: Color(hex: 0x033736, opacity: 0.6))
        case (false, true):
            SkyColors(top: Color(hex: 0x0B4A47), middle: Color(hex: 0x033736), bottom: Color(hex: 0x022B2A),
                      star: Color(hex: 0xF2D98F), moon: Color(hex: 0xF2D98F), ink: Color(hex: 0xF5E5C8), inkSoft: Color(hex: 0xF5E5C8, opacity: 0.6))
        case (false, false):
            SkyColors(top: Color(hex: 0xFFFBF1), middle: Color(hex: 0xF6EBD3), bottom: Color(hex: 0xE9DDBF),
                      star: Color(hex: 0xC9A75A), moon: Color(hex: 0xD9A93F), ink: Color(hex: 0x033736), inkSoft: Color(hex: 0x033736, opacity: 0.6))
        }
    }
}

private struct SkyStar {
    let x, y, size, phase: CGFloat
}

/// Kotlin's Random is not reproducible here; a small fixed generator places the stars.
private func makeStars(_ count: Int, seed start: UInt64, height: CGFloat) -> [SkyStar] {
    var seed = start
    func next() -> CGFloat {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat(seed >> 40) / CGFloat(1 << 24)
    }
    return (0..<count).map { _ in SkyStar(x: next(), y: next() * height, size: next() < 0.25 ? 1.6 : 1, phase: next()) }
}

private let skyStars = makeStars(46, seed: 1448, height: 0.62)

/**
 * A full-screen sky: a gradient, twinkling stars and, in Ramadan, a glowing crescent and a
 * lantern swaying on its string from the top. [top] is the status bar's height.
 */
struct EventSky: View {
    var top: CGFloat = 0
    var decorations = true
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let sky = SkyColors.of(dark: p.dark)
        let rtl = language.rtl
        ZStack(alignment: rtl ? .topTrailing : .topLeading) {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { timeline in
                let t = still ? 0.25 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 9) / 9
                Canvas { g, size in
                    g.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                        Gradient(stops: [.init(color: sky.top, location: 0), .init(color: sky.middle, location: 0.45), .init(color: sky.bottom, location: 1)]),
                        startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)
                    ))
                    // Fewer, fainter stars in the everyday sky.
                    let stars = Ramadan.on ? skyStars : Array(skyStars.prefix(24))
                    for s in stars {
                        let tw = 0.5 + 0.5 * sin((t * 3 + Double(s.phase)) * 2 * .pi)
                        let r = s.size * (0.8 + 0.5 * tw)
                        let alpha = (Ramadan.on ? 0.15 + 0.55 * tw : 0.1 + 0.35 * tw) * (p.dark ? 1 : 0.8)
                        g.fill(Path(ellipseIn: CGRect(x: s.x * size.width - r, y: s.y * size.height - r, width: r * 2, height: r * 2)),
                               with: .color(sky.star.opacity(alpha)))
                    }
                    guard Ramadan.on, decorations else { return }
                    Crescent.draw(&g, center: CGPoint(x: rtl ? 64 : size.width - 64, y: top + 84), radius: 26, sky: sky)
                    // The lantern's string, from the top of the screen down to where it swings.
                    let x: CGFloat = rtl ? size.width - 52 : 52
                    g.stroke(Path { $0.move(to: CGPoint(x: x, y: 0)); $0.addLine(to: CGPoint(x: x, y: top)) },
                             with: .color(Color(hex: 0xC9A75A)), lineWidth: 1.6)
                }
            }
            if Ramadan.on, decorations {
                SwayingLantern()
                    .frame(width: 48, height: 132)
                    .padding(.horizontal, 28)
                    .padding(.top, top)
            }
        }
        .ignoresSafeArea()
    }
}

enum Crescent {
    /// A crescent with a soft glow around it.
    static func draw(_ g: inout GraphicsContext, center c: CGPoint, radius r: CGFloat, sky: SkyColors) {
        g.fill(Path(ellipseIn: CGRect(x: c.x - r * 2.6, y: c.y - r * 2.6, width: r * 5.2, height: r * 5.2)),
               with: .radialGradient(Gradient(colors: [sky.moon.opacity(0.3), .clear]), center: c, startRadius: 0, endRadius: r * 2.6))
        var moon = g
        moon.clip(to: Path(ellipseIn: CGRect(x: c.x - r * 0.46, y: c.y - r * 1.18, width: r * 1.76, height: r * 1.76)), options: .inverse)
        moon.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(sky.moon))
    }
}

/// The Home banner's lantern, swaying from its top and flickering.
struct SwayingLantern: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var swing = false
    @State private var flicker = false

    var body: some View {
        Lantern(glow: still ? 1 : (flicker ? 1 : 0.75))
            .rotationEffect(.degrees(still ? 0 : (swing ? 5 : -5)), anchor: .top)
            .onAppear {
                guard !still else { return }
                withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { swing = true }
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { flicker = true }
            }
    }
}

/// The Ramadan icon's ribbon: a gold band with folded tails behind it.
struct RamadanRibbon: View {
    let text: String
    var scale: CGFloat = 1

    var body: some View {
        Txt(text, 16 * scale, Color(hex: 0x03312F), .bold, family: .sans, lines: 1, tracking: 1.4 * scale)
            .environment(\.appLanguage, .english)
            .padding(.horizontal, 18 * scale)
            .padding(.vertical, 8 * scale)
            .background {
                GeometryReader { geo in
                    let w = geo.size.width, h = geo.size.height
                    let drop = h * 0.24, out = h * 0.5, inset = h * 0.27, notch = h * 0.27
                    Canvas { g, _ in
                        g.translateBy(x: out, y: 0)
                        func tail(_ left: Bool) -> Path {
                            let x0 = left ? -out : w + out
                            let x1 = left ? inset : w - inset
                            let n = left ? notch : -notch
                            return Path { p in
                                p.addLines([CGPoint(x: x0, y: drop), CGPoint(x: x1, y: drop), CGPoint(x: x1, y: h + drop),
                                            CGPoint(x: x0, y: h + drop), CGPoint(x: x0 + n, y: drop + h / 2)])
                                p.closeSubpath()
                            }
                        }
                        g.fill(tail(true), with: .color(Color(hex: 0x9C7B35)))
                        g.fill(tail(false), with: .color(Color(hex: 0x9C7B35)))
                        g.fill(Path { $0.addLines([CGPoint(x: 0, y: h), CGPoint(x: inset, y: h + drop), CGPoint(x: inset, y: h)]); $0.closeSubpath() }, with: .color(Color(hex: 0x6E5524)))
                        g.fill(Path { $0.addLines([CGPoint(x: w, y: h), CGPoint(x: w - inset, y: h + drop), CGPoint(x: w - inset, y: h)]); $0.closeSubpath() }, with: .color(Color(hex: 0x6E5524)))
                        g.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: .color(Color(hex: 0xD7B867)))
                    }
                    .frame(width: w + out * 2, height: h + drop)
                    .offset(x: -out)
                }
            }
            .padding(.horizontal, 28 * scale)
            .padding(.vertical, 6 * scale)
    }
}

/**
 * The logo taken apart: the calligraphy, and in Ramadan the ribbon under it, fading in one
 * after the other over a sky card with its own lantern, crescent and stars when [card] is set
 * (the first note), or straight over a screen that already has the sky (onboarding).
 */
struct Emblem: View {
    var width: CGFloat = 200
    var card = false
    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var shown = 0

    var body: some View {
        let sky = SkyColors.of(dark: p.dark)
        let calligraphyHeight = width * 0.56
        VStack(spacing: width * 0.07) {
            CalligraphyMark(color: sky.ink)
                .frame(width: calligraphyHeight * 401 / 311, height: calligraphyHeight)
                .shown(shown >= 1, still)
            if Ramadan.on {
                RamadanRibbon(text: tr("ramadanBadge"), scale: width / 260)
                    .shown(shown >= 2, still)
            }
        }
        .padding(.top, card ? width * 0.3 : 0)
        .padding(.bottom, card ? width * 0.32 : 0)
        .frame(maxWidth: card ? .infinity : nil)
        .background {
            if card {
                EmblemSky(sky: sky, shown: shown)
                    // Into the sheet's own colour, no hard edge.
                    .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.5), .init(color: .clear, location: 1)],
                                         startPoint: .top, endPoint: .bottom))
            }
        }
        .onAppear {
            if still { shown = 4; return }
            for step in 1...4 {
                withAnimation(.easeOut(duration: 0.6).delay(0.15 + Double(step) * 0.22)) { shown = step }
            }
        }
    }
}

private extension View {
    /// Fades and rises in when [on].
    func shown(_ on: Bool, _ still: Bool) -> some View {
        opacity(on ? 1 : 0).offset(y: on || still ? 0 : 10).scaleEffect(on || still ? 1 : 0.94)
    }
}

/// The first note's sky card: gradient, stars, and in Ramadan a crescent and a lantern.
private struct EmblemSky: View {
    let sky: SkyColors
    let shown: Int

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { g, size in
                g.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                    Gradient(stops: [.init(color: sky.top, location: 0), .init(color: sky.middle, location: 0.5), .init(color: sky.bottom, location: 1)]),
                    startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)
                ))
                for s in skyStars.prefix(26) {
                    g.fill(Path(ellipseIn: CGRect(x: s.x * size.width - s.size, y: s.y * 1.4 * size.height - s.size, width: s.size * 2, height: s.size * 2)),
                           with: .color(sky.star.opacity(0.55)))
                }
            }
            .opacity(shown >= 1 ? 1 : 0.6)
            if Ramadan.on {
                Canvas { g, size in
                    Crescent.draw(&g, center: CGPoint(x: size.width - 48, y: 48), radius: 20, sky: sky)
                }
                .opacity(shown >= 3 ? 1 : 0)
                SwayingLantern()
                    .frame(width: 30, height: 82)
                    .padding(.leading, 24)
                    .opacity(shown >= 4 ? 1 : 0)
            }
        }
    }
}
