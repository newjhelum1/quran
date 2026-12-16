import RafeeqCore
import SwiftUI

/// The banner's full height, the countdown and the day's dates under it; Home folds it away as the list scrolls.
let countdownHeight: CGFloat = 156
/// The countdown's part of the banner; the dates take the rest.
private let countdownPart: CGFloat = 116

/// The countdown's sky: a night with gold numbers, in light and dark mode alike. The app bar takes
/// `top` above the banner.
struct CountdownColors {
    let top, middle, bottom, star, moon, ink, inkSoft: Color
    /// How strongly the numbers glow, and how bright the stars twinkle.
    let glow, twinkle: Double
    /// The faint star pattern's colour and strength; the Quran app's only.
    var pattern: Color = .clear
    var patternOpacity: Double = 0

    static let night = CountdownColors(
        top: Color(hex: 0x0C1A36), middle: Color(hex: 0x1D2C55), bottom: Color(hex: 0x3A3560),
        star: .white, moon: Color(hex: 0xF6DC9B), ink: Color(hex: 0xFBEBC4), inkSoft: Color(hex: 0xE9CF93), glow: 0.55, twinkle: 0.2
    )
    // The Quran app's: its royal blue night, under its star pattern.
    static let quranNight = CountdownColors(
        top: Color(hex: 0x0B1A4F), middle: Color(hex: 0x17307E), bottom: Color(hex: 0x2A52BE),
        star: .white, moon: Color(hex: 0xF2D98F), ink: Color(hex: 0xFBEBC4), inkSoft: Color(hex: 0xE9CF93), glow: 0.55, twinkle: 0.2,
        pattern: Color(hex: 0xE8BE6A), patternOpacity: 0.1
    )
    /// The night sky in light mode too: the pale dawn washed out against the grouped background.
    static func of(dark: Bool) -> CountdownColors {
        Brand.quran ? quranNight : night
    }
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

/// Home's sky, one piece from the top of the screen down past the banner: a plain gradient
/// with a lantern swaying and flickering on its string from the top edge, beside the countdown. [above] is the status bar
/// and app bar over the banner; [folded] how far the list has scrolled the banner away, which
/// lifts the lanterns with it as the sky shrinks.
struct CountdownSky: View {
    let above: CGFloat
    let folded: CGFloat

    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.palette) private var p

    var body: some View {
        let sky = CountdownColors.of(dark: p.dark)
        let whole = above + countdownHeight
        ZStack(alignment: .top) {
            LinearGradient(stops: [.init(color: sky.top, location: 0), .init(color: sky.middle, location: 0.6), .init(color: sky.bottom, location: 1)], startPoint: .top, endPoint: .bottom)
            TimelineView(.animation(paused: still)) { timeline in
                let seconds = timeline.date.timeIntervalSinceReferenceDate
                // A long string, so a small angle; the two swing out of step.
                let swing = still ? 0 : 2.5 * sin(seconds * .pi / 2.4)
                let flicker = still ? 1 : 0.86 + 0.14 * sin(seconds * .pi / 1.1)
                HStack(alignment: .top, spacing: 0) {
                    let drop = above + 14
                    Lantern(glow: flicker, drop: drop)
                        .frame(width: 30, height: 76 + drop)
                        .rotationEffect(.degrees(swing), anchor: .top)
                        .padding(.leading, 9)
                    Spacer(minLength: 0)
                }
                .offset(y: -folded)
            }
        }
        .frame(height: max(whole - folded, above))
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 28, bottomTrailingRadius: 28, style: .continuous))
    }
}

/// The time left until Ramadan or Eid rolling up in gold, or the greeting once it has begun,
/// and under it the day's dates, Hijri and Gregorian. Clear: Home draws it over CountdownSky.
struct CountdownBanner: View {
    let state: Countdown.State
    let second: Int
    let hijri: String
    let date: String
    /// A tap on the dates: the Hijri correction.
    let onDates: () -> Void
    /// The dates under the countdown; Home's card leaves them to its header.
    var showsDates = true

    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.palette) private var p

    private var sky: CountdownColors { .of(dark: p.dark) }

    var body: some View {
        let sky = sky
        VStack(spacing: 0) {
            content.padding(.horizontal, 44).frame(height: countdownPart)
            // The dates, on a hairline, the Hijri first.
            if showsDates {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Txt(hijri, 15, sky.ink, .semibold, lines: 1)
                Spacer(minLength: 0)
                Txt(date, 13, sky.ink.opacity(0.72), lines: 1)
            }
            .padding(.horizontal, 18)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .pressable(scale: 0.98, onDates)
            .overlay(alignment: .top) { Rectangle().fill(sky.ink.opacity(0.14)).frame(height: 0.5).padding(.horizontal, 18) }
            }
        }
        .frame(height: showsDates ? countdownHeight : countdownPart)
        .contentShape(Rectangle())
    }

    @ViewBuilder private var content: some View {
        if let left = state.leftMillis {
            VStack(spacing: 4) {
                Txt(tr(state.titleKey).uppercased(), 13, sky.inkSoft, .semibold, align: .center, tracking: 1.6)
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
            // The same rounded figures as the prayer card's "time until" countdown.
            Text(text)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(sky.ink)
                .lineLimit(1)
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
        Text(":")
            .font(.system(size: 26, weight: .bold, design: .rounded))
            .foregroundStyle(CountdownColors.of(dark: p.dark).ink.opacity(alpha))
            .padding(.top, 2)
            .animation(.easeInOut(duration: 0.3), value: alpha)
    }
}

/// A hanging lantern (fanoos) drawn on a 44 × 110 grid, [drop] points lower on a longer string.
struct Lantern: View {
    let glow: Double
    var drop: CGFloat = 0

    var body: some View {
        Canvas { ctx, size in
            let k = size.width / 44
            var g = ctx
            g.scaleBy(x: k, y: k)
            // The string from the very top down to the lantern's cap.
            g.stroke(Path { $0.move(to: CGPoint(x: 22, y: 0)); $0.addLine(to: CGPoint(x: 22, y: 34 + drop / k)) }, with: .color(lanternGold), lineWidth: 1.5)
            g.translateBy(x: 0, y: drop / k)
            func line(_ color: Color, _ a: CGPoint, _ b: CGPoint, _ w: CGFloat) {
                g.stroke(Path { $0.move(to: a); $0.addLine(to: b) }, with: .color(color), lineWidth: w)
            }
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

/// Home's countdown: the sky with its lantern and the time left (or the greeting), as a
/// card; a tap asks whether to keep it.
struct HomeCountdownCard: View {
    let state: Countdown.State
    let second: Int

    var body: some View {
        ZStack(alignment: .top) {
            CountdownSky(above: 0, folded: 0)
            CountdownBanner(state: state, second: second, hijri: "", date: "", onDates: {}, showsDates: false)
                .padding(.top, 2)
        }
        // The sky runs taller than the card: held at the top, so the countdown sits in the middle
        // rather than everything being centred and pushed up.
        .frame(height: countdownPart + 4, alignment: .top)
        .clipShape(.rect(cornerRadius: 22))
        .contentShape(.rect(cornerRadius: 22))
    }
}
