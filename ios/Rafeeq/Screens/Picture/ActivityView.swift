import SwiftUI
import UIKit

/// A picture made to share, for the share sheet to show.
struct SharedPicture: Identifiable {
    let id = UUID()
    /// The picture, saved as a PNG.
    let file: URL
}

/// The system share sheet.
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]
    /// Called once something was sent or saved, not when the sheet was simply closed.
    var completed: () -> Void = {}

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        let completed = completed
        controller.completionWithItemsHandler = { _, done, _, _ in
            if done { Task { @MainActor in completed() } }
        }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
