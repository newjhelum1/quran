#if DEBUG
import Foundation
import RafeeqCore

/// The app's own keys in UserDefaults.standard, as Android's Developer screen lists its
/// SharedPreferences. iOS mixes in keys of its own (the language list, keyboard and
/// framework state); those are left out, so a delete never touches them.
@MainActor
enum AppDefaults {
    private static let systemPrefixes = [
        "Apple", "NS", "com.apple", "AK", "PK", "INNext", "MSV", "WebKit", "_UI", "UI", "METAL",
        "CarCapabilities", "AddingEmojiKeybordHandled",
    ]

    /// Every key the app stored, sorted by name.
    static func all() -> [StoredEntry] {
        values()
            .filter { key, _ in !isSystem(key) }
            .map { StoredEntry(key: $0.key, value: $0.value) }
            .sorted { $0.key.localizedStandardCompare($1.key) == .orderedAscending }
    }

    /// One key's entry, or nil once it is deleted.
    static func entry(_ key: String) -> StoredEntry? {
        UserDefaults.standard.object(forKey: key).map { StoredEntry(key: key, value: $0) }
    }

    /// Deletes the keys, then reloads the settings so the app stops using the old values.
    /// Screens that read a value once (Home's layout, the one-time notes) see it at the next launch.
    static func remove(_ keys: [String]) {
        for key in keys {
            UserDefaults.standard.removeObject(forKey: key)
        }
        RafeeqCore.Settings.shared.load()
    }

    /// The app's own domain holds only what the app wrote; the full representation also has
    /// the global and registration domains, so it is the fallback.
    private static func values() -> [String: Any] {
        if let id = Bundle.main.bundleIdentifier, let domain = UserDefaults.standard.persistentDomain(forName: id) {
            return domain
        }
        return UserDefaults.standard.dictionaryRepresentation()
    }

    private static func isSystem(_ key: String) -> Bool {
        systemPrefixes.contains { key.hasPrefix($0) }
    }
}
#endif
