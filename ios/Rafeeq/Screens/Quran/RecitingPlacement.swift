import SwiftUI

/// Where the ayah being recited sits in the reader: where following puts it (near the top),
/// or above or below that.
enum RecitingPlacement: Equatable {
    case aligned, above, below

    /// How close to the follow line counts as there.
    static let slack: CGFloat = 56
    /// The follow line, as a share of the visible height from the top.
    static let line: CGFloat = 0.08

    static func of(_ frame: CGRect, in visible: CGRect) -> RecitingPlacement {
        let target = visible.minY + visible.height * line
        if abs(frame.minY - target) <= slack { return .aligned }
        return frame.minY < target ? .above : .below
    }
}
