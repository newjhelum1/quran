import SwiftUI

/// Customize Today (a long press on Home's Today, then Customize): which times Today lists.
/// The five prayers always show, their switches on and dimmed; sunrise, noon, sunset,
/// Tahajjud, and Suhoor and Iftar (in Ramadan only) can be turned on and off.
struct CustomizeTodayScreen: View {
    var body: some View {
        let layout = HomeLayout.shared
        List {
            Section {
                ForEach(DayTime.allCases.filter(\.isPrayer)) { time in
                    SettingsToggleRow(title: tr(time.labelKey()), icon: .glyph(time.icon), isOn: { true }) { _ in }
                        .disabled(true)
                }
            } header: {
                SettingsSectionHeader(title: tr("customizeTodayPrayers"))
            } footer: {
                Text(tr("customizeTodayPrayersNote")).settingsFont(.footnote)
            }

            Section {
                ForEach(DayTime.allCases.filter { !$0.isPrayer }) { time in
                    SettingsToggleRow(title: tr(time.labelKey()), subtitle: time.subtitleKey.map { tr($0) }, icon: .glyph(time.icon), isOn: { layout.showsOnToday(time) }) {
                        layout.setOnToday(time, $0)
                    }
                }
            } header: {
                SettingsSectionHeader(title: tr("customizeTodayMore"))
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .settingsPageTitle(tr("customizeToday"))
    }
}
