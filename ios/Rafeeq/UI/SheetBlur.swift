import SwiftUI
import UIKit

/// How many of the app's sheets are up. RootView softly blurs the screen behind while any is,
/// as the Android app does.
@MainActor @Observable final class SheetBlur {
    static let shared = SheetBlur()
    private(set) var open = 0

    /// How far the screen behind blurs, in points: a little, so it still reads as the same screen.
    static let radius: CGFloat = 6

    func opened() { withAnimation(.easeOut(duration: 0.4)) { open += 1 } }
    func closed() { withAnimation(.easeOut(duration: 0.25)) { open = max(0, open - 1) } }
}

extension View {
    /// On a sheet's content: the screen behind blurs while the sheet is up, and clears as soon
    /// as it starts to go (a swipe down that is let go of blurs it again).
    func blursBehind() -> some View {
        background(SheetWatcher().frame(width: 0, height: 0).allowsHitTesting(false))
    }
}

/// Hears the sheet come and go through UIKit, which says so as the slide starts, where
/// SwiftUI's onDisappear waits until the sheet is gone.
private struct SheetWatcher: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Watcher { Watcher() }
    func updateUIViewController(_ controller: Watcher, context: Context) {}

    final class Watcher: UIViewController {
        private var up = false

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            if !up { up = true; SheetBlur.shared.opened() }
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            if up { up = false; SheetBlur.shared.closed() }
        }

        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            if up { up = false; SheetBlur.shared.closed() }
        }
    }
}
