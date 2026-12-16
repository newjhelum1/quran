import SwiftUI

/// Watches for a return from the iPhone's settings, where notifications may have been allowed.
struct NotificationPermissionWatch: ViewModifier {
    @Environment(\.scenePhase) private var phase

    func body(content: Content) -> some View {
        content
            .task { await Reminders.shared.refreshPermission() }
            .onChange(of: phase) {
                if phase == .active { Task { await Reminders.shared.schedule() } }
            }
    }
}
