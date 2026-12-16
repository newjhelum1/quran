import SwiftUI

/// The location sheet (NativeLocationSheet), which anywhere can open with show().
@MainActor @Observable final class LocationSheet {
    static let shared = LocationSheet()
    var visible = false

    func show() { visible = true }
}

extension View {
    /// Presents the location sheet whenever it is asked for.
    func locationSheetHost() -> some View { modifier(LocationSheetHost()) }
}

private struct LocationSheetHost: ViewModifier {
    @State private var sheet = LocationSheet.shared

    func body(content: Content) -> some View {
        content.sheet(isPresented: $sheet.visible) { NativeLocationSheet() }
    }
}
