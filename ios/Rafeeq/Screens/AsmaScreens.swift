import RafeeqCore
import SwiftUI
import UIKit

extension AsmaName {
    /// The Urdu explanation in Urdu, the English description otherwise.
    func description(urdu: Bool) -> String {
        if !urdu { return desc }
        if nabi || urduMeaning.isEmpty { return "" }
        return "یہ اللہ تعالیٰ کا صفاتی نام ہے۔ اللہ تعالیٰ \(urduMeaning) ہے۔"
    }
}

/// Both lists of names, read once.
@MainActor @Observable
final class AsmaStore {
    static let shared = AsmaStore()
    private(set) var allah: [AsmaName]?
    private(set) var nabi: [AsmaName]?

    func load() async {
        guard allah == nil else { return }
        if let names = try? await AppData.shared.asma() {
            allah = names.allah
            nabi = names.nabi
        }
    }

    /// The name a ref ("a12", "n5") points to.
    func find(_ ref: String) -> AsmaName? {
        guard let list = ref.hasPrefix("n") ? nabi : allah, let n = Int(ref.dropFirst()), n >= 1, n <= list.count else { return nil }
        return list[n - 1]
    }
}

// ---------- List ----------

/// Allah's 99 names or the Prophet's ﷺ: the grid of names, and their favourites in a second tab.
struct AsmaListScreen: View {
    let nabi: Bool
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @State private var store = AsmaStore.shared
    @State private var page = 0
    @State private var searching = false
    @State private var query = ""
    @FocusState private var focused: Bool

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        let prefix = nabi ? "n" : "a"
        let favourites = settings.asmaFavourites.filter { $0.hasPrefix(prefix) }
        VStack(spacing: 0) {
            searchBar
            Tabs(
                labels: [tr("asmaTitle"), tr("asmaTabFavourites") + (favourites.isEmpty ? "" : "  \(localNumber(favourites.count))")],
                selected: page
            ) { i in withAnimation { page = i } }
            Rectangle().fill(p.divider).frame(height: 1)
            CountdownStrip()
            if let all = nabi ? store.nabi : store.allah {
                TabView(selection: $page) {
                    ForEach(0..<2, id: \.self) { tab in
                        let names = tab == 0 ? all : favourites.compactMap(store.find)
                        let list = AsmaSearch.search(names, query)
                        Group {
                            if !list.isEmpty {
                                NameGrid(list: list)
                            } else {
                                EmptyState(search: !query.trimmingCharacters(in: .whitespaces).isEmpty)
                            }
                        }
                        .tag(tab)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            } else {
                ProgressView().tint(p.accent).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(p.background)
        .task { await store.load() }
    }

    private func closeSearch() {
        searching = false
        query = ""
        focused = false
    }

    /// Title with back and search; search turns the title into a field and the icon into a cross.
    private var searchBar: some View {
        HStack(spacing: 0) {
            BackArrow { searching ? closeSearch() : nav.pop() }
            ZStack(alignment: .leading) {
                if searching {
                    HStack(spacing: 8) {
                        Icon(.search, p.subtitle, 18)
                        TextField("", text: $query, prompt: Text(tr("asmaSearchHint")).foregroundStyle(p.subtitle))
                            .font(AppFont.sans(16))
                            .foregroundStyle(p.title)
                            .focused($focused)
                            .submitLabel(.search)
                            .autocorrectionDisabled()
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 42)
                    .background(p.card, in: Capsule())
                    .transition(.move(edge: .trailing).combined(with: .opacity))
                    .onAppear { focused = true }
                } else {
                    Txt(nabi ? tr("asmaunnabi") : tr("asmaulhusna") + " ﷻ", 18, p.title, .semibold, lines: 1)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Icon(searching ? .close : .search, p.title, 23)
                .rotationEffect(.degrees(searching ? 0 : -90))
                .id(searching)
                .transition(.scale(scale: 0.5).combined(with: .opacity))
                .frame(width: 52, height: 56)
                .pressable(scale: 0.85) { withAnimation(Motion.easeOut(Motion.page)) { searching ? closeSearch() : (searching = true) } }
            Spacer().frame(width: 4)
        }
        .frame(height: 56)
        .animation(Motion.easeOut(Motion.page), value: searching)
    }
}

/// The back arrow of the app bars, mirrored in Urdu.
struct BackArrow: View {
    let action: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        Icon(.arrowBack, p.title, 24)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .frame(width: 56, height: 56)
            .pressable(scale: 0.9, action)
    }
}

private struct NameGrid: View {
    let list: [AsmaName]
    @Environment(Navigator.self) private var nav

    var body: some View {
        let refs = list.map(\.ref)
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                ForEach(Array(list.enumerated()), id: \.element.ref) { index, name in
                    NameCard(item: name) { nav.push(.asmaDetail(refs: refs, index: index)) }
                }
            }
            .padding(12)
            .padding(.bottom, screenBottomPadding)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
    }
}

/// Number ring, a heart when kept, the name in Arabic, its transliteration and meaning.
private struct NameCard: View {
    let item: AsmaName
    let action: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language == .urdu
        let favourite = RafeeqCore.Settings.shared.isAsmaFavourite(item.ref)
        VStack(spacing: 0) {
            HStack {
                NumberRing(number: item.number, size: 30)
                Spacer()
                HeartShape().fill(p.accent).frame(width: 16, height: 16)
                    .scaleEffect(favourite ? 1 : 0.01)
                    .opacity(favourite ? 1 : 0)
                    .animation(.spring(response: 0.3, dampingFraction: 0.45), value: favourite)
            }
            FitArabic(text: item.name, size: 40)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Glow(color: p.accent, strength: 0.1))
            Txt(item.transliteration, 15, p.title, .bold, family: .sans, lines: 1, align: .center).frame(maxWidth: .infinity)
            Spacer().frame(height: 2)
            Txt(item.meaning(urdu: urdu), urdu ? 15 : 12.5, p.subtitle, lines: 1, align: .center).frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 14)
        .frame(height: 196)
        .card(p.card, radius: 16)
        .pressable(scale: 0.96, action)
    }
}

private struct EmptyState: View {
    let search: Bool
    @Environment(\.palette) private var p

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if search { Icon(.search, p.accent, 28) } else { HeartShape().stroke(p.accent, lineWidth: 2.5).frame(width: 28, height: 28) }
            }
            .frame(width: 64, height: 64)
            .background(p.accent.opacity(0.14), in: Circle())
            Spacer().frame(height: 14)
            Txt(tr(search ? "asmaNoResults" : "asmaFavouritesEmpty"), 17, p.title, .bold, align: .center)
            if !search {
                Spacer().frame(height: 6)
                Txt(tr("asmaFavouritesHint"), 14, p.subtitle, align: .center, leading: 14 * 0.45)
            }
            Spacer()
        }
        .padding(.horizontal, 32)
        .padding(.top, 64)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// ---------- Detail ----------

/// One name per page; swipe through the list it was opened from.
struct AsmaDetailScreen: View {
    let refs: [String]
    let start: Int
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.layoutDirection) private var direction
    @State private var store = AsmaStore.shared
    @State private var page: Int?

    var body: some View {
        // Favourites keep their order even if one is removed while open.
        let list = refs.compactMap(store.find)
        let current = min(max(page ?? start, 0), max(list.count - 1, 0))
        VStack(spacing: 0) {
            if list.isEmpty {
                Spacer()
            } else {
                let name = list[current]
                HStack(spacing: 0) {
                    BackArrow { nav.pop() }
                    Spacer().frame(width: 40)
                    Progress(number: current + 1, total: list.count).frame(maxWidth: .infinity)
                    Icon(.cupertinoShare, p.title, 22).frame(width: 44, height: 44).pressable(scale: 0.85) { nav.push(.ayahPicture(surah: nil, ayah: nil, asma: name.number, nabi: name.nabi)) }
                    HeartButton(favourite: RafeeqCore.Settings.shared.isAsmaFavourite(name.ref)) {
                        RafeeqCore.Settings.shared.toggleAsmaFavourite(name.ref)
                    }
                    Spacer().frame(width: 12)
                }
                .frame(height: 56)
                TabView(selection: Binding(get: { current }, set: { page = $0 })) {
                    ForEach(list.indices, id: \.self) { i in
                        AsmaPage(item: list[i]).tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .sensoryFeedback(.selection, trigger: current)
                HStack(spacing: 10) {
                    PillButton(label: current > 0 ? list[current - 1].transliteration : tr("previous"), forward: false, enabled: current > 0) {
                        withAnimation(Motion.easeOut(Motion.page)) { page = current - 1 }
                    }
                    PillButton(label: current < list.count - 1 ? list[current + 1].transliteration : tr("next"), forward: true, filled: true, enabled: current < list.count - 1) {
                        withAnimation(Motion.easeOut(Motion.page)) { page = current + 1 }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 10)
                .frame(maxWidth: 760)
            }
        }
        .frame(maxWidth: .infinity)
        .background(p.background)
        .task { await store.load() }
    }
}

/// "12 / 99" over a thin accent bar.
private struct Progress: View {
    let number: Int
    let total: Int
    @Environment(\.palette) private var p

    var body: some View {
        VStack(spacing: 6) {
            Txt("\(localNumber(number)) / \(localNumber(total))", 14, p.title, .semibold, family: .sans)
                .contentTransition(.numericText())
                .animation(Motion.easeOut(Motion.fast), value: number)
            Capsule().fill(p.divider).frame(width: 72, height: 3)
                .overlay(alignment: .leading) {
                    Capsule().fill(p.accent).frame(width: 72 * CGFloat(number) / CGFloat(max(total, 1)), height: 3)
                }
                .animation(Motion.easeOut(Motion.page), value: number)
        }
    }
}

private struct AsmaPage: View {
    let item: AsmaName
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var light = 0.0

    var body: some View {
        let urdu = language == .urdu
        let description = item.description(urdu: urdu)
        let other = urdu ? item.meaning : item.urduMeaning
        ScrollView {
            VStack(spacing: 10) {
                VStack(spacing: 0) {
                    Txt(tr(item.nabi ? "asmaunnabi" : "asmaulhusna") + "  ·  " + localNumber(item.number), 12.5, p.accent, .bold)
                    // A soft light behind the name, breathing in once as the page opens.
                    FitArabic(text: item.name, size: 84, min: 30)
                        .frame(maxWidth: .infinity)
                        .frame(height: 210)
                        .background(Glow(color: p.accent, strength: 0.22 * light, scale: 0.6 + 0.4 * light))
                    Txt(item.transliteration, 26, p.title, .bold, family: .sans, align: .center)
                    Spacer().frame(height: 4)
                    Txt(item.meaning(urdu: urdu), urdu ? 20 : 16, p.subtitle, .medium, align: .center)
                }
                .padding(.horizontal, 16)
                .padding(.top, 18)
                .padding(.bottom, 26)
                .frame(maxWidth: .infinity)
                .card(p.card, radius: 24)
                // The other language's meaning, so both are always a glance away.
                if !other.isEmpty {
                    Section(title: tr("asmaulhusnaMeaning")) {
                        if urdu {
                            Txt(other, 18, p.title, .semibold, family: .sans)
                        } else {
                            Txt(other, 24, p.title, family: .urdu, align: .leading, leading: 24 * 0.8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .environment(\.layoutDirection, .rightToLeft)
                        }
                    }
                }
                if !description.isEmpty {
                    Section(title: tr("asmaulhusnaExplanation")) {
                        Txt(description, 16, p.title, leading: 16 * 0.6)
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            if still { light = 1 } else { withAnimation(Motion.easeOut(0.9)) { light = 1 } }
        }
    }
}

private struct Section<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    @Environment(\.palette) private var p

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Txt(title, 13, p.accent, .bold)
            content()
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(p.card, radius: 16)
    }
}

// ---------- Pieces ----------

/// Arabic on one line, shrinking to fit.
private struct FitArabic: View {
    let text: String
    let size: CGFloat
    var min: CGFloat = 14
    @Environment(\.palette) private var p

    var body: some View {
        Text(verbatim: text)
            .font(AppFont.quran(size))
            .foregroundStyle(p.title)
            .lineLimit(1)
            .minimumScaleFactor(min / size)
            .multilineTextAlignment(.center)
            .environment(\.layoutDirection, .rightToLeft)
    }
}

private struct NumberRing: View {
    let number: Int
    let size: CGFloat
    @Environment(\.palette) private var p

    var body: some View {
        Txt(localNumber(number), size * (number > 9 ? 0.36 : 0.4), p.accent, .bold, family: .sans)
            .frame(width: size, height: size)
            .overlay(Circle().stroke(p.accent.opacity(0.45), lineWidth: 1))
    }
}

/// A soft round light at the centre: no pattern, just warmth.
private struct Glow: View {
    let color: Color
    let strength: Double
    var scale: CGFloat = 1

    var body: some View {
        GeometryReader { geo in
            let r = min(geo.size.width, geo.size.height) / 2 * scale
            RadialGradient(colors: [color.opacity(strength), color.opacity(0)], center: .center, startRadius: 0, endRadius: max(r, 0.1))
        }
    }
}

/// The icon fonts have no heart, so it is drawn.
struct HeartShape: Shape {
    func path(in r: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        var path = Path()
        path.move(to: p(0.5, 0.88))
        path.addCurve(to: p(0.04, 0.31), control1: p(0.18, 0.64), control2: p(0.04, 0.47))
        path.addCurve(to: p(0.28, 0.07), control1: p(0.04, 0.17), control2: p(0.15, 0.07))
        path.addCurve(to: p(0.5, 0.2), control1: p(0.37, 0.07), control2: p(0.45, 0.12))
        path.addCurve(to: p(0.72, 0.07), control1: p(0.55, 0.12), control2: p(0.63, 0.07))
        path.addCurve(to: p(0.96, 0.31), control1: p(0.85, 0.07), control2: p(0.96, 0.17))
        path.addCurve(to: p(0.5, 0.88), control1: p(0.96, 0.47), control2: p(0.82, 0.64))
        path.closeSubpath()
        return path
    }
}

/// Fills with the accent and sends out a ring when a name is kept.
private struct HeartButton: View {
    let favourite: Bool
    let toggle: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var burst = 0.0

    var body: some View {
        ZStack {
            if burst > 0 && burst < 1 {
                Circle()
                    .stroke(p.accent.opacity(1 - burst), lineWidth: 2.5 * (1 - burst) + 0.5)
                    .frame(width: 40 + 18 * burst, height: 40 + 18 * burst)
            }
            Circle().fill(favourite ? p.accent : p.card).frame(width: 40, height: 40)
            HeartShape().stroke(p.title, lineWidth: 19 * 0.09).frame(width: 19, height: 19).opacity(favourite ? 0 : 1)
            HeartShape().fill(.white).frame(width: 19, height: 19).scaleEffect(favourite ? 1 : 0.01)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.4), value: favourite)
        .frame(width: 40, height: 40)
        .sensoryFeedback(trigger: favourite) { _, now in now ? .impact(weight: .medium) : .selection }
        .pressable(scale: 0.88) {
            if !favourite && !still {
                burst = 0.001
                withAnimation(.easeOut(duration: 0.52)) { burst = 1 }
            }
            toggle()
        }
    }
}

/// Rounded previous / next button showing the neighbouring name.
private struct PillButton: View {
    let label: String
    let forward: Bool
    var filled = false
    let enabled: Bool
    let action: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        let fg = filled ? Color.white : p.title
        // Forward points the way the pages turn: right, or left in Urdu.
        let arrow = Icon(.chevronRight, filled ? fg : p.accent, 20).scaleEffect(x: forward != (direction == .rightToLeft) ? 1 : -1)
        HStack(spacing: 6) {
            if !forward { arrow }
            Txt(label, 14, fg, .bold, family: .sans, lines: 1)
                .id(label)
                .transition(.opacity)
            if forward { arrow }
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity)
        .frame(height: 48)
        .background(filled ? p.accent : p.card, in: Capsule())
        .opacity(enabled ? 1 : 0.35)
        .animation(Motion.easeOut(Motion.fast), value: label)
        .pressable(scale: 0.96) { if enabled { action() } }
    }
}
