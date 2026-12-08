import SwiftUI

/// Settings › Customize Home: a switch for each part of Home. The dates at the top always
/// show; Explore keeps at least three items.
struct CustomizeHomeScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(Features.self) private var features
    @Environment(\.palette) private var p

    var body: some View {
        let layout = HomeLayout.shared
        let explore = exploreCatalog(asmaUnNabi: features.asmaUnNabi)
        let ids = explore.map(\.id)
        VStack(spacing: 0) {
            AppBar(tr("customizeHome"), onBack: { nav.pop() })
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    SectionTitle(tr("homeLayoutCountdown"))
                    Spacer().frame(height: 12)
                    SettingsCard(icon: .clock, title: tr("homeBigCountdown"), subtitle: tr("homeBigCountdownSubtitle"), toggle: layout.bigCountdown) {
                        layout.setBigCountdown(!layout.bigCountdown)
                    }

                    Spacer().frame(height: 24)
                    SectionTitle(tr("homeLayoutCards"))
                    Spacer().frame(height: 12)
                    VStack(spacing: 8) {
                        SettingsCard(icon: .mosque, title: tr("homePrayerCard"), subtitle: tr("homePrayerCardSubtitle"), toggle: layout.prayerCard) {
                            layout.setPrayerCard(!layout.prayerCard)
                        }
                        SettingsCard(icon: .twilight, title: tr("homeToday"), subtitle: tr("homeTodaySubtitle"), toggle: layout.today) {
                            layout.setToday(!layout.today)
                        }
                        SettingsCard(icon: .sunny, title: tr("homeForbiddenSalatTimes"), subtitle: tr("homeForbiddenSubtitle"), toggle: layout.forbidden) {
                            layout.setForbidden(!layout.forbidden)
                        }
                        SettingsCard(icon: .share, title: tr("homeShareRafeeq"), subtitle: tr("homeShareSubtitle"), toggle: layout.share) {
                            layout.setShare(!layout.share)
                        }
                    }

                    Spacer().frame(height: 24)
                    SectionTitle(tr("homeExplore"))
                    Spacer().frame(height: 4)
                    Txt(tr("homeExploreMin"), 13, p.subtitle)
                    Spacer().frame(height: 12)
                    VStack(spacing: 8) {
                        ForEach(explore, id: \.id) { item in
                            let on = layout.shows(item.id)
                            SettingsCard(icon: item.icon, title: tr(item.id), toggle: on) {
                                if !layout.setExplore(item.id, !on, available: ids) { Toast.show(tr("homeExploreMin")) }
                            }
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 12)
                .padding(.bottom, screenBottomPadding)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
        }
        .background(p.background)
    }
}
