import CoreGraphics

/// The picture's shape: square, portrait (4:5, a feed post), a story (9:16) or wide (16:9).
enum PictureRatio: String, CaseIterable, Identifiable {
    case square, portrait, story, wide

    var id: String { rawValue }

    var label: String {
        switch self {
        case .square: "1:1"
        case .portrait: "4:5"
        case .story: "9:16"
        case .wide: "16:9"
        }
    }

    /// Width over height.
    var value: CGFloat {
        switch self {
        case .square: 1
        case .portrait: 4 / 5
        case .story: 9 / 16
        case .wide: 16 / 9
        }
    }

    /// The largest picture of this shape that fits in [room].
    func fit(in room: CGSize) -> CGSize {
        let height = min(room.height, room.width / value)
        return CGSize(width: height * value, height: height)
    }
}
