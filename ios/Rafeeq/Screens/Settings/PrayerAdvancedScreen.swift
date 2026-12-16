import RafeeqCore
import SwiftUI

/// Prayer & Calendar's advanced choices: the calculation method, the juristic method for
/// Asr, and the rule for places far from the equator.
struct PrayerAdvancedScreen: View {
    @State private var sheet: SettingSheet?

    var body: some View {
        let s = RafeeqCore.Settings.shared
        List {
            Section {
                NavigationLink(value: Route.calculationMethod) {
                    SettingsRowLabel(title: tr("calculationMethod"), icon: .symbol("function"), value: tr(s.calcMethod.labelKey), stacked: true)
                }
                Button { sheet = .juristic } label: {
                    SettingsRowLabel(title: tr("juristicMethod"), icon: .symbol("sun.max"), value: tr(s.asrMethod.labelKey), stacked: true)
                }
                Button { sheet = .highLatitude } label: {
                    SettingsRowLabel(title: tr("highLatitudeRule"), icon: .symbol("globe.europe.africa"), value: tr(s.highLatitude.labelKey), stacked: true)
                }
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .settingsPageTitle(tr("advancedOptions"))
        .sheet(item: $sheet) { SettingSheetView(sheet: $0) }
    }
}
