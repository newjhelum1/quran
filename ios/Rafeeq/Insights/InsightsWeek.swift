import Foundation
import RafeeqCore

/// One of the last seven days in the chart: its short weekday name and its minutes.
struct InsightsWeek: Identifiable {
    let id: Int
    let label: String
    let minutes: Int
    let today: Bool

    /// The last seven days, oldest first, today last.
    @MainActor static func of(_ metric: InsightMetric, _ insights: Insights) -> [InsightsWeek] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: .now)
        let format = Date.FormatStyle(locale: Locale(identifier: RafeeqCore.Settings.shared.language.code)).weekday(.abbreviated)
        return (0..<7).reversed().map { back in
            let day = calendar.date(byAdding: .day, value: -back, to: start) ?? start
            return InsightsWeek(id: back, label: day.formatted(format), minutes: insights.seconds(metric, on: day) / 60, today: back == 0)
        }
    }
}
