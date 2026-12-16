#if DEBUG
import SwiftUI

/// The local notifications iOS is waiting to deliver, soonest first.
struct PendingNotificationsScreen: View {
    @State private var items: [PendingNotification] = []
    @State private var loaded = false

    var body: some View {
        List {
            Section {
                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title.isEmpty ? "No title" : item.title)
                            .font(.subheadline.weight(.semibold))
                        if !item.body.isEmpty {
                            Text(item.body)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(3)
                        }
                        HStack(alignment: .firstTextBaseline) {
                            Text(item.id)
                                .font(.caption.monospaced())
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer(minLength: 8)
                            if let next = item.next {
                                Text(next, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
                                    .font(.caption)
                                    .monospacedDigit()
                            }
                        }
                        .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                if !items.isEmpty {
                    Text("\(items.count) pending")
                }
            } footer: {
                if !items.isEmpty {
                    Text("iOS keeps at most 64 waiting; the app schedules up to 60 and tops them up when it opens.")
                }
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .overlay {
            if loaded && items.isEmpty {
                ContentUnavailableView("No Pending Notifications", systemImage: "bell.slash")
            }
        }
        .navigationTitle("Pending Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            items = await PendingNotification.all()
            loaded = true
        }
    }
}
#endif
