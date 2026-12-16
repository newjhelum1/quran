import Charts
import SwiftUI

/// Today's time, large, how it stands against yesterday, and the last seven days as bars.
struct InsightsTodaySection: View {
    let metric: InsightMetric
    @State private var insights = Insights.shared
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let today = insights.seconds(metric, on: .now)
        let yesterday = insights.seconds(metric, days: 1, endingDaysAgo: 1)
        let week = InsightsWeek.of(metric, insights)
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Label(tr(metric.titleKey), systemImage: metric.symbol)
                    .settingsFont(.subheadline)
                    .foregroundStyle(Color.secondary)
                Text(durationText(today))
                    .font(.system(.largeTitle, design: .rounded))
                    .bold()
                    .monospacedDigit()
                    .contentTransition(.numericText())
                HStack(spacing: 6) {
                    InsightsChange(now: today, before: yesterday)
                    Text(tr("insightsVsYesterday"))
                        .settingsFont(.footnote)
                        .foregroundStyle(Color.secondary)
                }
                Chart(week) { day in
                    BarMark(x: .value("Day", day.label), y: .value("Minutes", day.minutes))
                        .foregroundStyle(day.today ? p.accent : p.accent.opacity(0.35))
                        .clipShape(.rect(cornerRadius: 4))
                }
                .chartYAxis {
                    AxisMarks(position: .trailing) { _ in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
                .frame(height: 150)
                .padding(.top, 12)
                .accessibilityLabel(tr("insightsLast7"))
            }
            .padding(.vertical, 6)
        } header: {
            SettingsSectionHeader(title: tr("insightsToday"))
        } footer: {
            Text(tr("insightsSince", insights.started.formatted(Date.FormatStyle(date: .long, time: .omitted).locale(Locale(identifier: language.code)))))
                .settingsFont(.footnote)
        }
    }
}
