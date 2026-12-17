import SwiftUI

/// Insights: time in the app, listening and reading, chosen with a tap at the top; each
/// with today against yesterday and the last seven days as a chart, the last week
/// and month against the ones before, the daily, weekly and monthly averages and the total;
/// then the azans that played, shares, bookmarks, the day streak and when the person joined.
/// All of it is kept on the device.
struct InsightsScreen: View {
    @State private var metric = InsightMetric.app

    var body: some View {
        VStack(spacing: 0) {
            Picker(tr("insights"), selection: $metric) {
                ForEach(InsightMetric.allCases) { Text(tr($0.titleKey)).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: ReadableWidth.list + 24)
            SegmentPager(selection: $metric) { shown in
                List {
                    InsightsTodaySection(metric: shown)
                    InsightsComparedSection(metric: shown)
                    InsightsAveragesSection(metric: shown)
                    InsightsActivitySection()
                }
                .listStyle(.insetGrouped)
                .listSectionSpacing(.compact)
                .readableMargins()
                .contentMargins(.top, 4, for: .scrollContent)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .settingsPageTitle(tr("insights"))
    }
}
