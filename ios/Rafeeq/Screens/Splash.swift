import RafeeqCore
import SwiftUI

/// Ramadan 2027: the app icon, the logo and the splash wear the Ramadan night sky,
/// lantern, crescent and ribbon. Set to false after Eid ul-Fitr, and put the
/// plain icon back in AppIcon.appiconset.
enum Ramadan {
    static let on = true
}

/// The launch colour, the same green as the launch screen and the icon.
private let green = Color(hex: 0x033736)
private let cream = Color(hex: 0xF5E5C8)
private let skyTop = Color(hex: 0x1D2C55)
private let skyMid = Color(hex: 0x122247)
private let moonGold = Color(hex: 0xF2D98F)
private let ribbonGold = Color(hex: 0xD7B867)
private let ribbonTail = Color(hex: 0x9C7B35)
private let ribbonFold = Color(hex: 0x6E5524)
private let ribbonInk = Color(hex: 0x03312F)

/// The calligraphy's width over its height (splash_calligraphy.webp).
private let logoRatio: CGFloat = 401 / 311

private let calligraphy: UIImage? = Bundle.main.path(forResource: "splash_calligraphy", ofType: "webp").flatMap(UIImage.init(contentsOfFile:))

/**
 * The launch screen: the calligraphy springs in on the green, with the name, version
 * and "Powered by Sazen", then the whole of it fades into the app.
 */
struct Splash: View {
    let onDone: () -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.appLanguage) private var language
    @State private var enter: CGFloat = 0
    @State private var sky: Double = 0
    @State private var leave: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let logoHeight: CGFloat = 116
            let center = geo.size.height * 0.4
            ZStack(alignment: .top) {
                green
                if Ramadan.on {
                    RamadanSky(top: geo.safeAreaInsets.top, rtl: language.rtl, still: still).opacity(sky)
                }
                if let calligraphy {
                    Image(uiImage: calligraphy)
                        .resizable()
                        .frame(width: logoHeight * logoRatio, height: logoHeight)
                        .scaleEffect((1 + 0.08 * leave) * (0.86 + 0.14 * enter))
                        .opacity(Double(min(max(enter, 0), 1)))
                        .position(x: geo.size.width / 2, y: center)
                }
                VStack(spacing: 0) {
                    if Ramadan.on {
                        Ribbon(text: tr("ramadanBadge")).rise(enter, 0)
                            .padding(.bottom, 20)
                    }
                    Txt(tr("splashTagline"), 17, cream, .medium, align: .center)
                        .padding(.horizontal, 24)
                        .rise(enter, 0)
                    Txt(tr("splashVersion", appVersion), 12, cream.opacity(0.55), family: .sans, align: .center)
                        .padding(.top, 8)
                        .rise(enter, 1)
                }
                .frame(maxWidth: .infinity)
                .offset(y: center + logoHeight / 2 + 22)
                Txt(tr("poweredBySazen"), 12, cream.opacity(0.6), .medium, family: .sans, tracking: 1)
                    .rise(enter, 2)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 28)
            }
            .ignoresSafeArea()
        }
        .opacity(Double(1 - leave))
        .contentShape(Rectangle())
        .onTapGesture {}
        .task {
            if still {
                enter = 1
                sky = 1
            } else {
                withAnimation(.spring(response: 0.7, dampingFraction: 0.62)) { enter = 1 }
                withAnimation(.easeOut(duration: 0.45)) { sky = 1 }
            }
            try? await Task.sleep(for: .milliseconds(still ? 500 : 1250))
            let out = still ? 0.25 : 0.6
            withAnimation(.easeInOut(duration: out)) { leave = 1 }
            try? await Task.sleep(for: .seconds(out))
            onDone()
        }
    }

    private var appVersion: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "" }
}

private extension View {
    /// Fades and lifts in, a little after the one before it.
    func rise(_ enter: CGFloat, _ order: Int) -> some View {
        let t = min(max((enter - 0.15 * CGFloat(order)) / 0.7, 0), 1)
        return opacity(Double(t)).offset(y: 14 * (1 - t))
    }
}

/// The Ramadan icon's night: a sky over the green, twinkling stars, a crescent and a swaying lantern.
private struct RamadanSky: View {
    let top: CGFloat
    let rtl: Bool
    let still: Bool
    @State private var swing = false
    @State private var flicker = false

    private static let stars: [(x: CGFloat, y: CGFloat, size: CGFloat, phase: CGFloat)] = {
        var seed: UInt64 = 1448
        func next() -> CGFloat {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat(seed >> 40) / CGFloat(1 << 24)
        }
        return (0..<46).map { _ in (next(), next() * 0.62, next() < 0.25 ? 1.6 : 1, next()) }
    }()

    var body: some View {
        ZStack(alignment: rtl ? .topTrailing : .topLeading) {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { timeline in
                let t = still ? 0.25 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 9) / 9
                Canvas { g, size in
                    g.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                        Gradient(stops: [.init(color: skyTop, location: 0), .init(color: skyMid, location: 0.45), .init(color: green, location: 1)]),
                        startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)
                    ))
                    for s in Self.stars {
                        let tw = 0.5 + 0.5 * sin((t * 3 + Double(s.phase)) * 2 * .pi)
                        let r = s.size * (0.8 + 0.5 * tw)
                        g.fill(Path(ellipseIn: CGRect(x: s.x * size.width - r, y: s.y * size.height - r, width: r * 2, height: r * 2)),
                               with: .color(moonGold.opacity(0.15 + 0.55 * tw)))
                    }
                    let r: CGFloat = 26
                    let c = CGPoint(x: rtl ? 64 : size.width - 64, y: top + 84)
                    g.fill(Path(ellipseIn: CGRect(x: c.x - r * 2.6, y: c.y - r * 2.6, width: r * 5.2, height: r * 5.2)),
                           with: .radialGradient(Gradient(colors: [moonGold.opacity(0.3), .clear]), center: c, startRadius: 0, endRadius: r * 2.6))
                    var moon = g
                    moon.clip(to: Path(ellipseIn: CGRect(x: c.x - r * 0.46, y: c.y - r * 1.18, width: r * 1.76, height: r * 1.76)), options: .inverse)
                    moon.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(moonGold))
                    // The lantern's string, from the top of the screen down to where it swings.
                    let x: CGFloat = rtl ? size.width - 52 : 52
                    g.stroke(Path { $0.move(to: CGPoint(x: x, y: 0)); $0.addLine(to: CGPoint(x: x, y: top)) }, with: .color(Color(hex: 0xC9A75A)), lineWidth: 1.6)
                }
            }
            Lantern(glow: still ? 1 : (flicker ? 1 : 0.75))
                .frame(width: 48, height: 132)
                .rotationEffect(.degrees(still ? 0 : (swing ? 5 : -5)), anchor: .top)
                .padding(.horizontal, 28)
                .padding(.top, top)
        }
        .onAppear {
            guard !still else { return }
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { swing = true }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { flicker = true }
        }
    }
}

/// The Ramadan icon's ribbon: a gold band with folded tails behind it.
private struct Ribbon: View {
    let text: String

    var body: some View {
        Txt(text, 16, ribbonInk, .bold, lines: 1, tracking: 1.4)
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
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
                        g.fill(tail(true), with: .color(ribbonTail))
                        g.fill(tail(false), with: .color(ribbonTail))
                        g.fill(Path { $0.addLines([CGPoint(x: 0, y: h), CGPoint(x: inset, y: h + drop), CGPoint(x: inset, y: h)]); $0.closeSubpath() }, with: .color(ribbonFold))
                        g.fill(Path { $0.addLines([CGPoint(x: w, y: h), CGPoint(x: w - inset, y: h + drop), CGPoint(x: w - inset, y: h)]); $0.closeSubpath() }, with: .color(ribbonFold))
                        g.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: .color(ribbonGold))
                    }
                    .frame(width: w + out * 2, height: h + drop)
                    .offset(x: -out)
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 6)
    }
}
