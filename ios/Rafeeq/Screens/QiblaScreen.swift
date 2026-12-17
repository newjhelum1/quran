import CoreLocation
import RafeeqCore
import SwiftUI

/// Which way to turn: [qiblah] is how far the phone points past the Qibla, clockwise.
enum Turn: Equatable {
    case facing
    case left(Int)
    case right(Int)

    /// Facing only on the Qibla itself, to lay a prayer mat by: within half a degree (it reads
    /// 0°). Once facing, [holding] lets it stay so to a degree, so the sensor's shake doesn't
    /// make it flicker.
    init(_ qiblah: Double, holding: Bool = false) {
        let a = normalize(qiblah)
        let within = holding ? 1.0 : 0.5
        if a <= within || a >= 360 - within {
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
func gap(_ heading: Double, _ bearing: Double) -> Double {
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

/// The Qibla tab, laid out as the Settings tab: a row of round glass buttons (back to Home;
/// the compass style and the guide), the large title, the location as a grouped row, then
/// the compass.
struct QiblaScreen: View {
    @State private var guide = QiblaGuide.shared
    @AppStorage(QiblaStyle.storageKey) private var style = QiblaStyle.halo

    var body: some View {
        let location = RafeeqCore.Settings.shared.location
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                TabBackButton()
                Spacer(minLength: 0)
                Menu {
                    Picker(selection: $style) {
                        ForEach(QiblaStyle.allCases) { style in
                            Label(tr(style.labelKey), systemImage: style.symbol).tag(style)
                        }
                    } label: {
                        Text(tr("qiblaStyle"))
                    }
                    .pickerStyle(.inline)
                } label: {
                    Label(tr("qiblaStyle"), systemImage: "paintpalette")
                        .labelStyle(.iconOnly)
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(.primary)
                        .frame(width: 46, height: 46)
                        .contentShape(Circle())
                        .glassSurface(Circle())
                }
                GlassIconButton(item: InlineBarButton(title: tr("qiblaGuide"), symbol: "info.circle") { guide.visible = true })
            }
            .frame(height: TabTopBar.rowHeight)
            .padding(.horizontal, 16)
            .padding(.top, 8)
            Text(tr("qibla"))
                .settingsFont(.largeTitle)
                .bold()
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
            QiblaLocationRow(location: location)
                .padding(.horizontal, 12)
                .padding(.top, 8)
            Group {
                if !CompassHeading.available {
                    // The Mac and some iPads: the direction drawn from North, held still.
                    if let location { StillCompass(location: location) } else { Unsupported() }
                } else if let location {
                    LiveCompass(location: location, style: style)
                } else {
                    NeedsLocation()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            Spacer().frame(height: tabBottomPadding)
        }
        .frame(maxWidth: 620)
        .frame(maxWidth: .infinity)
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $guide.visible) { QiblaGuideSheet() }
    }
}

/// No compass in this device: the system's empty view.
private struct Unsupported: View {
    var body: some View {
        ContentUnavailableView(tr("compassNotSupported"), systemImage: "location.north.line")
    }
}

/// No compass here (the Mac, some iPads): the dial as if facing North, the Qibla marked on
/// it, its bearing, and how to face it.
private struct StillCompass: View {
    let location: UserLocation

    var body: some View {
        let bearing = qiblaDirection(Coordinates(location.latitude, location.longitude))
        GeometryReader { geo in
            let diameter = min(min(max(geo.size.width - 40, 200), 360), min(max(geo.size.height - 140, 180), 360))
            VStack(spacing: 0) {
                HaloDial(size: diameter, heading: 0, bearing: bearing, facing: false)
                Text(tr("qiblaBearingFromNorth", localNumber(Int(bearing.rounded()))))
                    .settingsFont(.title2)
                    .fontWeight(.medium)
                    .multilineTextAlignment(.center)
                    .padding(.top, 20)
                Text(tr("qiblaNoCompassHint"))
                    .settingsFont(.subheadline)
                    .foregroundStyle(Color.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
                    .padding(.horizontal, 24)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// No location yet: the system's empty view, with a button that asks for it.
private struct NeedsLocation: View {
    @Environment(\.palette) private var p
    @State private var checking = false

    var body: some View {
        ContentUnavailableView {
            Label(tr("location"), systemImage: "location.slash")
        } description: {
            Text(tr("locationRequiredDescription"))
        } actions: {
            Button(action: locate) {
                if checking {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text(tr("waitingForLocation"))
                    }
                } else {
                    Label(tr("grantLocationPermission"), systemImage: "location.fill")
                }
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(p.accent)
            .disabled(checking)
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

/// The colour of being on the Qibla: Rafeeq's green, or the Quran app's blue.
func compassGreen(_ p: Palette) -> Color {
    Brand.quran ? (p.dark ? Color(hex: 0x6F93F0) : Color(hex: 0x1E3A8A)) : (p.dark ? Color(hex: 0x43807A) : Color(hex: 0x07524E))
}

private struct LiveCompass: View {
    let location: UserLocation
    let style: QiblaStyle
    @Environment(\.palette) private var p
    @State private var heading = CompassHeading()
    @State private var wasFacing = false

    var body: some View {
        Group {
            if let degrees = heading.degrees {
                let bearing = qiblaDirection(Coordinates(location.latitude, location.longitude))
                let turn = Turn(degrees - bearing, holding: wasFacing)
                let facing = turn == .facing
                GeometryReader { geo in
                    let diameter = min(min(max(geo.size.width - 40, 200), 360), min(max(geo.size.height - 120, 180), 360))
                    let narrow = geo.size.width < 360
                    VStack(spacing: 0) {
                        switch style {
                        case .halo: HaloDial(size: diameter, heading: degrees, bearing: bearing, facing: facing)
                        case .horizon: HorizonDial(width: geo.size.width - 24, heading: degrees, bearing: bearing, facing: facing)
                        }
                        Text(instruction(turn))
                            .settingsFont(narrow ? .title3 : .title2)
                            .fontWeight(.medium)
                            .foregroundStyle(facing ? compassGreen(p) : Color.primary)
                            .multilineTextAlignment(.center)
                            .animation(.easeOut(duration: 0.22), value: facing)
                            .padding(.top, 20)
                        Text(tr("qiblaBearingFromNorth", localNumber(Int(bearing.rounded()))))
                            .settingsFont(.subheadline)
                            .foregroundStyle(Color.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                // A detent every 3 degrees while turning; a firm click on reaching the Qibla.
                .haptic(.selection, trigger: Int(degrees / 3)) { _, _ in !facing }
                .haptic(.impact(weight: .heavy, intensity: 1), trigger: facing) { old, new in new && !old }
                .onChange(of: facing) { _, new in wasFacing = new }
            } else {
                ProgressView().controlSize(.large)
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
