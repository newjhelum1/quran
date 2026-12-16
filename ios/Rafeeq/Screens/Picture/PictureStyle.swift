import SwiftUI

/// The picture's look, the same in every theme: what it is drawn on and the colours of its words.
enum PictureStyle: String, CaseIterable, Identifiable {
    case paper, vintage, torn, manuscript, watercolor, night, starry, geometric, emerald, royal, sand

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .paper: "stylePaper"
        case .vintage: "styleVintage"
        case .torn: "styleTorn"
        case .manuscript: "styleManuscript"
        case .watercolor: "styleWatercolor"
        case .night: "styleNight"
        case .starry: "styleStarry"
        case .geometric: "styleGeometric"
        case .emerald: "styleEmerald"
        case .royal: "styleRoyal"
        case .sand: "styleSand"
        }
    }

    /// The gradient of the plain styles, and the ground of the drawn ones.
    var colors: [Color] {
        switch self {
        case .paper: [Color(hex: 0xFFFFFF), Color(hex: 0xF2F2F6)]
        case .vintage, .torn, .manuscript: [Color(hex: 0xF1E0BC), Color(hex: 0xDCC195)]
        case .watercolor: [Color(hex: 0xFFFDF8), Color(hex: 0xFBF6EE)]
        case .night: [Color(hex: 0x23232A), Color(hex: 0x0B0B0F)]
        case .starry: [Color(hex: 0x0B1238), Color(hex: 0x25124A)]
        case .geometric: [Color(hex: 0x10304A), Color(hex: 0x081A2A)]
        case .emerald: [Color(hex: 0x0E6B63), Color(hex: 0x063F3A)]
        case .royal: ShareGradient.colors
        case .sand: [Color(hex: 0xF7EEDF), Color(hex: 0xEADBC1)]
        }
    }

    var background: LinearGradient {
        LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// The Arabic's and the mark's colour.
    var ink: Color {
        switch self {
        case .paper: Color(hex: 0x111114)
        case .sand: Color(hex: 0x3A2D1E)
        case .vintage, .torn: Color(hex: 0x3B2814)
        case .manuscript: Color(hex: 0x2F1F0E)
        case .watercolor: Color(hex: 0x1E2A33)
        case .night, .emerald, .royal, .starry, .geometric: .white
        }
    }

    /// The translation's and the reference's.
    var sub: Color {
        switch self {
        case .paper: Color(hex: 0x5B5B63)
        case .sand: Color(hex: 0x6E5B43)
        case .vintage, .torn, .manuscript: Color(hex: 0x6B4E2E)
        case .watercolor: Color(hex: 0x4A5560)
        case .geometric: Color(hex: 0xE6D29E)
        case .night, .emerald, .royal, .starry: .white.opacity(0.78)
        }
    }

    /// How far in from the picture's edge the words keep, for a picture of shortest side [side]:
    /// inside the torn sheet, or the manuscript's frame.
    func inset(_ side: CGFloat) -> CGFloat {
        switch self {
        case .torn: side * 0.07
        case .manuscript: side * 0.075
        default: 0
        }
    }

    /// Drawn on nothing: the torn sheet, its edges against whatever it is shared onto.
    var transparent: Bool { self == .torn }
}
