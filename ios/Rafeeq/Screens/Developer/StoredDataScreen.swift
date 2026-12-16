#if DEBUG
import SwiftUI

/// Every key the app keeps in UserDefaults with its value, as Android's Shared Preferences
/// screen: search, swipe one away, or clear them all. A tap shows the key's full value.
struct StoredDataScreen: View {
    @Environment(\.palette) private var p
    @State private var entries: [StoredEntry] = []
    @State private var loaded = false
    @State private var query = ""
    @State private var confirmClear = false

    var body: some View {
        let shown = filtered
        List {
            if !entries.isEmpty {
                Section {
                    Button("Clear All (\(entries.count))", systemImage: "trash", role: .destructive) { confirmClear = true }
                        .confirmationDialog("Clear all stored data?", isPresented: $confirmClear, titleVisibility: .visible) {
                            Button("Delete \(entries.count) Keys", role: .destructive, action: clearAll)
                        } message: {
                            Text("This resets the app's settings, bookmarks and flags. It cannot be undone.")
                        }
                }
            }

            Section {
                ForEach(shown) { entry in
                    NavigationLink(value: Route.developerValue(entry.key)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.key)
                                .font(.subheadline.weight(.semibold).monospaced())
                            Text(entry.summary)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(4)
                            Text(entry.type)
                                .font(.caption2)
                                .foregroundStyle(p.accent)
                        }
                        .padding(.vertical, 2)
                    }
                    .swipeActions {
                        Button("Delete", systemImage: "trash", role: .destructive) { delete(entry.key) }
                    }
                }
            } header: {
                if !shown.isEmpty {
                    Text(query.isEmpty ? "\(entries.count) keys" : "\(shown.count) of \(entries.count) keys")
                }
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .overlay {
            if loaded && entries.isEmpty {
                ContentUnavailableView("No Stored Data", systemImage: "tray", description: Text("The app has nothing in UserDefaults."))
            } else if !query.isEmpty && shown.isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
        .searchable(text: $query, prompt: "Search keys and values")
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .navigationTitle("Stored Data")
        .navigationBarTitleDisplayMode(.inline)
        .task { reload() }
    }

    /// The entries whose key or value has the search text.
    private var filtered: [StoredEntry] {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return entries }
        return entries.filter { $0.key.localizedStandardContains(text) || $0.full.localizedStandardContains(text) }
    }

    private func reload() {
        entries = AppDefaults.all()
        loaded = true
    }

    private func delete(_ key: String) {
        AppDefaults.remove([key])
        withAnimation { entries.removeAll { $0.key == key } }
    }

    private func clearAll() {
        AppDefaults.remove(entries.map(\.key))
        withAnimation { entries = [] }
    }
}
#endif
