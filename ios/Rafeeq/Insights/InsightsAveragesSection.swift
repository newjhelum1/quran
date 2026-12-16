import SwiftUI

/// The daily, weekly and monthly averages since the person joined, and the total.
struct InsightsAveragesSection: View {
    let metric: InsightMetric
    @State private var insights = Insights.shared

    var body: some View {
        let total = insights.total(metric)
        let days = insights.daysSinceJoined
        Section {
            InsightsValueRow(title: tr("insightsDaily"), seconds: total / days)
            InsightsValueRow(title: tr("insightsWeekly"), seconds: total / max((days + 6) / 7, 1))
            InsightsValueRow(title: tr("insightsMonthly"), seconds: total / max((days + 29) / 30, 1))
            InsightsValueRow(title: tr("insightsTotal"), seconds: total)
        } header: {
            SettingsSectionHeader(title: tr("insightsAverages"))
        } footer: {
            if metric != .app {
                Text(tr("insightsReadingNote")).settingsFont(.footnote)
            }
        }
    }
}
