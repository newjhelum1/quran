import RafeeqCore
import SwiftUI

/// The second page: today's times, Fajr to Isha with sunrise; the next prayer stands out.
struct TodayPage: View {
    let config: WatchConfig

    var body: some View {
        // A stack of its own, for the title at the top.
        NavigationStack { list }
    }

    private var list: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let next = config.previousAndNext(context.date).next
            let times = config.times(on: LocalDate.today(now: context.date))
            List(times) { item in
                let isNext = Calendar.current.isDate(item.date, equalTo: next.date, toGranularity: .minute) && item.prayer == next.prayer
                HStack {
                    Text(prayerName(item.prayer, on: item.date))
                        .fontWeight(isNext ? .semibold : .regular)
                    Spacer(minLength: 4)
                    Text(config.clock(item.date))
                        .monospacedDigit()
                        .foregroundStyle(isNext ? WatchColor.gold : .secondary)
                }
                .listRowBackground(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isNext ? WatchColor.teal : Color.white.opacity(0.08))
                )
            }
            .containerBackground(WatchColor.deepTeal.opacity(0.6).gradient, for: .tabView)
        }
        .navigationTitle(tr("watchToday"))
    }
}
