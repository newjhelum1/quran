import SwiftUI

/// The Qur'an tab's lists: inset grouped, a little in from the screen's edges, starting just
/// under the header, the keyboard going as they scroll.
struct QuranListStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .listStyle(.insetGrouped)
            .listSectionSpacing(.compact)
            .contentMargins(.horizontal, 12, for: .scrollContent)
            .contentMargins(.top, 4, for: .scrollContent)
            .scrollDismissesKeyboard(.immediately)
    }
}
