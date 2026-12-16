import RafeeqCore
import SwiftUI

/// The Android app's AppMotion.drawer, cubic-bezier(0.32, 0.72, 0, 1), at [x] from 0 to 1.
func drawerCurve(_ x: Double) -> Double {
    func at(_ s: Double, _ a: Double, _ b: Double) -> Double { 3 * (1 - s) * (1 - s) * s * a + 3 * (1 - s) * s * s * b + s * s * s }
    var lo = 0.0, hi = 1.0
    for _ in 0..<24 {
        let mid = (lo + hi) / 2
        if at(mid, 0.32, 0) < x { lo = mid } else { hi = mid }
    }
    return at((lo + hi) / 2, 0.72, 1)
}
