import SwiftUI

/// Wide screens (iPad, Mac): lists keep a comfortable reading width in the middle of the
/// window instead of running from edge to edge; on the iPhone they keep their 12 points.
private struct ReadableMargins: ViewModifier {
    let width: CGFloat
    @State private var margin: CGFloat = 12

    func body(content: Content) -> some View {
        content
            .contentMargins(.horizontal, margin, for: .scrollContent)
            // The room between the safe area's sides (a floating sidebar covers the list's start).
            .onGeometryChange(for: CGFloat.self) { $0.size.width - $0.safeAreaInsets.leading - $0.safeAreaInsets.trailing } action: { room in
                margin = max(12, ((room - width) / 2).rounded())
            }
    }
}

extension View {
    /// The list's content, at most [width] wide, in the middle; 12 points at its sides at least.
    func readableMargins(_ width: CGFloat = ReadableWidth.list) -> some View {
        modifier(ReadableMargins(width: width))
    }
}

/// The widest each kind of page runs on a big screen.
enum ReadableWidth {
    /// Settings-like lists and pickers.
    static let list: CGFloat = 760
    /// Home, Insights and the calendar: cards and grids, a little wider.
    static let board: CGFloat = 1040
    /// The Qur'an's text: lines short enough to read.
    static let reading: CGFloat = 860
}

/// Whether this runs on a Mac (Mac Catalyst).
var isMac: Bool {
    #if targetEnvironment(macCatalyst)
    true
    #else
    false
    #endif
}

extension View {
    /// The window's title on the Mac, where the system bar's middle goes into the toolbar
    /// and a custom title view isn't shown; elsewhere nothing changes.
    func macTitle(_ title: String) -> some View {
        #if targetEnvironment(macCatalyst)
        navigationTitle(title)
        #else
        self
        #endif
    }
}
