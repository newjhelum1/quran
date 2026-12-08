import RafeeqCore
import SwiftUI

/// The banner's full height; Home folds it away as the list scrolls.
let countdownHeight: CGFloat = 124

/// The top of the sky; the app bar takes this colour above the banner.
let nightSkyTop = Color(hex: 0x0C1A36)
let nightInk = Color(hex: 0xFBEBC4)
private let skyMid = Color(hex: 0x1D2C55)
private let skyBottom = Color(hex: 0x3A3560)
private let moonGold = Color(hex: 0xF6DC9B)
private let inkSoft = Color(hex: 0xE9CF93)
private let lanternGold = Color(hex: 0xC9A75A)
private let lanternLine = Color(hex: 0xB88E3E)
private let lanternGlow = Color(hex: 0xF6C76B)

private struct Star {
    let x, y, size, phase: CGFloat
}

/// Kotlin's Random(1448) is not reproducible here; a small fixed generator places the stars.
private let stars: [Star] = {
    var seed: UInt64 = 1448
    func next() -> CGFloat {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat(seed >> 40) / CGFloat(1 << 24)
    }
    return (0..<40).map { _ in
        let x = next(), y = next() * 0.78
        return Star(x: x, y: y, size: next() < 0.2 ? 1.5 : 1, phase: next())
    }
}()

/// A night sky that grows out of the app bar: stars twinkle, the crescent glows, a
/// lantern sways and flickers, and the time left rolls up in gold. Once the occasion
/// begins it greets instead.
struct CountdownBanner: View {
    let state: Countdown.State
    let second: Int

    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        let rtl = direction == .rightToLeft
        ZStack {
            LinearGradient(stops: [.init(color: nightSkyTop, location: 0), .init(color: skyMid, location: 0.6), .init(color: skyBottom, location: 1)], startPoint: .top, endPoint: .bottom)
            TimelineView(.animation(paused: still)) { timeline in
                let seconds = timeline.date.timeIntervalSinceReferenceDate
                let t = still ? 0.25 : seconds.truncatingRemainder(dividingBy: 12) / 12
                Canvas { ctx, size in
                    for s in stars {
                        let tw = 0.5 + 0.5 * sin((t * 4 + s.phase) * 2 * .pi)
                        let r = s.size * (0.7 + 0.5 * tw)
                        ctx.fill(Path(ellipseIn: CGRect(x: s.x * size.width - r, y: s.y * size.height - r, width: r * 2, height: r * 2)), with: .color(.white.opacity(0.2 * tw)))
                    }
                    // The sky is drawn left to right; the moon sits at the trailing end.
                    let r: CGFloat = 14
                    let c = CGPoint(x: rtl ? 32 : size.width - 32, y: 30)
                    let glowR = r * 2.4
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: c.x - glowR, y: c.y - glowR, width: glowR * 2, height: glowR * 2)),
                        with: .radialGradient(Gradient(colors: [moonGold.opacity(0.35), .clear]), center: c, startRadius: 0, endRadius: glowR)
                    )
                    let disc = CGPath(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2), transform: nil)
                    let bc = CGPoint(x: c.x - r * 0.48, y: c.y - r * 0.22)
                    let bite = CGPath(ellipseIn: CGRect(x: bc.x - r * 0.92, y: bc.y - r * 0.92, width: r * 1.84, height: r * 1.84), transform: nil)
                    ctx.fill(Path(disc.subtracting(bite)), with: .color(moonGold))
                }
                .environment(\.layoutDirection, .leftToRight)
                // A lantern hanging at the leading edge, swaying and flickering.
                let swing = still ? 0 : 6 * sin(seconds * .pi / 2)
                let flicker = still ? 1 : 0.86 + 0.14 * sin(seconds * .pi / 1.1)
                Lantern(glow: flicker)
                    .frame(width: 30, height: 76)
                    .rotationEffect(.degrees(swing), anchor: .top)
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            content.padding(.horizontal, 44)
        }
        .frame(height: countdownHeight)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 26, bottomTrailingRadius: 26))
    }

    private var titleKey: String {
        switch state.occasion.kind {
        case .ramadan: state.greeting ? "greetRamadan" : "countdownRamadan"
        case .eidUlFitr: state.greeting ? "greetEid" : "countdownEidUlFitr"
        case .eidUlAdha: state.greeting ? "greetEid" : "countdownEidUlAdha"
        }
    }

    @ViewBuilder private var content: some View {
        if let left = state.leftMillis {
            VStack(spacing: 4) {
                Txt(tr(titleKey).uppercased(), 11, inkSoft, .medium, align: .center, tracking: 1.6).opacity(0.9)
                let secs = left / 1000
                let colon = second % 2 == 0 || still ? 0.6 : 0.15
                HStack(alignment: .top, spacing: 0) {
                    TimePart(value: secs / 86_400, label: "countdownDays", pad: false)
                    Colon(alpha: colon)
                    TimePart(value: secs % 86_400 / 3_600, label: "countdownHours")
                    Colon(alpha: colon)
                    TimePart(value: secs % 3_600 / 60, label: "countdownMinutes")
                    Colon(alpha: colon)
                    TimePart(value: secs % 60, label: "countdownSeconds")
                }
            }
        } else {
            Txt(tr(titleKey), 30, nightInk, .semibold, align: .center)
                .shadow(color: moonGold.opacity(0.55), radius: 12)
                .frame(maxWidth: .infinity)
        }
    }
}

/// One number that rolls up into place when it changes.
private struct TimePart: View {
    let value: Int
    let label: String
    var pad = true
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let text = pad && value < 10 ? localNumber(0) + localNumber(value) : localNumber(value)
        VStack(spacing: 0) {
            Txt(text, 30, nightInk, .semibold, lines: 1, tabular: true)
                .shadow(color: moonGold.opacity(0.55), radius: 12)
                .id(text)
                .transition(still ? .identity : .asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .move(edge: .top).combined(with: .opacity)))
                .animation(Motion.easeOut(0.45), value: text)
            Txt(tr(label).uppercased(), 10, nightInk.opacity(0.7), lines: 1, tracking: 1.2)
        }
        .frame(width: 54)
    }
}

private struct Colon: View {
    let alpha: Double

    var body: some View {
        Txt(":", 26, nightInk.opacity(alpha)).padding(.top, 2).animation(.easeInOut(duration: 0.3), value: alpha)
    }
}

/// A hanging lantern (fanoos) drawn on a 44 × 110 grid.
struct Lantern: View {
    let glow: Double

    var body: some View {
        Canvas { ctx, size in
            let k = size.width / 44
            var g = ctx
            g.scaleBy(x: k, y: k)
            func line(_ color: Color, _ a: CGPoint, _ b: CGPoint, _ w: CGFloat) {
                g.stroke(Path { $0.move(to: a); $0.addLine(to: b) }, with: .color(color), lineWidth: w)
            }
            line(lanternGold, CGPoint(x: 22, y: 0), CGPoint(x: 22, y: 34), 1.5)
            g.fill(Path { $0.addLines([CGPoint(x: 14, y: 34), CGPoint(x: 30, y: 34), CGPoint(x: 27, y: 40), CGPoint(x: 17, y: 40)]); $0.closeSubpath() }, with: .color(lanternGold))
            let c = CGPoint(x: 22, y: 60)
            g.fill(
                Path(ellipseIn: CGRect(x: c.x - 30, y: c.y - 30, width: 60, height: 60)),
                with: .radialGradient(Gradient(colors: [lanternGlow.opacity(0.35 * glow), .clear]), center: c, startRadius: 0, endRadius: 30)
            )
            let body = Path { $0.addLines([CGPoint(x: 12, y: 40), CGPoint(x: 32, y: 40), CGPoint(x: 36, y: 70), CGPoint(x: 22, y: 82), CGPoint(x: 8, y: 70)]); $0.closeSubpath() }
            g.fill(body, with: .color(lanternGlow.opacity(0.9 * glow)))
            g.stroke(body, with: .color(lanternLine), lineWidth: 1.6)
            line(lanternLine.opacity(0.7), CGPoint(x: 22, y: 40), CGPoint(x: 22, y: 82), 1)
            line(lanternLine.opacity(0.7), CGPoint(x: 16, y: 40), CGPoint(x: 14, y: 70), 1)
            line(lanternLine.opacity(0.7), CGPoint(x: 28, y: 40), CGPoint(x: 30, y: 70), 1)
            g.fill(Path(ellipseIn: CGRect(x: 22 - 2.5, y: 86 - 2.5, width: 5, height: 5)), with: .color(lanternGold))
        }
    }
}
