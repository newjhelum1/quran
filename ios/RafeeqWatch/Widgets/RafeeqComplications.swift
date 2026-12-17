import RafeeqCore
import SwiftUI
import WidgetKit

/// The complications: the next prayer, its time and how long until it, on any watch face.
@main
struct RafeeqComplications: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextPrayer", provider: PrayerProvider()) { entry in
            ComplicationView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName(tr("watchNextPrayer"))
        .description(tr("watchComplicationDescription"))
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline, .accessoryCorner])
    }
}

struct PrayerEntry: TimelineEntry {
    let date: Date
    let config: WatchConfig?
    let previous: WatchPrayer?
    let next: WatchPrayer?
}

/// An entry now and one as each prayer comes, for a day and a half; then the next batch.
struct PrayerProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry {
        PrayerEntry(date: .now, config: nil, previous: nil, next: WatchPrayer(prayer: .asr, date: .now.addingTimeInterval(5400)))
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        completion(entry(at: .now, WatchConfig.load()) ?? placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        guard let config = WatchConfig.load() else {
            // No settings yet: look again in a while.
            let empty = PrayerEntry(date: .now, config: nil, previous: nil, next: nil)
            completion(Timeline(entries: [empty], policy: .after(.now.addingTimeInterval(1800))))
            return
        }
        var entries: [PrayerEntry] = []
        var at = Date.now
        let end = at.addingTimeInterval(36 * 3600)
        while at < end, entries.count < 16, let entry = entry(at: at, config) {
            entries.append(entry)
            guard let next = entry.next?.date, next > at else { break }
            at = next.addingTimeInterval(1)
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func entry(at date: Date, _ config: WatchConfig?) -> PrayerEntry? {
        guard let config else { return nil }
        let (previous, next) = config.previousAndNext(date)
        return PrayerEntry(date: date, config: config, previous: previous, next: next)
    }
}

struct ComplicationView: View {
    let entry: PrayerEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let next = entry.next {
            let name = prayerName(next.prayer, on: next.date)
            let clock = entry.config?.clock(next.date) ?? ""
            let since = entry.previous?.date ?? entry.date
            switch family {
            case .accessoryCircular:
                ProgressView(timerInterval: since...max(next.date, since.addingTimeInterval(1)), countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    VStack(spacing: 0) {
                        Image(systemName: icon(next.prayer)).font(.system(size: 11, weight: .semibold))
                        Text(name).font(.system(size: 10, weight: .semibold)).minimumScaleFactor(0.6).lineLimit(1)
                    }
                }
                .progressViewStyle(.circular)
                .widgetAccentable()
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 4) {
                        Image(systemName: icon(next.prayer))
                        Text(name).fontWeight(.semibold)
                    }
                    .font(.headline)
                    .widgetAccentable()
                    Text(clock).font(.body)
                    Text(next.date, style: .timer)
                        .font(.body.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .accessoryCorner:
                Image(systemName: icon(next.prayer))
                    .font(.title3)
                    .widgetAccentable()
                    .widgetLabel {
                        Text("\(name) \(clock)")
                    }
            default:
                // Inline: one line over the time.
                Text("\(name) \(clock)")
            }
        } else {
            Image(systemName: "location.slash")
                .widgetLabel { Text(tr("appTitle")) }
        }
    }

    private func icon(_ prayer: Prayer) -> String {
        switch prayer {
        case .fajr: "sun.haze"
        case .sunrise: "sunrise"
        case .dhuhr: "sun.max"
        case .asr: "sun.min"
        case .maghrib: "sunset"
        case .isha, .none: "moon.stars"
        }
    }
}
