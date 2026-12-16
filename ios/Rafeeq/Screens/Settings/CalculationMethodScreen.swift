import RafeeqCore
import SwiftUI

/// The prayer time calculation methods, the one in use ticked.
struct CalculationMethodScreen: View {
    var body: some View {
        let s = RafeeqCore.Settings.shared
        List {
            Section {
                ForEach(PrayerCalcMethod.allCases, id: \.self) { method in
                    SettingsChoiceRow(title: tr(method.labelKey), selected: s.calcMethod == method) { s.setCalcMethod(method) }
                }
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .settingsPageTitle(tr("calculationMethod"), large: false)
    }
}
