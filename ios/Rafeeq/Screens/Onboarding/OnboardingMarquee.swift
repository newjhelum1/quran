import SwiftUI

/// Everything the app does, as rows of names drifting past at their own pace, the middle one the
/// other way, fading out at the edges. The rows slide in one after another.
struct OnboardingMarquee: View {
    let shown: Bool
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var still

    private static let rows: [[(String, String)]] = [
        [("clock.fill", "prayerTimes"), ("book.fill", "quran"), ("safari.fill", "qibla"), ("text.book.closed.fill", "sixteenLineQuran"), ("character.book.closed.fill", "translationLabel"), ("moon.zzz.fill", "sleepTimer")],
        [("calendar", "hijriCalendarTitle"), ("sparkles", "asmaulhusna"), ("figure.stand", "dailyPrayerLabel"), ("sun.max.fill", "dailyAyah"), ("bookmark.fill", "bookmarks"), ("moon.stars.fill", "ramadanCalendarTitle")],
        [("photo.on.rectangle.angled", "homeAyahPicture"), ("chart.bar.fill", "insights"), ("hourglass", "homeLayoutCountdown"), ("gift.fill", "eidCard"), ("slider.horizontal.3", "calculationMethod"), ("magnifyingglass", "search")],
    ]

    var body: some View {
        VStack(spacing: 12) {
            ForEach(Self.rows.indices, id: \.self) { r in
                let from: CGFloat = r.isMultiple(of: 2) ? 80 : -80
                OnboardingMarqueeRow(items: Self.rows[r], speed: [26, 20, 30][r], reverse: r == 1, active: active)
                    .offset(x: shown || still ? 0 : from)
                    .opacity(shown ? 1 : 0)
                    .animation(still ? .easeOut(duration: 0.3) : .smooth(duration: 0.9).delay(0.6 + Double(r) * 0.12), value: shown)
            }
        }
        .mask {
            LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.12),
                                   .init(color: .black, location: 0.88), .init(color: .clear, location: 1)],
                           startPoint: .leading, endPoint: .trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

/// One row: its names twice over, side by side, slid along without end.
private struct OnboardingMarqueeRow: View {
    let items: [(String, String)]
    let speed: Double
    let reverse: Bool
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var width: CGFloat = 0

    var body: some View {
        TimelineView(.animation(paused: !active || still)) { context in
            let travelled = still || width == 0 ? 0 : CGFloat((context.date.timeIntervalSinceReferenceDate * speed).truncatingRemainder(dividingBy: Double(width)))
            Color.clear
                .frame(height: 46)
                .overlay(alignment: .leading) {
                    HStack(spacing: 0) {
                        set.onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
                        set
                    }
                    .fixedSize()
                    .offset(x: reverse ? travelled - width : -travelled)
                }
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    private var set: some View {
        HStack(spacing: 10) {
            ForEach(items.indices, id: \.self) { i in
                OnboardingMarqueePill(symbol: items[i].0, title: tr(items[i].1))
            }
        }
        .padding(.trailing, 10)
    }
}

private struct OnboardingMarqueePill: View {
    let symbol: String
    let title: String
    @Environment(\.palette) private var p

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(p.accent)
            Text(title)
                .settingsFont(.subheadline)
                .fontWeight(.medium)
                .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: .capsule)
        .overlay { Capsule().strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5) }
    }
}
