import SwiftUI

/// Tells when the person has scrolled and let go (iOS 18 and later; before that, the reader
/// always follows the recitation).
struct UserScrollWatch: ViewModifier {
    let ended: () -> Void
    @State private var touched = false

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.onScrollPhaseChange { _, phase in
                if phase == .interacting {
                    touched = true
                    // Scrolling is reading, for Insights.
                    Insights.shared.touch()
                }
                if phase == .idle, touched {
                    touched = false
                    ended()
                }
            }
        } else {
            content
        }
    }
}
