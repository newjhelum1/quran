import SwiftUI

/// The last seven and thirty days, each against the same stretch just before it.
struct InsightsComparedSection: View {
    let metric: InsightMetric
    @State private var insights = Insights.shared

    var body: some View {
        Section {
            InsightsValueRow(title: tr("insightsLast7"), seconds: insights.seconds(metric, days: 7),
                             before: insights.seconds(metric, days: 7, endingDaysAgo: 7))
            InsightsValueRow(title: tr("insightsLast30"), seconds: insights.seconds(metric, days: 30),
                             before: insights.seconds(metric, days: 30, endingDaysAgo: 30))
        } header: {
            SettingsSectionHeader(title: tr("insightsCompared"))
        } footer: {
            Text(tr("insightsComparedNote")).settingsFont(.footnote)
        }
    }
}
