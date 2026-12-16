import SwiftUI

/// A list to pick one item from inside a sheet: the system's search field, a tick on the
/// current choice, a spinner while it loads and a retry when it fails.
struct SheetPickerList<Item: Hashable>: View {
    let state: SheetLoad<[Item]>
    @Binding var query: String
    let label: (Item) -> String
    let isSelected: (Item) -> Bool
    let retry: () -> Void
    let pick: (Item) -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Group {
            switch state {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .failed:
                ContentUnavailableView {
                    Label(tr("listLoadFailed"), systemImage: "wifi.exclamationmark")
                } actions: {
                    Button(tr("retry"), action: retry)
                }
            case .ready(let all):
                let shown = filtered(all)
                List(shown, id: \.self) { item in
                    Button { pick(item) } label: {
                        LabeledContent {
                            if isSelected(item) {
                                Image(systemName: "checkmark").foregroundStyle(p.accent).bold()
                            }
                        } label: {
                            Text(label(item)).settingsFont(.body).foregroundStyle(Color.primary)
                        }
                    }
                }
                .contentMargins(.horizontal, 12, for: .scrollContent)
                .overlay {
                    if shown.isEmpty { ContentUnavailableView.search }
                }
            }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
    }

    private func filtered(_ all: [Item]) -> [Item] {
        let q = query.trimmingCharacters(in: .whitespaces)
        if q.isEmpty { return all }
        return all.filter { label($0).localizedStandardContains(q) }
    }
}
