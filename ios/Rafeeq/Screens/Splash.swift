import RafeeqCore
import SwiftUI

/**
 * The launch screen: the calligraphy springs in over the sky (Ramadan's or the everyday one,
 * dark or light with the app's theme), with the name, version and "Powered by Sazen", then
 * the whole of it fades into the app.
 */
struct Splash: View {
    let onDone: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var enter: CGFloat = 0
    @State private var sky: Double = 0
    @State private var leave: CGFloat = 0

    var body: some View {
        let colors = SkyColors.of(dark: p.dark)
        GeometryReader { geo in
            let logoHeight: CGFloat = 116
            let center = geo.size.height * 0.4
            ZStack(alignment: .top) {
                colors.middle.ignoresSafeArea()
                EventSky(top: geo.safeAreaInsets.top).opacity(sky)
                CalligraphyMark(color: colors.ink)
                    .frame(width: logoHeight * 401 / 311, height: logoHeight)
                    .scaleEffect((1 + 0.08 * leave) * (0.86 + 0.14 * enter))
                    .opacity(Double(min(max(enter, 0), 1)))
                    .position(x: geo.size.width / 2, y: center)
                VStack(spacing: 0) {
                    if Ramadan.on {
                        RamadanRibbon(text: tr("ramadanBadge")).rise(enter, 0)
                            .padding(.bottom, 20)
                    }
                    Txt(tr("splashTagline"), 17, colors.ink, .medium, align: .center)
                        .padding(.horizontal, 24)
                        .rise(enter, 0)
                    Txt(tr("splashVersion", appVersion), 12, colors.inkSoft, family: .sans, align: .center)
                        .padding(.top, 8)
                        .rise(enter, 1)
                }
                .frame(maxWidth: .infinity)
                .offset(y: center + logoHeight / 2 + 22)
                Txt(tr("poweredBySazen"), 12, colors.inkSoft, .medium, family: .sans, tracking: 1)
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
