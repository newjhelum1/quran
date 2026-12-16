import RafeeqCore
import SwiftUI

/// One name a page, swiped through in the list it was opened from, under the system bar with
/// where it is ("12 of 99"), the heart that keeps it and the picture to share it; the
/// neighbouring names on a bar at the bottom.
struct AsmaDetailScreen: View {
    let refs: [String]
    let start: Int
    @Environment(Navigator.self) private var nav
    @State private var store = AsmaStore.shared
    @State private var page: Int?

    var body: some View {
        // Favourites keep their order even if one is removed while open.
        let list = refs.compactMap(store.find)
        let current = min(max(page ?? start, 0), max(list.count - 1, 0))
        Group {
            if list.isEmpty {
                ProgressView()
            } else {
                TabView(selection: Binding(get: { current }, set: { page = $0 })) {
                    ForEach(list.indices, id: \.self) { i in
                        AsmaDetailPage(item: list[i]).tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .haptic(.selection, trigger: current)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
        .settingsPageTitle(list.isEmpty ? "" : tr("asmaPosition", localNumber(current + 1), localNumber(list.count)), large: false)
        .toolbar {
            if !list.isEmpty {
                let name = list[current]
                let favourite = RafeeqCore.Settings.shared.isAsmaFavourite(name.ref)
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button(tr("share"), systemImage: "square.and.arrow.up") {
                        nav.push(.ayahPicture(surah: nil, ayah: nil, asma: name.number, nabi: name.nabi))
                    }
                    Button(tr("asmaTabFavourites"), systemImage: favourite ? "heart.fill" : "heart") {
                        RafeeqCore.Settings.shared.toggleAsmaFavourite(name.ref)
                    }
                    .symbolEffect(.bounce, value: favourite)
                    .haptic(trigger: favourite) { _, now in now ? .impact(weight: .medium) : .selection }
                }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button {
                        withAnimation(.smooth) { page = current - 1 }
                    } label: {
                        Label(current > 0 ? list[current - 1].transliteration : tr("previous"), systemImage: "chevron.backward")
                            .labelStyle(.titleAndIcon)
                    }
                    .disabled(current == 0)
                    Spacer()
                    Button {
                        withAnimation(.smooth) { page = current + 1 }
                    } label: {
                        AsmaNextLabel(title: current < list.count - 1 ? list[current + 1].transliteration : tr("next"))
                    }
                    .disabled(current >= list.count - 1)
                }
            }
        }
        .task { await store.load() }
    }
}
