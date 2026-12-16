import RafeeqCore
import SwiftUI

/// The ayah of the day as a section of Home; [glow] lights its row for a moment when the
/// notification led here.
struct DailyAyahSection: View {
    let date: LocalDate
    let glow: Double
    @Environment(\.palette) private var p

    var body: some View {
        Section {
            DailyAyahCard(date: date)
                .listRowBackground(
                    Color(uiColor: .secondarySystemGroupedBackground)
                        .overlay { p.accent.opacity(0.14 * glow) }
                )
        } header: {
            HomeSectionHeader(title: tr("dailyAyah"))
        }
    }
}
