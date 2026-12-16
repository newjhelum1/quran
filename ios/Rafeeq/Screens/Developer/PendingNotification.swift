#if DEBUG
import Foundation
import UserNotifications

/// A local notification iOS is waiting to deliver: the prayer reminders, the ayahs of the day
/// and any test, with the time it will next fire.
struct PendingNotification: Identifiable {
    let id: String
    let title: String
    let body: String
    let next: Date?

    init(_ request: UNNotificationRequest) {
        id = request.identifier
        title = request.content.title
        body = request.content.body
        next = switch request.trigger {
        case let calendar as UNCalendarNotificationTrigger: calendar.nextTriggerDate()
        case let interval as UNTimeIntervalNotificationTrigger: interval.nextTriggerDate()
        default: nil
        }
    }

    /// Every pending notification, soonest first; those without a date go last.
    static func all() async -> [PendingNotification] {
        await UNUserNotificationCenter.current().pendingNotificationRequests()
            .map(PendingNotification.init)
            .sorted { ($0.next ?? .distantFuture) < ($1.next ?? .distantFuture) }
    }

    /// The permission iOS has given the app, in words.
    static func permission() async -> String {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .authorized: "Allowed"
        case .denied: "Denied"
        case .notDetermined: "Not asked yet"
        case .provisional: "Provisional"
        case .ephemeral: "Ephemeral"
        @unknown default: "Unknown"
        }
    }

    /// A plain notification in five seconds, to check that notifications arrive.
    static func scheduleTest() async throws {
        let content = UNMutableNotificationContent()
        content.title = "Test notification"
        content.body = "Sent from the Developer screen five seconds ago."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        let request = UNNotificationRequest(identifier: "developer-test", content: content, trigger: trigger)
        try await UNUserNotificationCenter.current().add(request)
    }
}
#endif
