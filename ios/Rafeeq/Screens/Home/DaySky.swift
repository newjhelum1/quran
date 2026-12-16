import SwiftUI

/**
 * The card's sky, by the app's theme rather than the time of day: the clear day sky in light,
 * the night sky in dark, so it always sits with the screen around it. The sun and moon still
 * move with the time.
 */
struct DaySky {
    let top: Color
    let bottom: Color
    let night: Bool
    var ink: Color { night ? .white : Color(hex: 0x0B0D0E) }

    init(dark: Bool) {
        night = dark
        switch (Brand.quran, dark) {
        // The Quran app's royal blue.
        case (true, false): (top, bottom) = (Color(hex: 0xA9C2F3), Color(hex: 0xEAF0FD))
        case (true, true): (top, bottom) = (Color(hex: 0x0A1745), Color(hex: 0x1E3A8A))
        case (false, false): (top, bottom) = (Color(hex: 0xA6D6F5), Color(hex: 0xE8F6FD))
        case (false, true): (top, bottom) = (Color(hex: 0x0A1430), Color(hex: 0x1F2D57))
        }
    }
}
