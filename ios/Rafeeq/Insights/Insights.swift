import Foundation
import Observation
import UserNotifications

/**
 * What the person has done with the app, kept on this device only (never sent anywhere):
 * seconds a day in the app, listening to the Quran (in the background too) and reading it
 * in the reader, the azans that played, the times the app was shared, the pictures shared,
 * and when it was first
 * opened. A tick every few seconds adds to today's totals:
 * - the app, while it is on screen;
 * - listening, while a recitation plays, whatever is on screen;
 * - reading, while the reader is on screen and was scrolled or tapped in the last minute.
 */
@MainActor @Observable
final class Insights {
    static let shared = Insights()

    /// Seconds a day, by "yyyy-MM-dd" and then metric.
    private(set) var days: [String: [String: Int]]
    private(set) var shares: Int
    /// Ayah and name pictures sent or saved from the share sheet.
    private(set) var pictures: Int
    private(set) var azans: Int
    /// When the app was first opened (for those who had it before Insights: when it was installed).
    let joined: Date
    /// When Insights began counting: nothing from before it is in the numbers.
    let started: Date

    @ObservationIgnored private let store = UserDefaults.standard
    @ObservationIgnored private var active = false
    @ObservationIgnored private var reading = false
    @ObservationIgnored private var lastTouch = Date.distantPast
    @ObservationIgnored private var ticker: Task<Void, Never>?

    private static let tick = 5
    /// Reading stops counting after this long without a scroll or tap.
    private static let idle: TimeInterval = 60
    /// Days kept: a little over a year.
    private static let keep = 400

    private init() {
        if let saved = UserDefaults.standard.object(forKey: "insights.started") as? Date {
            started = saved
        } else {
            started = .now
            UserDefaults.standard.set(started, forKey: "insights.started")
        }
        days = store.dictionary(forKey: "insights.days") as? [String: [String: Int]] ?? [:]
        shares = store.integer(forKey: "insights.shares")
        pictures = store.integer(forKey: "insights.pictures")
        azans = store.integer(forKey: "insights.azans")
        if let saved = store.object(forKey: "insights.joined") as? Date {
            joined = saved
        } else {
            // The documents folder is made when the app is installed.
            let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            let made = documents.flatMap { try? FileManager.default.attributesOfItem(atPath: $0.path)[.creationDate] as? Date }
            joined = min(made ?? .now, .now)
            store.set(joined, forKey: "insights.joined")
        }
    }

    func start() {
        guard ticker == nil else { return }
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Self.tick))
                self?.count()
            }
        }
    }

    func setActive(_ on: Bool) { active = on }

    /// The reader came on screen, or went.
    func readerShown(_ on: Bool) {
        reading = on
        touch()
    }

    /// A scroll or tap in the reader: the person is reading.
    func touch() { lastTouch = .now }

    func countShare() {
        shares += 1
        store.set(shares, forKey: "insights.shares")
    }

    func countPicture() {
        pictures += 1
        store.set(pictures, forKey: "insights.pictures")
    }

    /// Counts the azan reminders that have played since the last look: each one waiting is
    /// noted with its time, and once that time has passed and it waits no more, it played.
    func countAzans() async {
        let pending = await UNUserNotificationCenter.current().pendingNotificationRequests()
        var watch = store.dictionary(forKey: "insights.azanWatch") as? [String: Double] ?? [:]
        let waiting = Set(pending.map(\.identifier))
        let now = Date.now.timeIntervalSince1970
        let played = watch.filter { !waiting.contains($0.key) && $0.value <= now }
        if !played.isEmpty {
            azans += played.count
            store.set(azans, forKey: "insights.azans")
        }
        watch = watch.filter { waiting.contains($0.key) }
        for request in pending where request.content.userInfo["azan"] as? Bool == true {
            if let trigger = request.trigger as? UNCalendarNotificationTrigger, let at = trigger.nextTriggerDate() {
                watch[request.identifier] = at.timeIntervalSince1970
            }
        }
        store.set(watch, forKey: "insights.azanWatch")
    }

    // MARK: - Reading the numbers

    func seconds(_ metric: InsightMetric, on day: Date) -> Int {
        days[Self.key(day)]?[metric.rawValue] ?? 0
    }

    /// The seconds over the [count] days ending [daysAgo] days before today.
    func seconds(_ metric: InsightMetric, days count: Int, endingDaysAgo daysAgo: Int = 0) -> Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return (daysAgo..<(daysAgo + count)).reduce(0) { sum, back in
            sum + seconds(metric, on: calendar.date(byAdding: .day, value: -back, to: today) ?? today)
        }
    }

    func total(_ metric: InsightMetric) -> Int {
        days.values.reduce(0) { $0 + ($1[metric.rawValue] ?? 0) }
    }

    /// Whole days since the app was first opened, today included.
    var daysSinceJoined: Int {
        let calendar = Calendar.current
        let span = calendar.dateComponents([.day], from: calendar.startOfDay(for: joined), to: calendar.startOfDay(for: .now)).day ?? 0
        return max(span + 1, 1)
    }

    var daysActive: Int { days.values.filter { ($0[InsightMetric.app.rawValue] ?? 0) > 0 }.count }

    /// Days in a row with the app opened, up to today (or yesterday, if not yet today).
    var streak: Int {
        let calendar = Calendar.current
        var day = calendar.startOfDay(for: .now)
        if seconds(.app, on: day) == 0 { day = calendar.date(byAdding: .day, value: -1, to: day) ?? day }
        var run = 0
        while seconds(.app, on: day) > 0 {
            run += 1
            day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return run
    }

    // MARK: - Counting

    private func count() {
        let playing = QuranAudio.shared.state.isPlaying
        let reads = active && reading && Date.now.timeIntervalSince(lastTouch) < Self.idle
        guard active || playing else { return }
        let key = Self.key(.now)
        var today = days[key] ?? [:]
        if active { today[InsightMetric.app.rawValue, default: 0] += Self.tick }
        if playing { today[InsightMetric.listening.rawValue, default: 0] += Self.tick }
        if reads { today[InsightMetric.reading.rawValue, default: 0] += Self.tick }
        days[key] = today
        if days.count > Self.keep, let oldest = days.keys.min() { days[oldest] = nil }
        store.set(days, forKey: "insights.days")
    }

    private static func key(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
