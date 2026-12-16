import SwiftUI

/// A waxing crescent: a disc minus an offset disc.
struct CardCrescent: Shape {
    func path(in rect: CGRect) -> Path {
        let disc = CGPath(ellipseIn: rect, transform: nil)
        let bite = CGPath(ellipseIn: rect.offsetBy(dx: rect.width * 0.31, dy: -rect.height * 0.19), transform: nil)
        return Path(disc.subtracting(bite))
    }
}
