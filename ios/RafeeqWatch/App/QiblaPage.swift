import CoreLocation
import RafeeqCore
import SwiftUI
import WatchKit

/// The third page: the Qibla. With the watch's compass the dial turns as the wrist does and
/// the Kaaba sits where the Qibla is; it glows green, with a tap on the wrist, on facing it.
/// Without a compass, the dial is drawn facing North.
struct QiblaPage: View {
    let config: WatchConfig
    @State private var compass = WatchCompass()

    var body: some View {
        let bearing = qiblaDirection(Coordinates(config.latitude, config.longitude))
        let heading = compass.heading ?? 0
        let off = Self.gap(heading, bearing)
        let facing = compass.heading != nil && abs(off) <= 5
        VStack(spacing: 4) {
            ZStack {
                // The dial: North marked, turning against the heading.
                Circle()
                    .stroke(facing ? WatchColor.green : Color.white.opacity(0.25), lineWidth: 3)
                ForEach(0..<36) { i in
                    Capsule()
                        .fill(Color.white.opacity(i % 9 == 0 ? 0.9 : 0.35))
                        .frame(width: 2, height: i % 9 == 0 ? 9 : 5)
                        .offset(y: -58)
                        .rotationEffect(.degrees(Double(i) * 10))
                }
                Text("N")
                    .font(.caption2.bold())
                    .foregroundStyle(Color(red: 0.9, green: 0.33, blue: 0.29))
                    .offset(y: -44)
                // The Kaaba at the Qibla's bearing.
                Text("🕋")
                    .font(.system(size: 22))
                    .offset(y: -44)
                    .rotationEffect(.degrees(bearing))
                Image(systemName: "location.north.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(facing ? WatchColor.green : WatchColor.gold)
                    // Pointing at the Kaaba, as the dial turns.
                    .rotationEffect(.degrees(bearing))
            }
            .frame(width: 124, height: 124)
            .rotationEffect(.degrees(-heading))
            .animation(.easeOut(duration: 0.2), value: heading)
            Text(compass.heading == nil
                 ? tr("qiblaBearingFromNorth", localNumber(Int(bearing.rounded()), urdu: config.urdu))
                 : instruction(off))
                .font(.footnote.weight(.medium))
                .foregroundStyle(facing ? WatchColor.green : .primary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
        }
        .containerBackground(WatchColor.deepTeal.opacity(0.4).gradient, for: .tabView)
        .navigationTitle(tr("qibla"))
        .onAppear { compass.start() }
        .onDisappear { compass.stop() }
        .onChange(of: facing) { _, now in
            if now { WKInterfaceDevice.current().play(.success) }
        }
    }

    /// The turn from [heading] to [bearing], -180 to 180 (negative: to the left).
    static func gap(_ heading: Double, _ bearing: Double) -> Double {
        var d = (bearing - heading).truncatingRemainder(dividingBy: 360)
        if d > 180 { d -= 360 }
        if d < -180 { d += 360 }
        return d
    }

    private func instruction(_ off: Double) -> String {
        let degrees = localNumber(Int(abs(off).rounded()), urdu: config.urdu)
        if abs(off) <= 5 { return tr("qiblaFacing") }
        return off < 0 ? tr("qiblaTurnLeft", degrees) : tr("qiblaTurnRight", degrees)
    }
}

/// The watch's compass heading (true North when it can), nil without a compass.
@MainActor @Observable
final class WatchCompass: NSObject, CLLocationManagerDelegate {
    private(set) var heading: Double?
    @ObservationIgnored private let manager = CLLocationManager()

    func start() {
        guard CLLocationManager.headingAvailable() else { return }
        manager.delegate = self
        manager.headingFilter = 1
        manager.startUpdatingHeading()
    }

    func stop() { manager.stopUpdatingHeading() }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let value = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        Task { @MainActor in self.heading = value }
    }
}
