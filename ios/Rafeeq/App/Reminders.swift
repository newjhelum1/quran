import BackgroundTasks
import RafeeqCore
import UIKit
import UserNotifications

/**
 * Prayer reminders as local notifications. iOS keeps at most 64 waiting, so the
 * soonest ones over the next ten days are scheduled, and the list is topped up
 * whenever the app opens, whenever a setting that moves the times changes, and
 * from a background refresh near midnight.
 */
@MainActor @Observable
final class Reminders: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Reminders()

    /// Listed in Info.plist's BGTaskSchedulerPermittedIdentifiers.
    nonisolated static let refreshTask = "com.sazen.rafeeq.quran.prayertimes.qiblah.reminders"
    private static let prefix = "prayer-"
    /// Room left under iOS's 64 for anything else.
    private static let limit = 60

    /// Whether Rafeeq may show notifications; nil until asked.
    private(set) var allowed: Bool?
    @ObservationIgnored private var pending: Task<Void, Never>?
    private let center = UNUserNotificationCenter.current()

    /// Call while the app launches: the background refresh must be registered by then.
    func start() {
        center.delegate = self
        RafeeqCore.Settings.shared.onRemindersChanged = { [weak self] in self?.scheduleSoon() }
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.refreshTask, using: nil, launchHandler: Self.refresh)
    }

    /// The background refresh. iOS calls it on a queue of its own, not the main one, so it must
    /// not be the main actor's (a closure made in `start()` was, and crashed the app there).
    nonisolated private static func refresh(_ task: BGTask) {
        nonisolated(unsafe) let task = task
        let work = Task { @MainActor in
            await Reminders.shared.schedule()
            task.setTaskCompleted(success: !Task.isCancelled)
        }
        task.expirationHandler = { work.cancel() }
    }

    /// Settings often change a few at a time: schedule once they settle.
    func scheduleSoon() {
        pending?.cancel()
        pending = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            await schedule()
        }
    }

    func refreshPermission() async {
        let status = await center.notificationSettings().authorizationStatus
        allowed = status == .notDetermined ? nil : [.authorized, .provisional, .ephemeral].contains(status)
    }

    /// Asks for permission if it was never asked. True when notifications may be shown.
    func requestPermission() async -> Bool {
        if (await center.notificationSettings()).authorizationStatus == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        }
        await refreshPermission()
        return allowed == true
    }

    /// Turns a reminder on or off; turning one on asks for permission first.
    func set(_ key: NotifKey, _ on: Bool) {
        Task {
            if on, !(await requestPermission()) {
                openSettings()
                return
            }
            RafeeqCore.Settings.shared.setNotificationEnabled(key, on)
        }
    }

    func openSettings() {
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
    }

    /// Replaces the waiting prayer reminders (and the ayahs of the day) with the current plan.
    func schedule() async {
        await refreshPermission()
        let waiting = await center.pendingNotificationRequests().map(\.identifier)
            .filter { $0.hasPrefix(Self.prefix) || $0.hasPrefix(Self.ayahPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: waiting)
        let settings = RafeeqCore.Settings.shared
        guard allowed == true else { return }
        var room = Self.limit
        if DailyAyah.shared.notify {
            room -= await scheduleAyahs(settings.language)
        }
        guard let location = settings.location else {
            submitRefresh()
            return
        }
        let plan = ReminderPlan.make(
            location: location,
            settings: settings.notifications,
            method: settings.calcMethod,
            asr: settings.asrMethod,
            highLatitude: settings.highLatitude,
            hijriCorrection: settings.hijriCorrection,
            language: settings.language
        ).prefix(room)
        for reminder in plan {
            try? await center.add(request(reminder))
        }
        submitRefresh()
    }

    private static let ayahPrefix = "ayah-"
    /// The days ahead the ayah of the day is scheduled for.
    private static let ayahDays = 7

    /// The ayah of the day at 9 AM for the coming days, its meaning in the app's language. Returns how many.
    private func scheduleAyahs(_ language: AppLanguage) async -> Int {
        let today = LocalDate.today()
        let now = LocalDateTime.now()
        var added = 0
        for day in 0..<Self.ayahDays {
            let date = today.plusDays(day)
            let at = date.atTime(DailyAyah.hour, 0)
            guard now < at else { continue }
            let pick = DailyAyah.of(date)
            guard let text = await DailyAyah.text(pick, language) else { continue }
            let content = UNMutableNotificationContent()
            content.title = (language == .urdu ? "آج کی آیت" : "Ayah of the Day") + " · " + DailyAyah.reference(pick, language)
            content.body = text
            content.threadIdentifier = "dailyAyah"
            content.sound = .default
            content.userInfo = ["open": "dailyAyah"]
            let parts = DateComponents(calendar: Calendar(identifier: .gregorian), timeZone: .current,
                                       year: date.year, month: date.month, day: date.day, hour: DailyAyah.hour, minute: 0)
            let request = UNNotificationRequest(identifier: "\(Self.ayahPrefix)\(date)", content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
            try? await center.add(request)
            added += 1
        }
        return added
    }

    private func request(_ reminder: PlannedReminder) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.threadIdentifier = "prayer"
        content.interruptionLevel = .timeSensitive
        switch reminder.sound {
        case .silent: content.sound = nil
        case .default: content.sound = .default
        // Notification sounds play for at most 30 seconds; the azan is 29.
        case .azan:
            content.sound = UNNotificationSound(named: UNNotificationSoundName("azan1.caf"))
            // Insights counts the azans that played.
            content.userInfo["azan"] = true
        }
        let date = Date(timeIntervalSince1970: Double(reminder.at) / 1000)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        var parts = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        parts.timeZone = .current
        return UNNotificationRequest(identifier: reminder.id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
    }

    /// Tops the reminders up shortly after midnight, even if the app stays closed.
    private func submitRefresh() {
        let calendar = Calendar.current
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: Date())) else { return }
        let request = BGAppRefreshTaskRequest(identifier: Self.refreshTask)
        request.earliestBeginDate = tomorrow.addingTimeInterval(5 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    /// Debug builds: an azan reminder [seconds] from now, to try the sound.
    func scheduleTest(seconds: Int) async {
        guard await requestPermission() else { return }
        let settings = RafeeqCore.Settings.shared
        let reminder = PlannedReminder(
            id: "test-azan",
            key: .maghrib,
            at: Int(Date().addingTimeInterval(Double(seconds)).timeIntervalSince1970 * 1000),
            title: "Test · \(ReminderPlan.title(.maghrib, settings.language, friday: false))",
            body: ReminderPlan.body(.maghrib, settings.language, city: settings.location?.city),
            sound: .azan
        )
        try? await center.add(request(reminder))
    }

    // MARK: - UNUserNotificationCenterDelegate

    /// A reminder that comes while Rafeeq is open still shows and sounds.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    /// The ayah of the day's notification opens the app at Home's ayah.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let open = response.notification.request.content.userInfo["open"] as? String
        if open == "dailyAyah" {
            await MainActor.run { DailyAyah.shared.request() }
        }
    }
}
