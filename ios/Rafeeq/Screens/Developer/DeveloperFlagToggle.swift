#if DEBUG
import RafeeqCore
import SwiftUI

/// A switch for one of the app's one-time flags. Turning it off deletes the flag, so the
/// screen or note it marks as seen shows again (at the next launch, where it is read once).
struct DeveloperFlagToggle: View {
    let title: String
    let key: String
    @State private var isOn = false

    init(_ title: String, key: String) {
        self.title = title
        self.key = key
    }

    var body: some View {
        Toggle(title, isOn: $isOn)
            // Read again on every appearance: Stored Data may have deleted the flag meanwhile.
            // Writing back the value just read changes nothing.
            .onAppear { isOn = RafeeqCore.Settings.shared.flag(key) }
            .onChange(of: isOn) { _, on in write(on) }
    }

    private func write(_ on: Bool) {
        if on {
            RafeeqCore.Settings.shared.setFlag(key)
        } else {
            // RafeeqCore.Settings keeps every key under "flutter.", as the Flutter app did.
            UserDefaults.standard.removeObject(forKey: "flutter.\(key)")
        }
    }
}
#endif
