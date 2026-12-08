import CoreLocation
import RafeeqCore
import SwiftUI

/// Which way to turn: [qiblah] is how far the phone points past the Qibla, clockwise.
enum Turn: Equatable {
    case facing
    case left(Int)
    case right(Int)

    init(_ qiblah: Double) {
        let a = normalize(qiblah)
        if a <= 5 || a >= 355 {
            self = .facing
        } else if a <= 180 {
            self = .left(Int(a.rounded()))
        } else {
            self = .right(Int((360 - a).rounded()))
        }
    }
}

func normalize(_ angle: Double) -> Double { (angle.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360) }

/// Degrees between the top of the phone and the Qibla, -180 to 180; negative means turn left.
private func gap(_ heading: Double, _ bearing: Double) -> Double {
    (bearing - heading + 540).truncatingRemainder(dividingBy: 360) - 180
}

/// How much of each new reading the heading takes; lower is calmer.
private let headingSmoothing = 0.22

/**
 * Where the top of the phone points, in degrees from true north; nil until the first
 * reading. True north needs a position, so the location runs too while permitted;
 * until then it is magnetic north.
 */
@MainActor @Observable
final class CompassHeading: NSObject, CLLocationManagerDelegate {
    private(set) var degrees: Double?
    private let manager = CLLocationManager()
    // Averaged as a direction (sine and cosine), so 359° and 1° average to 0°, not 180°.
    private var sx = Double.nan
    private var sy = Double.nan

    static var available: Bool { CLLocationManager.headingAvailable() }

    override init() {
        super.init()
        manager.delegate = self
        manager.headingFilter = kCLHeadingFilterNone
        manager.headingOrientation = .portrait
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func start() {
        manager.startUpdatingHeading()
        let status = manager.authorizationStatus
        if status == .authorizedWhenInUse || status == .authorizedAlways { manager.startUpdatingLocation() }
    }

    func stop() {
        manager.stopUpdatingHeading()
        manager.stopUpdatingLocation()
    }

    private func take(_ raw: Double) {
        let r = raw * .pi / 180
        if sx.isNaN {
            sx = cos(r)
            sy = sin(r)
        } else {
            // A light low-pass filter takes out the sensor's shake but still follows a turn.
            sx += headingSmoothing * (cos(r) - sx)
            sy += headingSmoothing * (sin(r) - sy)
        }
        let next = normalize(atan2(sy, sx) * 180 / .pi)
        // Ignore tremors under a third of a degree so the dial rests when the phone does.
        if let last = degrees, abs(gap(last, next)) < 0.35 { return }
        degrees = next
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading heading: CLHeading) {
        let value = heading.trueHeading >= 0 ? heading.trueHeading : heading.magneticHeading
        guard value >= 0 else { return }
        Task { @MainActor in self.take(value) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {}

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}

    nonisolated func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { true }
}

/// The Qibla tab.
struct QiblaScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @State private var audio = QuranAudio.shared

    var body: some View {
        let location = RafeeqCore.Settings.shared.location
        VStack(spacing: 0) {
            AppBar(tr("qibla"), onBack: { nav.tab = .home })
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Icon(.location, p.title, 24)
                    VStack(alignment: .leading, spacing: 3) {
                        Txt(tr("location"), 16, p.title, .bold)
                        Txt(locationText(location), 14, p.subtitle, lines: 2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(12)
                .contentShape(Rectangle())
                .pressable(scale: 0.98) { nav.push(.location) }
                Group {
                    if !CompassHeading.available {
                        Unsupported()
                    } else if let location {
                        LiveCompass(location: location)
                    } else {
                        NeedsLocation()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                Spacer().frame(height: tabBottomPadding + (audio.state.isVisible ? miniPlayerHeight : 0))
            }
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .background(p.background)
    }

    private func locationText(_ location: UserLocation?) -> String {
        guard let location else { return tr("locationNotSet") }
        let place = [location.city, location.country]
            .compactMap { $0?.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
        return place.isEmpty ? String(format: "%.2f, %.2f", location.latitude, location.longitude) : place
    }
}

private struct Unsupported: View {
    @Environment(\.palette) private var p

    var body: some View {
        VStack(spacing: 16) {
            Icon(.explore, p.subtitle.opacity(0.45), 56)
            Txt(tr("compassNotSupported"), 16, p.subtitle, align: .center)
        }
        .padding(32)
    }
}

/// A faded dial and a button that asks for the location.
private struct NeedsLocation: View {
    @Environment(\.palette) private var p
    @State private var checking = false

    var body: some View {
        GeometryReader { geo in
            let diameter = min(min(max(geo.size.width - 48, 180), 280), min(max(geo.size.height - 150, 160), 280))
            VStack(spacing: 0) {
                Dial(size: diameter, heading: 0, bearing: nil).opacity(0.35)
                Txt(tr("locationRequiredDescription"), 14, p.subtitle, align: .center)
                    .padding(.horizontal, 28)
                    .padding(.top, 20)
                HStack(spacing: 8) {
                    if checking {
                        Spinner(color: p.selectedTitle, size: 18, stroke: 2)
                    } else {
                        Icon(.myLocationRounded, p.selectedTitle, 20)
                    }
                    Txt(tr(checking ? "waitingForLocation" : "grantLocationPermission"), 14, p.selectedTitle, .semibold)
                }
                .padding(.horizontal, 22)
                .frame(height: 40)
                .background(p.selectedCard, in: RoundedRectangle(cornerRadius: 12))
                .pressable(scale: 0.95) { locate() }
                .padding(.top, 12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func locate() {
        guard !checking else { return }
        checking = true
        Task {
            let result = await LocationService.shared.locate().value
            checking = false
            if result != .updated { Toast.show(result.message) }
        }
    }
}

private func compassGreen(_ p: Palette) -> Color { p.dark ? Color(hex: 0x43807A) : Color(hex: 0x07524E) }

private struct LiveCompass: View {
    let location: UserLocation
    @Environment(\.palette) private var p
    @State private var heading = CompassHeading()
    @State private var wasFacing = false

    var body: some View {
        Group {
            if let degrees = heading.degrees {
                let bearing = qiblaDirection(Coordinates(location.latitude, location.longitude))
                let turn = Turn(degrees - bearing)
                let facing = turn == .facing
                GeometryReader { geo in
                    let diameter = min(min(max(geo.size.width - 40, 200), 360), min(max(geo.size.height - 120, 180), 360))
                    let narrow = geo.size.width < 360
                    VStack(spacing: 0) {
                        Dial(size: diameter, heading: degrees, bearing: bearing, facing: facing)
                        Txt(instruction(turn), narrow ? 20 : 24, facing ? compassGreen(p) : p.title, .medium, align: .center)
                            .animation(.easeOut(duration: 0.22), value: facing)
                            .padding(.top, 20)
                        Txt(tr("qiblaBearingFromNorth", localNumber(Int(bearing.rounded()))), 14, p.subtitle, align: .center)
                            .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                // A detent every 3 degrees while turning; a firm click on reaching the Qibla.
                .sensoryFeedback(.selection, trigger: Int(degrees / 3)) { _, _ in !facing }
                .sensoryFeedback(.impact(weight: .heavy, intensity: 1), trigger: facing) { old, new in new && !old }
            } else {
                Spinner(color: p.accent, size: 36, stroke: 3)
            }
        }
        .onAppear { heading.start() }
        .onDisappear { heading.stop() }
    }

    private func instruction(_ turn: Turn) -> String {
        switch turn {
        case .facing: tr("qiblaFacing")
        case .left(let d): tr("qiblaTurnLeft", localNumber(d))
        case .right(let d): tr("qiblaTurnRight", localNumber(d))
        }
    }
}

/**
 * A compass rose that turns with the phone under a fixed mark at the top. The Kaaba
 * sits on the rim at its bearing, and an arc from the mark to it shows how far there
 * is to turn; it closes as the phone comes round. On the Qibla the ring turns green,
 * a soft glow breathes behind it and the Kaaba takes the middle.
 */
private struct Dial: View {
    let size: CGFloat
    let heading: Double
    let bearing: Double?
    var facing = false
    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var breathe = false

    var body: some View {
        let green = compassGreen(p)
        let tick = p.dark ? p.title.opacity(0.55) : Color(hex: 0xD9BF7E)
        let gapDegrees = bearing.map { gap(heading, $0) } ?? 0
        let ringInset = size * 0.06
        let gold = Color(hex: 0xF1DCA7)
        ZStack {
            // The glow on the Qibla.
            Circle()
                .fill(RadialGradient(colors: [green.opacity(0.28 * (breathe ? 1 : 0.55)), .clear], center: .center, startRadius: 0, endRadius: size / 2))
                .opacity(facing ? 1 : 0)
                .animation(.easeOut(duration: 0.26), value: facing)
            // The ring and the arc still to turn, fixed to the phone.
            Circle()
                .stroke(facing ? green : p.card, lineWidth: 10)
                .padding(ringInset + 5)
                .animation(.easeOut(duration: 0.26), value: facing)
            if bearing != nil, !facing {
                Circle()
                    .trim(from: 0, to: abs(gapDegrees) / 360)
                    .stroke(green.opacity(0.55), style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .scaleEffect(x: gapDegrees < 0 ? -1 : 1)
                    .padding(ringInset + 5)
            }
            // The rose: ticks and directions turn with the phone.
            Rose(size: size - (ringInset + 14) * 2, labelSize: size * 0.055, heading: heading, green: green, tick: tick)
                .rotationEffect(.degrees(-heading))
            // The fixed mark at the top of the ring.
            Triangle()
                .fill(facing ? green : p.title)
                .frame(width: 18, height: 12.6)
                .offset(y: -size / 2 + ringInset - 6 + 6.3)
            // The Kaaba on the rim, upright, at its bearing on the turning rose.
            if let bearing {
                let a = (bearing - heading) * .pi / 180
                let r = size / 2 - ringInset - 5
                let badge = size * 0.15
                Circle()
                    .fill(green)
                    .frame(width: badge, height: badge)
                    .overlay { Icon(.kaabaSolid, gold, badge * 0.5) }
                    .scaleEffect(facing ? 1.15 : 1)
                    .animation(still ? nil : .spring(response: 0.35, dampingFraction: 0.5), value: facing)
                    .offset(x: r * sin(a), y: -r * cos(a))
            }
            // The middle: degrees left to turn, or the Kaaba once facing it.
            Circle()
                .fill(facing ? green : p.card)
                .frame(width: size * 0.36, height: size * 0.36)
                .overlay {
                    ZStack {
                        if facing {
                            Icon(.kaabaSolid, gold, size * 0.17)
                                .transition(.scale(scale: 0.6).combined(with: .opacity))
                        } else if bearing != nil {
                            VStack(spacing: 0) {
                                Txt("\(localNumber(Int(abs(gapDegrees).rounded())))°", size * 0.1, p.title, .bold)
                                Txt(gapDegrees < 0 ? "←" : "→", size * 0.06, p.subtitle)
                            }
                            .environment(\.layoutDirection, .leftToRight)
                            .transition(.scale(scale: 0.6).combined(with: .opacity))
                        } else {
                            Icon(.kaabaSolid, p.subtitle, size * 0.14)
                        }
                    }
                    .animation(still ? nil : .spring(response: 0.3, dampingFraction: 0.55), value: facing)
                }
        }
        .frame(width: size, height: size)
        .environment(\.layoutDirection, .leftToRight)
        .onAppear {
            guard !still else { return }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { breathe = true }
        }
    }
}

/// Ticks every 3 degrees, longer every 30, and the four directions kept upright.
private struct Rose: View {
    let size: CGFloat
    let labelSize: CGFloat
    let heading: Double
    let green: Color
    let tick: Color
    @Environment(\.palette) private var p

    var body: some View {
        ZStack {
            Canvas { context, canvas in
                let center = CGPoint(x: canvas.width / 2, y: canvas.height / 2)
                let outer = min(canvas.width, canvas.height) / 2
                for i in 0..<120 {
                    let a = Double(i * 3) * .pi / 180
                    let major = i % 10 == 0
                    let length: CGFloat = major ? 12 : 6
                    let dx = CGFloat(sin(a)), dy = CGFloat(-cos(a))
                    var path = Path()
                    path.move(to: CGPoint(x: center.x + dx * (outer - length), y: center.y + dy * (outer - length)))
                    path.addLine(to: CGPoint(x: center.x + dx * outer, y: center.y + dy * outer))
                    context.stroke(path, with: .color(i == 0 ? green : tick), style: StrokeStyle(lineWidth: major ? 2.4 : 1.4, lineCap: .round))
                }
            }
            let r = size / 2 - 26
            ForEach([("N", 0.0), ("E", 90.0), ("S", 180.0), ("W", 270.0)], id: \.0) { label, b in
                let a = b * .pi / 180
                Txt(label, labelSize, b == 0 ? green : p.title, b == 0 ? .bold : .medium)
                    .rotationEffect(.degrees(heading))
                    .frame(width: 32, height: 32)
                    .offset(x: r * sin(a), y: -r * cos(a))
            }
        }
        .frame(width: size, height: size)
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
