import RafeeqCore
import SwiftUI

/// The app's haptics: on unless turned off in Settings (the Android app has them off unless
/// turned on). Every haptic in the app goes through `haptic(...)`, which asks this as it fires.
enum Haptics {
    static let key = "haptics"

    @MainActor static var on: Bool { available && RafeeqCore.Settings.shared.bool(key, default: true) }

    /// Only the iPhone taps back: the iPad and the Mac have no haptics, nor the setting.
    @MainActor static var available: Bool { UIDevice.current.userInterfaceIdiom == .phone }

    @MainActor static func set(_ on: Bool) { RafeeqCore.Settings.shared.setBool(key, on) }
}

extension View {
    /// `sensoryFeedback(_:trigger:)`, only while haptics are on.
    func haptic<T: Equatable>(_ feedback: SensoryFeedback, trigger: T) -> some View {
        sensoryFeedback(trigger: trigger) { _, _ in Haptics.on ? feedback : nil }
    }

    /// `sensoryFeedback(_:trigger:condition:)`, only while haptics are on.
    func haptic<T: Equatable>(_ feedback: SensoryFeedback, trigger: T, condition: @escaping (T, T) -> Bool) -> some View {
        sensoryFeedback(trigger: trigger) { old, new in Haptics.on && condition(old, new) ? feedback : nil }
    }

    /// `sensoryFeedback(trigger:_:)`, only while haptics are on.
    func haptic<T: Equatable>(trigger: T, _ feedback: @escaping (T, T) -> SensoryFeedback?) -> some View {
        sensoryFeedback(trigger: trigger) { old, new in Haptics.on ? feedback(old, new) : nil }
    }
}
