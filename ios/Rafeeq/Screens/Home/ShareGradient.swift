import SwiftUI

/// The share card's colours, the same in every theme: royal blue into purple.
enum ShareGradient {
    static let colors = [Color(red: 0.16, green: 0.32, blue: 0.86), Color(red: 0.49, green: 0.24, blue: 0.85)]
    static let linear = LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
    static let diagonal = LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
}
