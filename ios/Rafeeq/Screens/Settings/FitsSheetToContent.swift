import SwiftUI

/// Sizes a sheet to end just under its last row (or footer), so no empty space sits below it.
///
/// The height is the distance from the sheet's top to the bottom of the row marked with
/// `marksSheetEnd`. It is worked out only when the marked row moves: the sheet's top moving
/// on its own is the sheet sliding (or being resized), and fitting to it then made the sheet
/// chase its own animation for about a second before it settled. The list's own bottom padding and the home indicator's room are left out (the
/// system adds the latter below a sheet's height). The chosen detent is moved to the height:
/// a sheet keeps the detent it opened at when only the set of detents changes.
struct FitsSheetToContent: ViewModifier {
    /// Where the marked row ends, on screen.
    let end: CGFloat
    @State private var top: CGFloat?
    @State private var height: CGFloat?
    @State private var detent: PresentationDetent = .medium

    func body(content: Content) -> some View {
        content
            // The sheet holds all its rows, so a swipe inside it moves the sheet: down closes it,
            // up does nothing.
            .presentationContentInteraction(.resizes)
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { top = $0 }
            .onChange(of: end) { fit() }
            .presentationDetents(height.map { [.height($0)] } ?? [.medium], selection: $detent)
    }

    private func fit() {
        guard let top, end > top else { return }
        let new = (end - top + 16).rounded(.up)
        guard abs(new - (height ?? 0)) > 1 else { return }
        height = new
        detent = .height(new)
    }
}

extension View {
    /// Fits the sheet (put it on the sheet's outermost view) to the row marked with `marksSheetEnd`.
    func fitsSheetToContent(end: CGFloat) -> some View { modifier(FitsSheetToContent(end: end)) }

    /// Marks the sheet's last row (or footer) for `fitsSheetToContent`.
    func marksSheetEnd(_ end: Binding<CGFloat>) -> some View {
        onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { end.wrappedValue = $0 }
    }
}
