import CoreText
import RafeeqCore
import SwiftUI

/*
 * One mushaf page: a framed block of 16 lines with the surah and juz above and the
 * page number below. Each line is measured and drawn with CoreText on one canvas,
 * far lighter than a text view per word, so pages turn without a hitch.
 */

private let linesPerPage = 16
private let lineInset: CGFloat = 8
/// The font has one light weight; a fine outline, in percent of the size, thickens it.
private let strokePercent: CGFloat = -2

private enum MushafFont {
    static func quran(_ size: CGFloat) -> CTFont { CTFontCreateWithName("AlQuranNeo5x3-Arabic" as CFString, size, nil) }
    static func surahNames(_ size: CGFloat) -> CTFont { CTFontCreateWithName("surah-name-v2" as CFString, size, nil) }
    static func urdu(_ size: CGFloat) -> CTFont { CTFontCreateWithName("NotoNastaliqUrdu-Regular" as CFString, size, nil) }
}

private func ctLine(_ text: String, _ font: CTFont, color: CGColor? = nil, stroke: Bool = false) -> CTLine {
    var attributes: [NSAttributedString.Key: Any] = [.font: font]
    if let color {
        attributes[.foregroundColor] = color
        if stroke {
            attributes[.strokeColor] = color
            attributes[.strokeWidth] = strokePercent
        }
    }
    return CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
}

private func width(_ line: CTLine) -> CGFloat { CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil)) }

private func gap(_ fontSize: CGFloat) -> CGFloat { fontSize * 0.14 }

/// Where everything on a page goes, for a canvas of one size.
struct PageGeometry {
    struct Line {
        enum Kind { case banner(Int), words }
        let kind: Kind
        let words: [String]
        let keys: [Int]?
        /// Word left edges, from the canvas's left.
        let lefts: [CGFloat]
        /// Word widths at the page's font size.
        let widths: [CGFloat]
        /// A line too long for the width is shrunk about its middle.
        let scale: CGFloat
        let gap: CGFloat
        let rukuWord: Int
    }

    let lineHeight: CGFloat
    let top: CGFloat
    let fontSize: CGFloat
    let lines: [Line]

    func lineTop(_ index: Int) -> CGFloat { top + CGFloat(index) * lineHeight }

    /// The ayah (surah * 1000 + ayah) under a point, if any.
    func ayah(at point: CGPoint) -> Int? {
        let index = Int(floor((point.y - top) / lineHeight))
        guard index >= 0, index < lines.count, let keys = lines[index].keys else { return nil }
        let line = lines[index]
        for i in line.lefts.indices where point.x >= line.lefts[i] - line.gap / 2 && point.x <= line.lefts[i] + line.widths[i] * line.scale + line.gap / 2 {
            return keys[i]
        }
        return nil
    }

    /// Lays out [page] (1-based) for a canvas of [size].
    static func make(_ quran: SixteenLineQuran, _ page: Int, _ size: CGSize) -> PageGeometry {
        let lines = quran.pages[page - 1]
        let guess = size.height / CGFloat(linesPerPage)
        // Waqf signs after a line's last word hang past it on the left, so that side keeps extra room.
        let endInset = lineInset + guess * 0.22
        let contentWidth = size.width - lineInset - endInset
        // The two opening pages hold only a few lines, printed larger.
        let slots = lines.count <= 8 ? lines.count + 6 : linesPerPage
        let lineHeight = size.height / CGFloat(slots)
        // One size for the page: as large as the line height allows, shrunk until the widest line fits.
        let base = lineHeight * 0.82
        let baseFont = MushafFont.quran(base)
        func words(_ line: SixteenLine) -> [String]? {
            switch line {
            case .ayahs(let l): l.words
            case .bismillah: quran.bismillah.words
            case .surahName: nil
            }
        }
        let baseWidths: [[CGFloat]] = lines.map { (words($0) ?? []).map { width(ctLine($0, baseFont)) } }
        let natural: [CGFloat] = zip(lines, baseWidths).map { line, w in
            if case .ayahs = line { w.reduce(0, +) + gap(base) * CGFloat(max(0, w.count - 1)) } else { 0 }
        }
        let widest = natural.max() ?? 0
        let pageScale = widest <= 0 ? 1 : min(1, contentWidth * 0.97 / widest)
        let fontSize = base * pageScale

        var placed: [Line] = []
        for (index, line) in lines.enumerated() {
            switch line {
            case .surahName(let n):
                placed.append(Line(kind: .banner(n), words: [], keys: nil, lefts: [], widths: [], scale: 1, gap: 0, rukuWord: -1))
            case .bismillah, .ayahs:
                let widths = baseWidths[index].map { $0 * pageScale }
                var centered = true, naturalWidth: CGFloat?, keys: [Int]?, ruku = -1
                if case .ayahs(let l) = line {
                    centered = l.centered
                    naturalWidth = natural[index] * pageScale
                    keys = quran.wordAyahs[page - 1][index]
                    ruku = quran.rukuRings[page - 1][index]
                }
                let at = place(widths, contentWidth, centered, naturalWidth, fontSize)
                placed.append(Line(
                    kind: .words, words: words(line) ?? [], keys: keys, lefts: at.lefts.map { $0 + endInset },
                    widths: widths, scale: at.scale, gap: at.gap, rukuWord: ruku
                ))
            }
        }
        return PageGeometry(
            lineHeight: lineHeight,
            top: (size.height - lineHeight * CGFloat(lines.count)) / 2,
            fontSize: fontSize,
            lines: placed
        )
    }

    /// Right to left: justified edge to edge, or centred; a line too long for the width is shrunk about its middle.
    private static func place(_ widths: [CGFloat], _ width: CGFloat, _ centered: Bool, _ natural: CGFloat?, _ fontSize: CGFloat) -> (lefts: [CGFloat], scale: CGFloat, gap: CGFloat) {
        let n = widths.count
        let total = widths.reduce(0, +)
        let baseGap = gap(fontSize)
        var lefts = [CGFloat](repeating: 0, count: n)
        guard n > 0 else { return ([], 1, baseGap) }
        if centered || natural == nil || n == 1 {
            let lineWidth = total + baseGap * CGFloat(n - 1)
            var right = (width + lineWidth) / 2
            for i in 0..<n {
                lefts[i] = right - widths[i]
                right -= widths[i] + baseGap
            }
            return (lefts, 1, baseGap)
        }
        let scale = natural! > width ? width / natural! : 1
        let space = scale < 1 ? baseGap : (width - total) / CGFloat(n - 1)
        let lineWidth = (total + space * CGFloat(n - 1)) * scale
        var right = (width + lineWidth) / 2
        for i in 0..<n {
            lefts[i] = right - widths[i] * scale
            right -= (widths[i] + space) * scale
        }
        return (lefts, scale, space * scale)
    }
}

/// Page layouts are kept, since measuring a page takes a moment.
@MainActor
private enum GeometryCache {
    static var pages: [String: PageGeometry] = [:]

    static func get(_ quran: SixteenLineQuran, _ page: Int, _ size: CGSize) -> PageGeometry {
        let key = "\(page)-\(Int(size.width))-\(Int(size.height))"
        if let hit = pages[key] { return hit }
        if pages.count > 40 { pages.removeAll() }
        let made = PageGeometry.make(quran, page, size)
        pages[key] = made
        return made
    }
}

struct SixteenLinePage: View {
    let quran: SixteenLineQuran
    let page: Int
    let englishNames: [String]
    var highlightLine: Int?
    var playing: Int?
    var onAyahTap: (Int) -> Void = { _ in }
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language.rtl
        let surah = quran.surahForPage(page)
        let juz = quran.juzForPage(page)
        let detail = p.title.opacity(0.72)
        VStack(spacing: 0) {
            HStack {
                Txt(urdu ? SurahNames.urdu[surah] : englishNames[surah - 1], 12, detail, lines: 1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Txt(urdu ? JuzNames.urduOrdinal[juz - 1] : "\(tr("juz")) \(juz)", 12, detail)
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 6)
            GeometryReader { geo in
                let geometry = GeometryCache.get(quran, page, geo.size)
                PageCanvas(geometry: geometry, playing: playing)
                    .overlay(alignment: .topLeading) {
                        if let highlightLine, highlightLine < geometry.lines.count {
                            JumpGlow()
                                .frame(height: geometry.lineHeight)
                                .offset(y: geometry.lineTop(highlightLine))
                                .id("\(page)-\(highlightLine)")
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture(coordinateSpace: .local) { point in
                        if let key = geometry.ayah(at: point) { onAyahTap(key) }
                    }
            }
            .padding(3)
            .overlay(RoundedRectangle(cornerRadius: 2).inset(by: 3).strokeBorder(p.selectedCard.opacity(0.45), lineWidth: 0.6))
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(p.selectedCard, lineWidth: 1.4))
            Txt(localNumber(page), 12, detail, .semibold).padding(.top, 6)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(p.background)
    }
}

/// Tints a line, then fades it: shows where a jump landed, which can be part way down the page.
private struct JumpGlow: View {
    @Environment(\.palette) private var p
    @State private var shown = true

    var body: some View {
        Rectangle()
            .fill(p.accent.opacity(0.2))
            .opacity(shown ? 1 : 0)
            .allowsHitTesting(false)
            .task {
                try? await Task.sleep(for: .milliseconds(1540))
                withAnimation(.easeInOut(duration: 1.26)) { shown = false }
            }
    }
}

/// The lines, ruled like a printed mushaf, with the ayah being recited lit.
private struct PageCanvas: View {
    let geometry: PageGeometry
    let playing: Int?
    @Environment(\.palette) private var p

    var body: some View {
        let ink = UIColor(p.title).cgColor
        let accent = UIColor(p.accent).cgColor
        let rule = p.selectedCard.opacity(0.35)
        let band = p.accent.opacity(0.2)
        Canvas { context, size in
            let g = geometry
            let font = MushafFont.quran(g.fontSize)
            var ascent: CGFloat = 0, descent: CGFloat = 0
            for (index, line) in g.lines.enumerated() {
                let top = g.lineTop(index)
                // A hairline under every line but the last.
                if index < g.lines.count - 1 {
                    context.fill(Path(CGRect(x: 0, y: top + g.lineHeight - 0.3, width: size.width, height: 0.6)), with: .color(rule))
                }
                switch line.kind {
                case .banner(let surah):
                    // QUL's surah name font turns "surah001" into the heading.
                    let text = ctLine(String(format: "surah%03d", surah), MushafFont.surahNames(g.lineHeight * 0.95), color: accent)
                    let w = width(text)
                    CTLineGetTypographicBounds(text, &ascent, &descent, nil)
                    draw(context, text, x: (size.width - w) / 2, top: top + (g.lineHeight - ascent - descent) / 2, ascent: ascent, scale: 1)
                case .words:
                    if let keys = line.keys, let playing {
                        // One band under the whole ayah on this line, from its first word to its last.
                        let lit = keys.indices.filter { keys[$0] == playing }
                        if let first = lit.min(by: { line.lefts[$0] < line.lefts[$1] }), let last = lit.max(by: { line.lefts[$0] + line.widths[$0] < line.lefts[$1] + line.widths[$1] }) {
                            let left = max(0, line.lefts[first] - line.gap / 2)
                            let right = min(size.width, line.lefts[last] + line.widths[last] * line.scale + line.gap / 2)
                            context.fill(Path(roundedRect: CGRect(x: left, y: top + 3, width: right - left, height: g.lineHeight - 6), cornerRadius: 6), with: .color(band))
                        }
                    }
                    for (i, word) in line.words.enumerated() {
                        let text = ctLine(word, font, color: ink, stroke: true)
                        CTLineGetTypographicBounds(text, &ascent, &descent, nil)
                        let textTop = top + (g.lineHeight - (ascent + descent) * line.scale) / 2
                        draw(context, text, x: line.lefts[i], top: textTop, ascent: ascent, scale: line.scale)
                        if i == line.rukuWord {
                            // ع stands over the ring that ends a ruku, as printed.
                            let ain = ctLine("ع", MushafFont.urdu(g.fontSize * 0.62), color: accent)
                            var a: CGFloat = 0, d: CGFloat = 0
                            let w = CGFloat(CTLineGetTypographicBounds(ain, &a, &d, nil))
                            let h = a + d
                            let x = line.lefts[i] + (line.widths[i] * line.scale - w) / 2
                            draw(context, ain, x: x, top: max(textTop - h * 0.45, top - h * 0.2), ascent: a, scale: 1)
                        }
                    }
                }
            }
        }
    }

    private func draw(_ context: GraphicsContext, _ line: CTLine, x: CGFloat, top: CGFloat, ascent: CGFloat, scale: CGFloat) {
        context.withCGContext { cg in
            cg.saveGState()
            cg.translateBy(x: x, y: top + ascent * scale)
            cg.scaleBy(x: scale, y: -scale)
            cg.textPosition = .zero
            CTLineDraw(line, cg)
            cg.restoreGState()
        }
    }
}
