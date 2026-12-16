import SwiftUI

/// The bottom bar as it really looks, small: the app's own four tab icons (drawn as the bar's are), with or without their names, Home chosen on its pill.
struct TabBarPreview: View {
    let iconsOnly: Bool
    @Environment(\.palette) private var p

    var body: some View {
        let tabs: [(TabIcon, String)] = [
            (Navigator.Tab.home.selectedIcon, tr("tabHome")),
            (Navigator.Tab.quran.icon, tr("quran")),
            (Navigator.Tab.qibla.icon, tr("qibla")),
            (Navigator.Tab.settings.icon, tr("settings")),
        ]
        HStack(spacing: 0) {
            ForEach(tabs.indices, id: \.self) { i in
                let chosen = i == 0
                let colour = chosen ? p.accent : Color.primary
                VStack(spacing: 2) {
                    // Drawn directly: making the bar's images for both styles held the sheet up.
                    TabIconView(icon: tabs[i].0, color: colour, size: iconsOnly ? 26 : 22)
                        .frame(height: iconsOnly ? 29 : 25)
                    if !iconsOnly {
                        Text(tabs[i].1)
                            .font(.system(size: 10, weight: .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
                .foregroundStyle(colour)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background {
                    if chosen { Capsule().fill(Color.primary.opacity(0.08)).padding(.horizontal, 2) }
                }
            }
        }
        .padding(4)
        .background(.bar, in: .capsule)
        .overlay { Capsule().strokeBorder(Color.secondary.opacity(0.25), lineWidth: 1) }
        .accessibilityHidden(true)
    }
}
