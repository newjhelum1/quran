import SwiftUI

/// Settings › Customize Home: a switch for each part of Home. The dates at the top always
/// show; Explore keeps at least three items.
struct CustomizeHomeScreen: View {
    @Environment(Features.self) private var features

    var body: some View {
        let layout = HomeLayout.shared
        let explore = exploreCatalog(asmaUnNabi: features.asmaUnNabi)
        let ids = explore.map(\.id)
        List {
            Section {
                SettingsToggleRow(title: tr("homeShowCountdown"), subtitle: tr("homeCountdownOnHome"), icon: .symbol("timer"), isOn: { layout.countdown }) {
                    layout.setCountdown($0)
                }
            } header: {
                SettingsSectionHeader(title: tr("homeLayoutCountdown"))
            } footer: {
                Text(tr("customizeHomeNote")).settingsFont(.footnote)
            }

            Section {
                SettingsToggleRow(title: tr("homePrayerCard"), subtitle: tr("homePrayerCardSubtitle"), icon: .glyph(.mosque), isOn: { layout.prayerCard }) {
                    layout.setPrayerCard($0)
                }
                SettingsToggleRow(title: tr("homeToday"), subtitle: tr("homeTodaySubtitle"), icon: .symbol("sun.horizon"), isOn: { layout.today }) {
                    layout.setToday($0)
                }
                SettingsToggleRow(title: tr("dailyAyah"), subtitle: tr("dailyAyahSubtitle"), icon: .symbol("book"), isOn: { layout.dailyAyah }) {
                    layout.setDailyAyah($0)
                }
                SettingsToggleRow(title: tr("homeShareRafeeq"), subtitle: tr("homeShareSubtitle"), icon: .symbol("square.and.arrow.up"), isOn: { layout.share }) {
                    layout.setShare($0)
                }
            } header: {
                SettingsSectionHeader(title: tr("homeLayoutCards"))
            }

            Section {
                ForEach(explore, id: \.id) { item in
                    SettingsToggleRow(title: tr(exploreTitleKey(item.id)), icon: item.icon, isOn: { layout.shows(item.id) }) { on in
                        if !layout.setExplore(item.id, on, available: ids) { Toast.show(tr("homeExploreMin")) }
                    }
                }
            } header: {
                SettingsSectionHeader(title: tr("homeExplore"))
            } footer: {
                Text(tr("homeExploreMin")).settingsFont(.footnote)
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .settingsPageTitle(tr("customizeHome"))
    }
}
