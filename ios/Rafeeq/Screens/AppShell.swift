import SwiftUI

/// The four tabs (Rafeeq, Qur'an, Qibla, Settings) over the bottom bar, as the Android app's AppShell.
struct AppShell: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch nav.tab {
                case .home: HomeScreen()
                case .quran: QuranHomeScreen()
                case .qibla: ComingSoon(title: tr("qibla"), tab: true)
                case .settings: SettingsScreen()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.opacity)
            .animation(.easeInOut(duration: Motion.fast), value: nav.tab)
            VStack(spacing: 0) {
                // The mini player rides on the tab bar.
                MiniPlayerSlot(place: .elsewhere)
                BottomBar()
            }
        }
        .background(p.background)
        .firstLaunchNote(onHome: nav.tab == .home && nav.path.isEmpty)
    }
}

/// A solid bar with a hairline on top; the pill behind the selected icon slides
/// to the next tab on a spring.
private struct BottomBar: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.layoutDirection) private var direction

    private let tabs: [(Navigator.Tab, Glyph?, Glyph?, String)] = [
        (.home, nil, nil, "appTitle"),
        (.quran, .quran, .quranSolid, "quran"),
        (.qibla, .qibla, .qiblaSolid, "qibla"),
        (.settings, .settings, .settingsSolid, "settings"),
    ]

    var body: some View {
        GeometryReader { geo in
            let slot = geo.size.width / CGFloat(tabs.count)
            ZStack(alignment: .topLeading) {
                Capsule()
                    .fill(p.navIndicator)
                    .frame(width: 64, height: 32)
                    .offset(x: slot * CGFloat(nav.tab.rawValue) + (slot - 64) / 2, y: 12)
                    .animation(still ? nil : .spring(response: 0.45, dampingFraction: 0.78), value: nav.tab)
                HStack(spacing: 0) {
                    ForEach(tabs, id: \.0) { tab, icon, selectedIcon, label in
                        let selected = nav.tab == tab
                        let color = selected ? p.navSelected : p.navForeground
                        VStack(spacing: 4) {
                            Group {
                                if let icon {
                                    Icon(selected ? selectedIcon! : icon, color, 27)
                                        .shadow(color: p.dark ? p.navShadow : .clear, radius: 4)
                                } else {
                                    CalligraphyMark(color: color).frame(width: 27 * 1.4, height: 27)
                                }
                            }
                            .frame(height: 32)
                            Txt(tr(label), 12, color, selected ? .bold : .medium, lines: 1)
                                .shadow(color: p.dark ? p.navShadow : .clear, radius: 3)
                        }
                        .padding(.top, 12)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .contentShape(Rectangle())
                        .onTapGesture { nav.tab = tab }
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
                        .animation(.easeInOut(duration: Motion.fast), value: selected)
                    }
                }
            }
        }
        .frame(height: 68)
        .background {
            ZStack(alignment: .top) {
                p.background
                LinearGradient(colors: [p.navTop, p.navBottom], startPoint: .top, endPoint: .bottom)
                Rectangle().fill(p.navBorder).frame(height: 0.7)
            }
            .ignoresSafeArea(edges: .bottom)
        }
    }
}
