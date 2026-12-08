import SwiftUI

/// The Rafeeq wordmark, from the path in calligraphy_path.txt (assets/calligraphy.svg),
/// as the Android app's ui/Calligraphy.kt.
enum Calligraphy {
    // The SVG's viewBox.
    static let viewBox = CGRect(x: 320, y: 632, width: 1896, height: 1448)

    /// The path has only absolute M, L and Z commands. Immutable once built, so safe to share.
    nonisolated(unsafe) static let path: CGPath = {
        let path = CGMutablePath()
        guard let url = Bundle.main.url(forResource: "calligraphy_path", withExtension: "txt"),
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
    }()
}

/// The wordmark, fitted and centred in its frame.
struct CalligraphyShape: Shape {
    func path(in rect: CGRect) -> Path {
        let box = Calligraphy.viewBox
        let s = min(rect.width / box.width, rect.height / box.height)
        let transform = CGAffineTransform(translationX: rect.minX + (rect.width - box.width * s) / 2, y: rect.minY + (rect.height - box.height * s) / 2)
            .scaledBy(x: s, y: s)
            .translatedBy(x: -box.minX, y: -box.minY)
        return Path(Calligraphy.path).applying(transform)
    }
}

struct CalligraphyMark: View {
    let color: Color

    var body: some View {
        CalligraphyShape().fill(color, style: FillStyle(eoFill: true))
    }
}
