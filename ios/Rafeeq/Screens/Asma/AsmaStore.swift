import RafeeqCore
import SwiftUI
import UIKit

extension AsmaName {
    /// The Urdu explanation in Urdu, the English description otherwise.
    func description(urdu: Bool) -> String {
        if !urdu { return desc }
        if urduMeaning.isEmpty { return "" }
        return "یہ اللہ تعالیٰ کا صفاتی نام ہے۔ اللہ تعالیٰ \(urduMeaning) ہے۔"
    }
}

/// The names, read once.
@MainActor @Observable
final class AsmaStore {
    static let shared = AsmaStore()
    private(set) var allah: [AsmaName]?

    func load() async {
        guard allah == nil else { return }
        allah = try? await AppData.shared.asma()
    }

    /// The name a ref ("a12") points to.
    func find(_ ref: String) -> AsmaName? {
        guard ref.hasPrefix("a"), let list = allah, let n = Int(ref.dropFirst()), n >= 1, n <= list.count else { return nil }
        return list[n - 1]
    }
}
