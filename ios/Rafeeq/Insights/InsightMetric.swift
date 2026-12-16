/// What Insights measures over time: time in the app, listening to the Quran (open or not),
/// and reading it in the reader.
enum InsightMetric: String, CaseIterable, Identifiable {
    case app, listening, reading

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .app: "insightsApp"
        case .listening: "insightsListening"
        case .reading: "insightsReading"
        }
    }

    var symbol: String {
        switch self {
        case .app: "iphone"
        case .listening: "headphones"
        case .reading: "book"
        }
    }
}
