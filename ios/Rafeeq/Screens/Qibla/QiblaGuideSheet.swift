import SwiftUI

/// How to use the compass, from the Qibla tab's info button: calibrating it with a figure 8
/// and what spoils it, then finding the Qibla on the dial.
struct QiblaGuideSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var p

    var body: some View {
        NavigationStack {
            List {
                Section {
                    FigureEight()
                    step("infinity", "qiblaGuideFigure8")
                    step("iphone", "qiblaGuideFlat")
                    step("exclamationmark.triangle", "qiblaGuideMetal")
                    step("location", "qiblaGuideLocation")
                } header: {
                    SettingsSectionHeader(title: tr("qiblaGuideCalibrate"))
                }

                Section {
                    step("arrow.trianglehead.clockwise", "qiblaGuideTurn")
                    step("checkmark.circle", "qiblaGuideFacing")
                    step("safari", "qiblaGuideBearing")
                } header: {
                    SettingsSectionHeader(title: tr("qiblaGuideFind"))
                }
            }
            .contentMargins(.horizontal, 12, for: .scrollContent)
            .navigationTitle(tr("qiblaGuide"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("done")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .followsAppSettings()
    }

    private func step(_ symbol: String, _ key: String) -> some View {
        Label {
            Text(tr(key)).settingsFont(.body).foregroundStyle(Color.primary)
        } icon: {
            SettingsIcon(kind: .symbol(symbol))
        }
    }
}
