#if DEBUG
import SwiftUI

/// One stored key with its whole value, JSON pretty-printed, to read or copy.
struct StoredValueScreen: View {
    let key: String
    @State private var entry: StoredEntry?
    @State private var loaded = false

    var body: some View {
        List {
            Section("Key") {
                Text(key)
                    .font(.subheadline.monospaced())
                    .textSelection(.enabled)
            }
            if let entry {
                Section("Type") {
                    Text(entry.type)
                }
                Section("Value") {
                    Text(entry.full)
                        .font(.footnote.monospaced())
                        .textSelection(.enabled)
                }
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .overlay {
            if loaded && entry == nil {
                ContentUnavailableView("Key Deleted", systemImage: "tray", description: Text("This key is no longer stored."))
            }
        }
        .navigationTitle("Value")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Copy", systemImage: "doc.on.doc", action: copy)
                    .disabled(entry == nil)
            }
        }
        .task {
            entry = AppDefaults.entry(key)
            loaded = true
        }
    }

    private func copy() {
        guard let entry else { return }
        UIPasteboard.general.string = entry.full
        Toast.show("Value copied")
    }
}
#endif
