import SwiftUI

/// Shrinks a touch while pressed and springs back on release, as the Android app's
/// Modifier.pressable. No highlight.
struct Pressable: ButtonStyle {
    var scale: CGFloat = 0.98
    @Environment(\.accessibilityReduceMotion) private var still

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && !still
        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(pressed ? scale : 1)
            .animation(Motion.easeOut(configuration.isPressed ? Motion.press : Motion.release), value: configuration.isPressed)
    }
}

extension View {
    /// The view as a button that shrinks a touch while pressed.
    func pressable(scale: CGFloat = 0.98, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { self }.buttonStyle(Pressable(scale: scale))
    }
}

/// Room under a tab's list; the tab bar and mini player keep their own room in the safe area.
let tabBottomPadding: CGFloat = 24
/// Room under a pushed screen's list; the home indicator and the mini player keep their own
/// room in the safe area, as on the tabs.
let screenBottomPadding: CGFloat = 24
