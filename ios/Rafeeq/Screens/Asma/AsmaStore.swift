import RafeeqCore
import SwiftUI
import UIKit

extension AsmaName {
    /// The Urdu explanation in Urdu, the English description otherwise.
    func description(urdu: Bool) -> String {
        if !urdu { return desc }
        if nabi || urduMeaning.isEmpty { return "" }
        return "یہ اللہ تعالیٰ کا صفاتی نام ہے۔ اللہ تعالیٰ \(urduMeaning) ہے۔"
    }
}

/// Both lists of names, read once.
@MainActor @Observable
final class AsmaStore {
    static let shared = AsmaStore()
    private(set) var allah: [AsmaName]?
    private(set) var nabi: [AsmaName]?

    func load() async {
        guard allah == nil else { return }
        if let names = try? await AppData.shared.asma() {
            allah = names.allah
            nabi = names.nabi
        }
    }

    /// The name a ref ("a12", "n5") points to.
    func find(_ ref: String) -> AsmaName? {
        guard let list = ref.hasPrefix("n") ? nabi : allah, let n = Int(ref.dropFirst()), n >= 1, n <= list.count else { return nil }
        return list[n - 1]
    }
}
