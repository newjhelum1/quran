import SwiftUI

/**
 * The top of the Home and Settings tabs, held over the list. On Home its round glass buttons
 * ride along beside the large title and then stay at the top once it reaches there; on the
 * other tabs a glass back button (to Home) and the buttons stay in a row of their own above
 * the large title. When the large title has scrolled away, the small one shows (at the
 * start on Home, in the middle elsewhere) and the search field stays pinned under it, on a
 * soft fade of the bar's material; a tap on it goes back up to the real field and searches.
 */
struct TabTopBar: View {
    let title: String
    /// Whether the large title has scrolled away.
    let collapsed: Bool
    /// The large title's middle, in the window, and the list's top safe area: the buttons line up with it until it reaches the top.
    let titleMid: CGFloat
    let topInset: CGFloat
    /// A back button to Home, on the leading side, with the small title in the middle; without it the small title is at the start.
    var back = false
    var buttons: [InlineBarButton] = []
    /// The list's width on a wide screen (ReadableWidth), for the bar to line up with it.
    var width: CGFloat = ReadableWidth.list
    let searchPrompt: String
    let query: String
    let search: () -> Void

    static let rowHeight: CGFloat = 52

    @Environment(Navigator.self) private var nav
    @State private var margin: CGFloat = 12

    var body: some View {
        // With the sidebar there is no way back to Home here, as on Home itself.
        let back = back && !nav.sidebar
        // How far the large title still is below the top row; the buttons sit level with it.
        let drop = collapsed || back ? 0 : max(0, titleMid - topInset - Self.rowHeight / 2)
        VStack(spacing: 8) {
            ZStack {
                Text(title)
                    .settingsFont(.headline)
                    .lineLimit(1)
                    .padding(.horizontal, back ? 60 : 4)
                    .frame(maxWidth: .infinity, alignment: back ? .center : .leading)
                    .padding(.trailing, back ? 0 : CGFloat(buttons.count) * 56)
                    .opacity(collapsed ? 1 : 0)
                    .accessibilityHidden(true)
                HStack(spacing: 10) {
                    if back { TabBackButton() }
                    Spacer(minLength: 0)
                    ForEach(buttons.indices, id: \.self) { GlassIconButton(item: buttons[$0]) }
                }
                .offset(y: drop)
            }
            .frame(height: Self.rowHeight)
            if collapsed {
                PinnedSearchField(prompt: searchPrompt, query: query, action: search)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        // In line with the list under it: its margin, and 4 more.
        .padding(.horizontal, margin + 4)
        .onGeometryChange(for: CGFloat.self) { readableMargin($0, width) } action: { margin = $0 }
        .padding(.bottom, collapsed ? 12 : 0)
        .background {
            if collapsed {
                Rectangle()
                    .fill(.bar)
                    .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.7), .init(color: .clear, location: 1)],
                                         startPoint: .top, endPoint: .bottom))
                    .ignoresSafeArea(edges: .top)
                    .transition(.opacity)
            }
        }
        .animation(.smooth(duration: 0.25), value: collapsed)
    }
}

/// The search field as it stays at the top while the list is scrolled: a glass capsule with the
/// search so far, or the prompt. A tap takes it back to the real field.
private struct PinnedSearchField: View {
    let prompt: String
    let query: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                Text(query.isEmpty ? prompt : query)
                    .settingsFont(.body)
                    .foregroundStyle(query.isEmpty ? .secondary : .primary)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .contentShape(Capsule())
            .glassSurface(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(prompt)
        .accessibilityAddTraits(.isSearchField)
    }
}
