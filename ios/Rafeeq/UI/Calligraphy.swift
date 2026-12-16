import SwiftUI

/// The wordmark, from the path in calligraphy_path.txt, as the Android app's ui/Calligraphy.kt:
/// Rafeeq's from assets/calligraphy.svg, the Quran app's "القرآن الكريم" from its flavor's res/raw
/// (store/icons/quran_calligraphy.py).
enum Calligraphy {
    // The path's box: Rafeeq's SVG viewBox; the Quran app's is at the origin, 1000 wide.
    static let viewBox = Brand.quran ? CGRect(x: 0, y: 0, width: 1000, height: 1022.2) : CGRect(x: 320, y: 632, width: 1896, height: 1448)

    /// The path has only absolute M, L and Z commands. Immutable once built, so safe to share.
    nonisolated(unsafe) static let path: CGPath = load("calligraphy_path")

    /// The round "القرآن الكريم" of the Qur'an tab, in both apps (quran_mark_path.txt), 1000 × 1022.2 at the origin.
    nonisolated(unsafe) static let quranMark: CGPath = load("quran_mark_path")
    static let quranMarkBox = CGRect(x: 0, y: 0, width: 1000, height: 1022.2)

    /// A path file of the app's: absolute M, L and Z commands only.
    private static func load(_ name: String) -> CGPath {
        let path = CGMutablePath()
        guard let url = Bundle.main.url(forResource: name, withExtension: "txt"),
              let data = try? String(contentsOf: url, encoding: .utf8) else { return path }
        var numbers: [CGFloat] = []
        var command: Character = "M"
        func flush() {
            var i = 0
            while i + 1 < numbers.count {
                let p = CGPoint(x: numbers[i], y: numbers[i + 1])
                if command == "M" && i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                i += 2
            }
            numbers.removeAll(keepingCapacity: true)
        }
        var token = ""
        func endToken() {
            if let v = Double(token) { numbers.append(CGFloat(v)) }
            token = ""
        }
        for c in data {
            if c == "M" || c == "L" || c == "Z" || c == "z" {
                endToken()
                flush()
                if c == "Z" || c == "z" { path.closeSubpath() } else { command = c }
            } else if c == " " || c == "," || c == "\n" {
                endToken()
            } else {
                token.append(c)
            }
        }
        endToken()
        flush()
        return path
    }
}

/// The wordmark (or with [quranMark] the Qur'an tab's round mark), fitted and centred in its frame.
struct CalligraphyShape: Shape {
    var quranMark = false

    func path(in rect: CGRect) -> Path {
        let box = quranMark ? Calligraphy.quranMarkBox : Calligraphy.viewBox
        let s = min(rect.width / box.width, rect.height / box.height)
        let transform = CGAffineTransform(translationX: rect.minX + (rect.width - box.width * s) / 2, y: rect.minY + (rect.height - box.height * s) / 2)
            .scaledBy(x: s, y: s)
            .translatedBy(x: -box.minX, y: -box.minY)
        return Path(quranMark ? Calligraphy.quranMark : Calligraphy.path).applying(transform)
    }
}

/// The wordmark in [color], fitted and centred in its frame: "رفیق", or the Quran app's "القرآن الكريم".
struct CalligraphyMark: View {
    let color: Color

    var body: some View {
        CalligraphyShape().fill(color, style: FillStyle(eoFill: true))
    }
}
