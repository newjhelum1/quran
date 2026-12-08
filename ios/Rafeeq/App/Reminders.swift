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
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.refreshTask, using: nil) { task in
            nonisolated(unsafe) let task = task
            Task { @MainActor in
                await Reminders.shared.schedule()
                task.setTaskCompleted(success: true)
            }
        }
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

    /// Replaces the waiting prayer reminders with the current plan.
    func schedule() async {
        await refreshPermission()
        let waiting = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(Self.prefix) }
        center.removePendingNotificationRequests(withIdentifiers: waiting)
        let settings = RafeeqCore.Settings.shared
        guard allowed == true, let location = settings.location else { return }
        let plan = ReminderPlan.make(
            location: location,
            settings: settings.notifications,
            method: settings.calcMethod,
            asr: settings.asrMethod,
            highLatitude: settings.highLatitude,
            hijriCorrection: settings.hijriCorrection,
            language: settings.language
        ).prefix(Self.limit)
        for reminder in plan {
            try? await center.add(request(reminder))
        }
        submitRefresh()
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
        case .azan: content.sound = UNNotificationSound(named: UNNotificationSoundName("azan1.caf"))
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
            body: ReminderPlan.body(settings.language),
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
}
