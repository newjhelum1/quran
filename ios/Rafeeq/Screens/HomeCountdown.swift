import RafeeqCore
import SwiftUI

/// The banner's full height; Home folds it away as the list scrolls.
let countdownHeight: CGFloat = 124

/// The countdown's sky: a night in dark mode, a dawn in light mode. The app bar takes
/// `top` above the banner, and the slim bar on other screens wears the same colours.
struct CountdownColors {
    let top, middle, bottom, star, moon, ink, inkSoft: Color
    /// How strongly the numbers glow, and how bright the stars twinkle.
    let glow, twinkle: Double

    static let night = CountdownColors(
        top: Color(hex: 0x0C1A36), middle: Color(hex: 0x1D2C55), bottom: Color(hex: 0x3A3560),
        star: .white, moon: Color(hex: 0xF6DC9B), ink: Color(hex: 0xFBEBC4), inkSoft: Color(hex: 0xE9CF93), glow: 0.55, twinkle: 0.2
    )
    static let dawn = CountdownColors(
        top: Color(hex: 0xFFF7E6), middle: Color(hex: 0xF8E7C3), bottom: Color(hex: 0xF0D7A8),
        star: Color(hex: 0xB98F3A), moon: Color(hex: 0xD9A93F), ink: Color(hex: 0x0B4A47), inkSoft: Color(hex: 0x8C6A26), glow: 0.25, twinkle: 0.35
    )

    static func of(dark: Bool) -> CountdownColors { dark ? night : dawn }
}

extension Countdown.State {
    /// "Ramadan begins in", or the greeting once it has begun.
    var titleKey: String {
        switch occasion.kind {
        case .ramadan: greeting ? "greetRamadan" : "countdownRamadan"
        case .eidUlFitr: greeting ? "greetEid" : "countdownEidUlFitr"
        case .eidUlAdha: greeting ? "greetEid" : "countdownEidUlAdha"
        }
    }
}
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
    @Environment(\.palette) private var p

    private var sky: CountdownColors { .of(dark: p.dark) }

    var body: some View {
        let rtl = direction == .rightToLeft
        let sky = sky
        ZStack {
            LinearGradient(stops: [.init(color: sky.top, location: 0), .init(color: sky.middle, location: 0.6), .init(color: sky.bottom, location: 1)], startPoint: .top, endPoint: .bottom)
            TimelineView(.animation(paused: still)) { timeline in
                let seconds = timeline.date.timeIntervalSinceReferenceDate
                let t = still ? 0.25 : seconds.truncatingRemainder(dividingBy: 12) / 12
                Canvas { ctx, size in
                    for s in stars {
                        let tw = 0.5 + 0.5 * sin((t * 4 + s.phase) * 2 * .pi)
                        let r = s.size * (0.7 + 0.5 * tw)
                        ctx.fill(Path(ellipseIn: CGRect(x: s.x * size.width - r, y: s.y * size.height - r, width: r * 2, height: r * 2)), with: .color(sky.star.opacity(sky.twinkle * tw)))
                    }
                    // The sky is drawn left to right; the moon sits at the trailing end.
                    let r: CGFloat = 14
                    let c = CGPoint(x: rtl ? 32 : size.width - 32, y: 30)
                    let glowR = r * 2.4
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: c.x - glowR, y: c.y - glowR, width: glowR * 2, height: glowR * 2)),
                        with: .radialGradient(Gradient(colors: [sky.moon.opacity(0.35), .clear]), center: c, startRadius: 0, endRadius: glowR)
                    )
                    let disc = CGPath(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2), transform: nil)
                    let bc = CGPoint(x: c.x - r * 0.48, y: c.y - r * 0.22)
                    let bite = CGPath(ellipseIn: CGRect(x: bc.x - r * 0.92, y: bc.y - r * 0.92, width: r * 1.84, height: r * 1.84), transform: nil)
                    ctx.fill(Path(disc.subtracting(bite)), with: .color(sky.moon))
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

    @ViewBuilder private var content: some View {
        if let left = state.leftMillis {
            VStack(spacing: 4) {
                Txt(tr(state.titleKey).uppercased(), 11, sky.inkSoft, .medium, align: .center, tracking: 1.6).opacity(0.9)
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
            Txt(tr(state.titleKey), 30, sky.ink, .semibold, align: .center)
                .shadow(color: sky.moon.opacity(sky.glow), radius: 12)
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
    @Environment(\.palette) private var p

    var body: some View {
        let sky = CountdownColors.of(dark: p.dark)
        let text = pad && value < 10 ? localNumber(0) + localNumber(value) : localNumber(value)
        VStack(spacing: 0) {
            // Only the digits that change roll, down as the time runs out, quick and blurred in motion.
            Text(text)
                .font(AppFont.sans(30, .semibold))
                .monospacedDigit()
                .foregroundStyle(sky.ink)
                .lineLimit(1)
                .shadow(color: sky.moon.opacity(sky.glow), radius: 12)
                .contentTransition(still ? .identity : .numericText(countsDown: true))
                .animation(still ? nil : .snappy(duration: 0.32, extraBounce: 0.12), value: value)
            Txt(tr(label).uppercased(), 10, sky.ink.opacity(0.7), lines: 1, tracking: 1.2)
        }
        .frame(width: 54)
    }
}

private struct Colon: View {
    let alpha: Double
    @Environment(\.palette) private var p

    var body: some View {
        Txt(":", 26, CountdownColors.of(dark: p.dark).ink.opacity(alpha)).padding(.top, 2).animation(.easeInOut(duration: 0.3), value: alpha)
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

/// The countdown's dates, worked out once a day rather than every second.
@MainActor
final class OccasionCache {
    private var key: String?
    private var cached: [Countdown.Occasion] = []

    func occasions(_ location: UserLocation?, _ date: LocalDate, _ s: RafeeqCore.Settings, _ config: String) -> [Countdown.Occasion] {
        let k = "\(String(describing: location))|\(date)|\(s.calcMethod)|\(s.asrMethod)|\(s.highLatitude)|\(s.hijriCorrection)|\(config)"
        if k != key {
            key = k
            cached = Countdown.occasions(today: date, correction: s.hijriCorrection, config: config) { d in
                guard let location else { return d.atTime(18, 0) }
                let day = PrayerDay.of(location, d, s.calcMethod, s.asrMethod, s.highLatitude)
                return day.local(day.today.maghrib)
            }
        }
        return cached
    }
}

/// The height of the slim countdown bar under other screens' app bars.
let countdownStripHeight: CGFloat = 34

/// Home's countdown, slim: a bar of the same sky under the app bar of every other screen,
/// with a crescent, what is coming and the time left. Hidden when nothing is near.
struct CountdownStrip: View {
    @Environment(Features.self) private var features
    @State private var cache = OccasionCache()

    var body: some View {
        TimelineView(.periodic(from: Date(timeIntervalSinceReferenceDate: 0), by: 1)) { _ in
            let now = LocalDateTime.now()
            let s = RafeeqCore.Settings.shared
            if let state = Countdown.at(now, cache.occasions(s.location, now.date, s, features.homeCountdown)) {
                // A tap opens the countdown's sheet: big or slim, and Customize Home.
                CountdownStripBar(state: state).pressable { CountdownSheet.shared.show() }
            }
        }
    }
}

/// The slim bar itself; Home's banner turns into it as it folds away.
struct CountdownStripBar: View {
    let state: Countdown.State
    @Environment(\.palette) private var p

    var body: some View {
        let sky = CountdownColors.of(dark: p.dark)
        HStack(spacing: 8) {
            Canvas { ctx, size in
                let r = min(size.width, size.height) / 2
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                let disc = CGPath(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2), transform: nil)
                let bc = CGPoint(x: c.x - r * 0.48, y: c.y - r * 0.22)
                let bite = CGPath(ellipseIn: CGRect(x: bc.x - r * 0.92, y: bc.y - r * 0.92, width: r * 1.84, height: r * 1.84), transform: nil)
                ctx.fill(Path(disc.subtracting(bite)), with: .color(sky.moon))
            }
            .frame(width: 13, height: 13)
            if let left = state.leftMillis {
                let secs = left / 1000
                Txt(tr(state.titleKey), 12, sky.inkSoft, .medium, lines: 1)
                Text("\(localNumber(secs / 86_400)) \(tr("countdownDays"))  \(two(secs % 86_400 / 3_600)):\(two(secs % 3_600 / 60)):\(two(secs % 60))")
                    .font(AppFont.sans(14, .semibold))
                    .monospacedDigit()
                    .foregroundStyle(sky.ink)
                    .lineLimit(1)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy(duration: 0.28), value: secs)
            } else {
                Txt(tr(state.titleKey), 14, sky.ink, .semibold, lines: 1)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: countdownStripHeight)
        .background {
            ZStack {
                LinearGradient(colors: [sky.top, sky.middle], startPoint: .top, endPoint: .bottom)
                Canvas { ctx, size in
                    for s in stars.prefix(18) {
                        let r = s.size
                        ctx.fill(Path(ellipseIn: CGRect(x: s.x * size.width - r, y: s.y / 0.78 * size.height - r, width: r * 2, height: r * 2)),
                                 with: .color(sky.star.opacity(sky.twinkle * (0.4 + 0.6 * s.phase))))
                    }
                }
            }
        }
    }

    private func two(_ v: Int) -> String { v < 10 ? localNumber(0) + localNumber(v) : localNumber(v) }
}
