import CoreText
import SwiftUI

/// The icons the Android app draws, from the same three icon fonts, by code point:
/// Material Icons (Apache 2.0), Cupertino Icons (MIT) and Flutter Islamic Icons
/// (BSD 2-Clause), as the Android app's ui/Icons.kt.
enum Glyph: Hashable, Sendable {
    // Material
    case translate, explore, palette, layers, `public`, schedule, accessTime, notifications, menuBook, chatBubble,
         starBorder, share, bugReport, mail, apps, code, privacyTip, gavel, description, info, tag, arrowBack,
         myLocation, myLocationRounded, check, arrowDown, search, cloudOff, menuBookRounded, twilight, sunny,
         nightlight, cloudy, mosque, locationOff, notificationsActive, volumeUp, close, bookmark, bookmarkBorder,
         play, skipNext, chevronLeft, openInNew, developerMode, chevronRight, skipPrevious, pause, numberedList,
         bulletedList, tune, playCircle, formatSize, translateRounded, textFields, recordVoice, restartAlt, vibration
    // Cupertino
    case clock, calendar, settings, settingsSolid, location, checkMark, locationSlash, photoOnRectangle, bell,
         bellFill, infoCircle, cupertinoPause, cupertinoPlay, cupertinoClear, cupertinoArrowRight,
         cupertinoChevronForward, cupertinoBookmark, cupertinoBookmarkFill, cupertinoShare
    // Flutter Islamic Icons
    case quran, quranSolid, qibla, qiblaSolid, islamicCalendar, allahSolid, muhammadSolid, kaabaSolid, quranBookSolid

    fileprivate var font: IconFont {
        switch self {
        case .clock, .calendar, .settings, .settingsSolid, .location, .checkMark, .locationSlash, .photoOnRectangle,
             .bell, .bellFill, .infoCircle, .cupertinoPause, .cupertinoPlay, .cupertinoClear, .cupertinoArrowRight,
             .cupertinoChevronForward, .cupertinoBookmark, .cupertinoBookmarkFill, .cupertinoShare:
            .cupertino
        case .quran, .quranSolid, .qibla, .qiblaSolid, .islamicCalendar, .allahSolid, .muhammadSolid, .kaabaSolid, .quranBookSolid:
            .islamic
        default:
            .material
        }
    }

    fileprivate var codePoint: UInt32 {
        switch self {
        case .translate: 0xf45e
        case .explore: 0xf037
        case .palette: 0xf24f
        case .layers: 0xf157
        case .public: 0xf2d4
        case .schedule: 0xf339
        case .accessTime: 0xee2d
        case .notifications: 0xf235
        case .menuBook: 0xf1c2
        case .chatBubble: 0xf62f
        case .starBorder: 0xf01cf
        case .share: 0xf378
        case .bugReport: 0xef04
        case .mail: 0xf89b
        case .apps: 0xf56d
        case .vibration: 0xf0275
        case .code: 0xf653
        case .privacyTip: 0xf2d0
        case .gavel: 0xf0c0
        case .description: 0xefae
        case .info: 0xf815
        case .tag: 0xf0216
        case .arrowBack: 0xf572
        case .myLocation: 0xf1fe
        case .myLocationRounded: 0xf8f0
        case .check: 0xf636
        case .arrowDown: 0xf82b
        case .search: 0xf013d
        case .cloudOff: 0xef61
        case .menuBookRounded: 0xf8b4
        case .twilight: 0xf4bd
        case .sunny: 0xf4bc
        case .nightlight: 0xf214
        case .cloudy: 0xf4b8
        case .mosque: 0xf0636
        case .locationOff: 0xf192
        case .notificationsActive: 0xf234
        case .volumeUp: 0xf4a8
        case .close: 0xf647
        case .bookmark: 0xf5d1
        case .bookmarkBorder: 0xf5cf
        case .play: 0xf00a0
        case .skipNext: 0xf0192
        case .chevronLeft: 0xf63a
        case .openInNew: 0xf0034
        case .developerMode: 0xefb6
        case .chevronRight: 0xf63b
        case .skipPrevious: 0xf0193
        case .pause: 0xf0056
        case .numberedList: 0xf793
        case .bulletedList: 0xf792
        case .tune: 0xf0258
        case .playCircle: 0xf00a2
        case .formatSize: 0xf798
        case .translateRounded: 0xf0250
        case .textFields: 0xf021e
        case .recordVoice: 0xf2f3
        case .restartAlt: 0xf0106
        case .clock: 0xf4be
        case .calendar: 0xf5b0
        case .settings: 0xf411
        case .settingsSolid: 0xf412
        case .location: 0xf6ee
        case .checkMark: 0xf3fd
        case .locationSlash: 0xf6f6
        case .photoOnRectangle: 0xf76a
        case .bell: 0xf3e1
        case .bellFill: 0xf3e2
        case .infoCircle: 0xf44c
        case .cupertinoPause: 0xf477
        case .cupertinoPlay: 0xf487
        case .cupertinoClear: 0xf404
        case .cupertinoArrowRight: 0xf50a
        case .cupertinoChevronForward: 0xf3d1
        case .cupertinoBookmark: 0xf3e9
        case .cupertinoBookmarkFill: 0xf3ea
        case .cupertinoShare: 0xf4ca
        case .quran: 0xe81b
        case .quranSolid: 0xe83b
        case .qibla: 0xe81a
        case .qiblaSolid: 0xe838
        case .islamicCalendar: 0xe806
        case .allahSolid: 0xe81f
        case .muhammadSolid: 0xe82f
        case .kaabaSolid: 0xe829
        case .quranBookSolid: 0xe83a
        }
    }
}

private enum IconFont: String {
    case material = "material_icons.otf"
    case cupertino = "cupertino_icons.ttf"
    case islamic = "islamic_icons.ttf"
}

/// Glyph outlines from the icon fonts, read once and kept.
private final class GlyphOutlines: @unchecked Sendable {
    static let shared = GlyphOutlines()
    private let lock = NSLock()
    private var fonts: [IconFont: CTFont] = [:]
    private var outlines: [Glyph: (path: CGPath, ink: CGRect)] = [:]
    /// Outlines are read at this size and scaled.
    static let unit: CGFloat = 100

    func outline(_ glyph: Glyph) -> (path: CGPath, ink: CGRect) {
        lock.lock()
        defer { lock.unlock() }
        if let hit = outlines[glyph] { return hit }
        let font = font(glyph.font)
        var chars = Array(String(UnicodeScalar(glyph.codePoint)!).utf16)
        var glyphs = [CGGlyph](repeating: 0, count: chars.count)
        CTFontGetGlyphsForCharacters(font, &chars, &glyphs, chars.count)
        // Font outlines are y-up; flip them for drawing.
        var flip = CGAffineTransform(scaleX: 1, y: -1)
        let path = CTFontCreatePathForGlyph(font, glyphs[0], &flip) ?? CGPath(rect: .zero, transform: nil)
        let result = (path, path.boundingBoxOfPath)
        outlines[glyph] = result
        return result
    }

    private func font(_ which: IconFont) -> CTFont {
        if let f = fonts[which] { return f }
        let url = Bundle.main.url(forResource: which.rawValue, withExtension: nil)!
        let descriptor = (CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as! [CTFontDescriptor])[0]
        let f = CTFontCreateWithFontDescriptor(descriptor, Self.unit, nil)
        fonts[which] = f
        return f
    }
}

/// A glyph's outline drawn as the Android app's AppIcon does: at the box's size, its
/// ink centred, and scaled down only when the ink would not fit.
struct GlyphShape: Shape {
    let glyph: Glyph

    func path(in rect: CGRect) -> Path {
        let (path, ink) = GlyphOutlines.shared.outline(glyph)
        let size = min(rect.width, rect.height)
        var scale = size / GlyphOutlines.unit
        let inkSize = max(ink.width, ink.height) * scale
        if inkSize > size { scale *= size / inkSize }
        let transform = CGAffineTransform(translationX: rect.midX, y: rect.midY)
            .scaledBy(x: scale, y: scale)
            .translatedBy(x: -ink.midX, y: -ink.midY)
        return Path(path).applying(transform)
    }
}

/// An icon in a size × size box.
struct Icon: View {
    let glyph: Glyph
    let color: Color
    var size: CGFloat = 24

    init(_ glyph: Glyph, _ color: Color, _ size: CGFloat = 24) {
        self.glyph = glyph
        self.color = color
        self.size = size
    }

    var body: some View {
        GlyphShape(glyph: glyph).fill(color).frame(width: size, height: size)
    }
}
