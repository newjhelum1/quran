import SwiftUI

/// Wide screens (iPad, Mac): lists keep a comfortable reading width in the middle of the
/// window instead of running from edge to edge; on the iPhone they keep their 12 points.
private struct ReadableMargins: ViewModifier {
    let width: CGFloat
    @State private var margins = Margins(leading: 12, trailing: 12)

    func body(content: Content) -> some View {
        content
            .contentMargins(.leading, margins.leading, for: .scrollContent)
            .contentMargins(.trailing, margins.trailing, for: .scrollContent)
            .onGeometryChange(for: Margins.self) { geo in
                let margin = readableMargin(geo, width)
                return Margins(leading: margin + sidebarUnderList(geo), trailing: margin)
            } action: { margins = $0 }
    }

    struct Margins: Equatable {
        let leading: CGFloat
        let trailing: CGFloat
    }
}

/// The side margin that centres [width] of content in this view. Beside the sidebar the system
/// still reports the sidebar's width as a leading inset, though nothing covers the view: only
/// an inset the view really sits under (a floating sidebar) is taken off.
func readableMargin(_ geo: GeometryProxy, _ width: CGFloat) -> CGFloat {
    let covered = max(0, geo.safeAreaInsets.leading - geo.frame(in: .global).minX)
    let room = geo.size.width - covered - geo.safeAreaInsets.trailing
    return max(12, ((room - width) / 2).rounded())
}

/// On the Mac a list beside the sidebar runs on under it, from the window's edge, and counts
/// its margins from there: the sidebar's width goes on top of the leading one.
private func sidebarUnderList(_ geo: GeometryProxy) -> CGFloat {
    #if targetEnvironment(macCatalyst)
    let leading = geo.safeAreaInsets.leading
    return leading > 0 && geo.frame(in: .global).minX >= leading ? leading : 0
    #else
    0
    #endif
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
    static let list: CGFloat = 820
    /// Home, the names and the calendar: cards and grids, filling all but the widest windows,
    /// their grids taking more columns as the room grows.
    static let board: CGFloat = 1600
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

/// The app's theme on its windows themselves: on the Mac the toolbar and title bar are drawn
/// by the window, and would follow the Mac's own light or dark mode instead of the app's.
@MainActor
enum WindowTheme {
    static func apply(_ style: UIUserInterfaceStyle) {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows { window.overrideUserInterfaceStyle = style }
        }
    }
}
