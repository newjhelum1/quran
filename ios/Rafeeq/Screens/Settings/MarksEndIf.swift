import SwiftUI

/// Marks a row as the sheet's last for `fitsSheetToContent`, when it is the last.
struct MarksEndIf: ViewModifier {
    let last: Bool
    @Binding var end: CGFloat

    func body(content: Content) -> some View {
        if last { content.marksSheetEnd($end) } else { content }
    }
}
