import SwiftUI

/// How many of the app's sheets are up. RootView softly blurs the screen behind while any is,
/// as the Android app does.
@MainActor @Observable final class SheetBlur {
    static let shared = SheetBlur()
    private(set) var open = 0

    /// How far the screen behind blurs, in points: a little, so it still reads as the same screen.
    static let radius: CGFloat = 6

    func opened() { withAnimation(.easeOut(duration: 0.4)) { open += 1 } }
    func closed() { withAnimation(.easeInOut(duration: 0.3)) { open = max(0, open - 1) } }
}

extension View {
    /// On a sheet's content: the screen behind blurs while the sheet is up.
    func blursBehind() -> some View {
        onAppear { SheetBlur.shared.opened() }
            .onDisappear { SheetBlur.shared.closed() }
    }
}
