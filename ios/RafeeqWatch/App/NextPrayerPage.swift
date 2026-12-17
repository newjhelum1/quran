import RafeeqCore
import SwiftUI

/// The first page: the next prayer, the time left to it counting down, its time, how far the
/// day has come since the last one, the Hijri date and the place.
struct NextPrayerPage: View {
    let config: WatchConfig

    var body: some View {
        // Each minute, and right as a prayer comes, the next one is worked out again.
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let (previous, next) = config.previousAndNext(context.date)
            let span = next.date.timeIntervalSince(previous.date)
            let done = span > 0 ? min(max(context.date.timeIntervalSince(previous.date) / span, 0), 1) : 0
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    if let hijri = config.hijriText(context.date) {
                        Text(hijri)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(WatchColor.gold)
                    }
                    Text(tr("timeUntilPrayer", prayerName(next.prayer, on: next.date)))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text(timerInterval: context.date...max(next.date, context.date), countsDown: true)
                        .font(.system(size: 34, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    ProgressView(value: done)
                        .tint(WatchColor.gold)
                    HStack {
                        Text(prayerName(next.prayer, on: next.date))
                            .font(.headline)
                        Spacer(minLength: 4)
                        Text(config.clock(next.date))
                            .font(.headline)
                            .foregroundStyle(WatchColor.gold)
                    }
                    .padding(.top, 2)
                    if let city = config.city {
                        Label(city, systemImage: "location.fill")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .containerBackground(WatchColor.deepTeal.gradient, for: .tabView)
        }
        .navigationTitle(tr("appTitle"))
    }
}
