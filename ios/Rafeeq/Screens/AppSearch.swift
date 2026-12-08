import RafeeqCore
import SwiftUI

/*
 * The app-wide search: it finds everything the app holds, as the Android app's
 * AppSearch.kt: screens, tabs and settings, prayer times, surahs, juz and ayah
 * numbers, Allah's and the Prophet's names, and ayahs by their Arabic, English,
 * Urdu or transliteration.
 *
 * Every new feature, screen, tab or setting must be added to appEntries().
 */

/// What an entry's action can use.
@MainActor
struct SearchGo {
    let nav: Navigator
    let sheet: (SettingSheet) -> Void
    let open: (String) -> Void

    /// Opens a screen over search; back comes back to search.
    func push(_ route: Route) { nav.push(route) }

    /// Opens a tab: search and anything under it go.
    func tab(_ tab: Navigator.Tab) {
        nav.path.removeAll()
        nav.tab = tab
    }
}

/// A screen, tab, setting or action of the app that search can open.
private struct AppEntry: Sendable {
    let title: Bi
    let place: Bi
    let icon: Glyph
    let keys: String
    let go: @MainActor @Sendable (SearchGo) -> Void
}

/// Everything in the app a person might look for. Add every new feature here.
@MainActor
private func appEntries(asmaUnNabi: Bool) -> [AppEntry] {
    let tab = Bi("Tab", "ٹیب"), namaz = Bi("Namaz", "نماز"), explore = Bi("Explore", "دریافت کریں")
    let general = Bi("Settings › General", "ترتیبات › عمومی"), prayer = Bi("Settings › Prayer", "ترتیبات › نماز")
    let quran = Bi("Settings › Qur'an", "ترتیبات › قرآن"), support = Bi("Settings › Support", "ترتیبات › مدد")
    let info = Bi("Settings › App info", "ترتیبات › ایپ")
    var entries = [
        // Tabs
        AppEntry(title: Bi("Home", "ہوم"), place: tab, icon: .mosque, keys: "home rafeeq countdown ramadan eid main ہوم") { $0.tab(.home) },
        AppEntry(title: Bi("Qur'an", "قرآن"), place: tab, icon: .quranSolid, keys: "quran koran surah juz para read tilawat قرآن سورت پارہ") { $0.tab(.quran) },
        AppEntry(title: Bi("Qibla", "قبلہ"), place: tab, icon: .kaabaSolid, keys: "qibla kaaba kabah direction compass قبلہ کعبہ") { $0.tab(.qibla) },
        AppEntry(title: Bi("Settings", "ترتیبات"), place: tab, icon: .settings, keys: "settings options preferences ترتیبات") { $0.tab(.settings) },
        // Explore
        AppEntry(title: Bi("Namaz", "نماز"), place: namaz, icon: .menuBookRounded, keys: "namaz salah salat prayer rakat rakaat نماز") { $0.push(.namaz(tab: 0)) },
        AppEntry(title: Bi("Janaza", "جنازہ"), place: namaz, icon: .menuBookRounded, keys: "namaz salah janaza janazah funeral dua mayyit نماز جنازہ میت") { $0.push(.namaz(tab: 1)) },
        AppEntry(title: Bi("Eid ul-Fitr", "عید الفطر"), place: namaz, icon: .menuBookRounded, keys: "namaz salah eid ul fitr choti eid sadqa fitr نماز عید الفطر") { $0.push(.namaz(tab: 2)) },
        AppEntry(title: Bi("Eid ul-Adha", "عید الاضحیٰ"), place: namaz, icon: .menuBookRounded, keys: "namaz salah eid ul adha bakra eid qurbani tashreeq نماز عید الاضحی قربانی") { $0.push(.namaz(tab: 3)) },
        AppEntry(title: Bi("Complete Namaz Guide", "مکمل نماز گائیڈ"), place: namaz, icon: .menuBook, keys: "namaz guide how to pray method tashahhud darood sana نماز کا طریقہ") { $0.push(.namazGuide) },
        AppEntry(title: Bi("Wudu", "وضو"), place: namaz, icon: .menuBook, keys: "wudu wuzu ablution وضو") { $0.push(.wudu) },
        AppEntry(title: Bi("Islamic calendar", "اسلامی کیلنڈر"), place: explore, icon: .islamicCalendar, keys: "calendar hijri islamic date month کیلنڈر ہجری") { $0.push(.hijriCalendar) },
        AppEntry(title: Bi("Asma ul Husna", "اسماء الحسنیٰ"), place: Bi("99 names of Allah ﷻ", "اللہ ﷻ کے 99 نام"), icon: .allahSolid, keys: "asma ul husna asmaul allah names 99 اسماء الحسنی اللہ") { $0.push(.asmaList(nabi: false)) },
    ]
    if asmaUnNabi {
        entries.append(AppEntry(title: Bi("Asma un Nabi", "اسماء النبی"), place: Bi("99 names of the Prophet ﷺ", "نبی ﷺ کے 99 نام"), icon: .muhammadSolid, keys: "asma un nabi asmaul prophet muhammad names 99 اسماء النبی نبی") { $0.push(.asmaList(nabi: true)) })
    }
    entries += [
        AppEntry(title: Bi("Ayah picture", "آیت کی تصویر"), place: explore, icon: .photoOnRectangle, keys: "ayah picture image photo share wallpaper آیت تصویر") { $0.push(.ayahPicture(surah: nil, ayah: nil, asma: nil, nabi: false)) },
        AppEntry(title: Bi("16 Line Quran", "16 سطری قرآن"), place: explore, icon: .quranBookSolid, keys: "16 line quran hafizi mushaf page sixteen سطری") { $0.push(.sixteenLine) },
        AppEntry(title: Bi("Prayer times", "نماز کے اوقات"), place: Bi("Prayer", "نماز"), icon: .accessTime, keys: "prayer times timings schedule namaz waqt اوقات") { $0.push(.prayerTimes) },
        // Settings
        AppEntry(title: Bi("Language", "زبان"), place: general, icon: .translate, keys: "language english urdu زبان اردو") { $0.sheet(.language) },
        AppEntry(title: Bi("Location", "مقام"), place: general, icon: .location, keys: "location city country gps مقام شہر") { $0.push(.location) },
        AppEntry(title: Bi("App theme", "ایپ تھیم"), place: general, icon: .palette, keys: "theme dark light mode night تھیم") { $0.sheet(.theme) },
        AppEntry(title: Bi("Calculation method", "حساب کا طریقہ"), place: prayer, icon: .clock, keys: "calculation method karachi isna mwl umm al qura حساب") { $0.push(.calculationMethod) },
        AppEntry(title: Bi("Juristic method", "فقہی طریقہ"), place: prayer, icon: .layers, keys: "juristic method hanafi shafi asr fiqh فقہی حنفی") { $0.sheet(.juristic) },
        AppEntry(title: Bi("High latitude rule", "اعلی عرض البلد کا قاعدہ"), place: prayer, icon: .public, keys: "high latitude rule angle seventh night") { $0.sheet(.highLatitude) },
        AppEntry(title: Bi("Hijri correction", "ہجری کورکشن"), place: prayer, icon: .calendar, keys: "hijri correction date adjust moon ہجری") { $0.sheet(.hijriCorrection) },
        AppEntry(title: Bi("Time format", "وقت کا فارمیٹ"), place: prayer, icon: .schedule, keys: "time format 12 24 hour clock وقت") { $0.sheet(.timeFormat) },
        AppEntry(title: Bi("Notifications", "اطلاعات"), place: prayer, icon: .notifications, keys: "notification azan adhan alarm reminder sound اذان اطلاع") { $0.push(.notificationSettings) },
        AppEntry(title: Bi("Notification time", "اطلاع کا وقت"), place: prayer, icon: .schedule, keys: "notification time early before minutes reminder timing اطلاع وقت پہلے منٹ") { $0.push(.notificationTiming) },
        AppEntry(title: Bi("Quran view settings", "قرآن کی ترتیبات"), place: quran, icon: .formatSize, keys: "quran settings font size arabic translation transliteration view") { $0.push(.quranSettings) },
        AppEntry(title: Bi("Choose reciter", "قاری منتخب کریں"), place: quran, icon: .recordVoice, keys: "reciter qari audio recitation sudais alafasy قاری تلاوت") { $0.push(.chooseReciter) },
        AppEntry(title: Bi("Sleep timer", "سلیپ ٹائمر"), place: quran, icon: .nightlight, keys: "sleep timer stop recitation player audio end of surah juz نیند ٹائمر") { $0.push(.ayahFocus) },
        AppEntry(title: Bi("Translation", "ترجمہ"), place: quran, icon: .translateRounded, keys: "translation tarjuma asad jalandhari ترجمہ") { $0.push(.translationPicker(forPicture: false)) },
        AppEntry(title: Bi("Feedback", "تبصرہ"), place: support, icon: .chatBubble, keys: "feedback suggestion contact تبصرہ") { $0.open(Links.feedback) },
        AppEntry(title: Bi("Report a mistake", "غلطی کی اطلاع دیں"), place: support, icon: .mail, keys: "report mistake error wrong ghalti email غلطی") { $0.open(Links.reportMistake) },
        AppEntry(title: Bi("Report an issue", "مسئلہ رپورٹ کریں"), place: support, icon: .bugReport, keys: "report issue bug crash مسئلہ") { $0.open(Links.reportIssue) },
        AppEntry(title: Bi("Contribute", "تعاون کریں"), place: support, icon: .code, keys: "contribute github code open source") { $0.open(Links.repository) },
        AppEntry(title: Bi("Privacy policy", "رازداری کی پالیسی"), place: info, icon: .privacyTip, keys: "privacy policy data رازداری") { $0.open(Links.privacy) },
        AppEntry(title: Bi("Terms and conditions", "شرائط و ضوابط"), place: info, icon: .gavel, keys: "terms conditions شرائط") { $0.open(Links.terms) },
        AppEntry(title: Bi("Licences", "لائسنس"), place: info, icon: .description, keys: "licence license open source credits لائسنس") { $0.push(.licences) },
        AppEntry(title: Bi("Our other apps and games", "ہماری دیگر ایپس اور گیمز"), place: info, icon: .apps, keys: "other apps games sazen about website ایپس") { $0.open(Links.sazen) },
        AppEntry(title: Bi("Version", "ورژن"), place: info, icon: .tag, keys: "version what's new update ورژن") { $0.push(.version) },
    ]
    return entries
}

/// The day's times that search can show.
private enum PrayerKind: CaseIterable {
    case fajr, sunrise, dhuhr, asr, maghrib, isha, sehri, iftar, tahajjud

    var title: Bi {
        switch self {
        case .fajr: Bi("Fajr", "فجر")
        case .sunrise: Bi("Sunrise", "طلوعِ آفتاب")
        case .dhuhr: Bi("Dhuhr", "ظہر")
        case .asr: Bi("Asr", "عصر")
        case .maghrib: Bi("Maghrib", "مغرب")
        case .isha: Bi("Isha", "عشاء")
        case .sehri: Bi("Sehri ends", "سحری کا اختتام")
        case .iftar: Bi("Iftar", "افطار")
        case .tahajjud: Bi("Tahajjud", "تہجد")
        }
    }

    var keys: String {
        switch self {
        case .fajr: "fajr fajar subh morning فجر صبح"
        case .sunrise: "sunrise tulu ishraq shuruq طلوع اشراق"
        case .dhuhr: "dhuhr zuhr zohar duhr noon jumma ظہر"
        case .asr: "asr asar afternoon عصر"
        case .maghrib: "maghrib magrib sunset مغرب"
        case .isha: "isha esha night عشاء"
        case .sehri: "sehri suhoor suhur sahur fast roza سحری"
        case .iftar: "iftar iftari roza fast افطار"
        case .tahajjud: "tahajjud qiyam night prayer تہجد"
        }
    }

    var icon: Glyph {
        switch self {
        case .fajr, .maghrib, .sehri: .twilight
        case .isha, .tahajjud: .nightlight
        default: .sunny
        }
    }
}

private enum Hit: Sendable {
    case feature(AppEntry)
    case prayer(PrayerKind)
    case surah(Surah, why: Bi?)
    case juz(Int)
    case ayahNumber(Surah, Int)
    case name(AsmaName)
    case verse(Int, QuranSearch.Field)

    var key: String {
        switch self {
        case .feature(let e): e.title.en
        case .prayer(let k): "\(k)"
        case .surah(let s, _): "s\(s.number)"
        case .juz(let n): "j\(n)"
        case .ayahNumber(let s, let a): "a\(s.number)-\(a)"
        case .name(let n): n.ref
        case .verse(let i, _): "v\(i)"
        }
    }
}

private struct ResultSection: Sendable {
    let title: Bi
    let hits: [Hit]
    var total: Int

    init(_ title: Bi, _ hits: [Hit], total: Int? = nil) {
        self.title = title
        self.hits = hits
        self.total = total ?? hits.count
    }
}

/// What was searched; kept while a result is open, so back finds it again.
@MainActor @Observable
final class SearchState {
    static let shared = SearchState()
    var query = ""
}

// ---------- The screen ----------

struct AppSearchScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(Features.self) private var features
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @Environment(\.openURL) private var openURL
    @State private var state = SearchState.shared
    @State private var quran: QuranText?
    @State private var texts: QuranSearch.Texts?
    @State private var names: (allah: [AsmaName], nabi: [AsmaName])?
    @State private var sections: [ResultSection] = []
    @State private var resultsFor: String?
    @State private var sheet: SettingSheet?
    @FocusState private var focused: Bool

    var body: some View {
        let urdu = language == .urdu
        let entries = appEntries(asmaUnNabi: features.asmaUnNabi)
        let go = SearchGo(nav: nav, sheet: { focused = false; sheet = $0 }, open: { url in openURL(URL(string: url)!) })
        VStack(spacing: 0) {
            // The field.
            HStack(spacing: 0) {
                BackArrow { focused = false; state.query = ""; nav.pop() }
                    .frame(width: 48, height: 48)
                HStack(spacing: 10) {
                    Icon(.search, p.subtitle, 20)
                    TextField("", text: $state.query, prompt: Text(urdu ? "قرآن، سورت، نماز، ترتیبات…" : "Quran, surah, prayer, settings…").foregroundStyle(p.subtitle))
                        .font(urdu ? AppFont.urdu(15) : AppFont.sans(16))
                        .foregroundStyle(p.title)
                        .focused($focused)
                        .submitLabel(.search)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    if !state.query.isEmpty {
                        Icon(.close, p.subtitle, 18).frame(width: 36, height: 36).pressable(scale: 0.9) { state.query = "" }
                    }
                }
                .padding(.leading, 16)
                .padding(.trailing, 6)
                .frame(height: 48)
                .background(p.card, in: Capsule())
            }
            .padding(8)

            ScrollViewReader { scroller in
                ScrollView {
                    LazyVStack(spacing: 8) {
                        Color.clear.frame(height: 0).id("top")
                        let query = state.query
                        if query.trimmingCharacters(in: .whitespaces).isEmpty {
                            Heading(text: urdu ? "تلاش کر کے دیکھیں" : "Try searching")
                            Suggestions { state.query = $0 }
                            Heading(text: urdu ? "فوری رسائی" : "Quick access").padding(.top, 8)
                            ForEach(entries.prefix(16), id: \.title.en) { entry in
                                FeatureRow(entry: entry, go: go)
                            }
                        } else if sections.isEmpty && resultsFor == query {
                            Txt(urdu ? "\"\(query)\" کے لیے کچھ نہیں ملا" : "Nothing found for \"\(query)\"", 15, p.subtitle, align: .center)
                                .frame(maxWidth: .infinity)
                                .padding(.top, 48)
                        } else {
                            ForEach(sections.indices, id: \.self) { si in
                                let section = sections[si]
                                Heading(text: section.title.get, count: localNumber(section.total))
                                ForEach(section.hits.indices, id: \.self) { i in
                                    HitRow(hit: section.hits[i], query: resultsFor ?? query, quran: quran, texts: texts, go: go)
                                        .id("\(section.title.en):\(section.hits[i].key)")
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 32)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.immediately)
                .onChange(of: resultsFor) { scroller.scrollTo("top") }
            }
        }
        .background(p.background)
        .sheet(item: $sheet) { SettingSheetView(sheet: $0) }
        .task {
            // A fresh search types straight away; one come back to shows its results.
            if state.query.isEmpty { focused = true }
            names = try? await AppData.shared.asma()
            quran = try? await AppData.shared.quran()
            texts = try? await AppData.shared.quranSearch()
        }
        .task(id: SearchInputs(query: state.query, ready: (quran != nil ? 1 : 0) + (texts != nil ? 2 : 0) + (names != nil ? 4 : 0))) {
            let query = state.query
            if query.trimmingCharacters(in: .whitespaces).isEmpty {
                sections = []
                resultsFor = nil
                return
            }
            if resultsFor != nil { try? await Task.sleep(for: .milliseconds(60)) }
            if Task.isCancelled { return }
            let allah = names?.allah ?? [], nabi = features.asmaUnNabi ? (names?.nabi ?? []) : []
            let quran = quran, texts = texts
            let found = await Task.detached(priority: .userInitiated) {
                search(query, entries, quran, texts, allah, nabi)
            }.value
            if Task.isCancelled { return }
            sections = found
            resultsFor = query
        }
    }
}

private struct SearchInputs: Equatable {
    let query: String
    let ready: Int
}

private struct Heading: View {
    let text: String
    var count: String?
    @Environment(\.palette) private var p

    var body: some View {
        HStack(spacing: 12) {
            Txt(text, 13, p.subtitle, .semibold, lines: 1, tracking: 0.4).frame(maxWidth: .infinity, alignment: .leading)
            if let count {
                Txt(count, 13, p.accent, .semibold, family: .sans)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 2)
                    .background(p.accent.opacity(0.1), in: Capsule())
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 10)
        .padding(.bottom, 2)
    }
}

/// Things to try, in a wrapping row.
private struct Suggestions: View {
    let pick: (String) -> Void
    @Environment(\.palette) private var p

    var body: some View {
        let words = ["Fajr", "Mulk", "114", "الرحمن", "Janaza", "Theme", "99", "Mercy"]
        FlowLayout(spacing: 4) {
            ForEach(words, id: \.self) { s in
                Txt(s, 14, p.accent, .semibold, family: SearchText.hasArabic(s) ? .quran : .sans)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(p.accent.opacity(0.1), in: Capsule())
                    .pressable { pick(s) }
            }
        }
        .padding(.top, 6)
    }
}

/// Lays its children out in rows, wrapping to the next when one is full.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width {
                y += row + spacing
                x = 0
                row = 0
            }
            x += size.width + spacing
            widest = max(widest, x - spacing)
            row = max(row, size.height)
        }
        return CGSize(width: proposal.width ?? widest, height: y + row)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > bounds.width {
                y += row + spacing
                x = 0
                row = 0
            }
            view.place(at: CGPoint(x: bounds.minX + x, y: bounds.minY + y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            row = max(row, size.height)
        }
    }
}

// ---------- Finding ----------

private func search(
    _ query: String, _ entries: [AppEntry], _ quran: QuranText?, _ texts: QuranSearch.Texts?, _ allah: [AsmaName], _ nabi: [AsmaName]
) -> [ResultSection] {
    let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
    let number = Int(searchKey(q))
    var out: [ResultSection] = []

    // Prayer times.
    if number == nil {
        let prayers = PrayerKind.allCases.map { ($0, Fuzzy.score(q, $0.title.en, $0.title.ur, $0.keys)) }
            .filter { $0.1 >= 64 }.sorted { $0.1 > $1.1 }
        if !prayers.isEmpty { out.append(ResultSection(Bi("Prayer times today", "آج کے اوقاتِ نماز"), prayers.map { .prayer($0.0) })) }
    }

    // The app's screens and settings.
    let features = entries.map { ($0, Fuzzy.score(q, $0.title.en, $0.title.ur, $0.keys)) }
        .filter { $0.1 >= 64 }.sorted { $0.1 > $1.1 }.prefix(8)
    let featureSection = features.isEmpty ? nil : ResultSection(Bi("In the app", "ایپ میں"), features.map { .feature($0.0) })

    if let quran {
        // Surahs: by number, ayah count, or name and meaning in any spelling.
        var surahs: [Hit] = []
        if let number {
            if number >= 1 && number <= quran.surahs.count { surahs.append(.surah(quran.surahs[number - 1], why: nil)) }
            for s in quran.surahs where s.ayahs.count == number {
                surahs.append(.surah(s, why: Bi("\(number) ayahs", "\(urduDigitsOf(number)) آیات")))
            }
        } else {
            quran.surahs.map { s in (s, Fuzzy.score(q, s.englishName, s.englishNameTranslation, SurahNames.urdu[s.number], s.name, "surah \(s.englishName)")) }
                .filter { $0.1 >= 64 }.sorted { $0.1 > $1.1 }.prefix(8)
                .forEach { surahs.append(.surah($0.0, why: nil)) }
        }
        if !surahs.isEmpty { out.append(ResultSection(Bi("Surahs", "سورتیں"), surahs)) }

        // Juz.
        let juz: [Int] = if let number {
            (1...30).contains(number) ? [number] : []
        } else {
            Array((1...30).filter { j in
                Fuzzy.score(q, JuzNames.urdu[j - 1], j - 1 < JuzNames.english.count ? JuzNames.english[j - 1] : "", "para \(j)", "juz \(j)") >= 75
            }.prefix(4))
        }
        if !juz.isEmpty { out.append(ResultSection(Bi("Juz", "پارے"), juz.map { .juz($0) })) }
    }

    // Allah's and the Prophet's names (by name, meaning or number).
    if !q.isEmpty {
        let a = AsmaSearch.search(allah, q)
        if !a.isEmpty { out.append(ResultSection(Bi("Asma ul Husna ﷻ", "اسماء الحسنیٰ ﷻ"), a.prefix(6).map { .name($0) }, total: a.count)) }
        let n = AsmaSearch.search(nabi, q)
        if !n.isEmpty { out.append(ResultSection(Bi("Asma un Nabi ﷺ", "اسماء النبی ﷺ"), n.prefix(6).map { .name($0) }, total: n.count)) }
    }

    if let featureSection {
        // A feature that matches well leads; a loose one follows the Quran.
        if features[features.startIndex].1 >= 82 || number != nil {
            let at = out.first?.title.en == "Prayer times today" ? 1 : 0
            out.insert(featureSection, at: min(out.count, at))
        } else {
            out.append(featureSection)
        }
    }

    if let quran, let number {
        // Ayah number N in every surah long enough.
        let withAyah = quran.surahs.filter { $0.ayahs.count >= number }
        if number > 0 && !withAyah.isEmpty {
            out.append(ResultSection(Bi("Ayah \(number)", "آیت \(number)"), withAyah.prefix(10).map { .ayahNumber($0, number) }, total: withAyah.count))
        }
    }

    // Ayahs by their words.
    if let texts {
        for found in QuranSearch.find(texts, q) {
            let title: Bi = switch found.field {
            case .arabic: Bi("In the Quran (Arabic)", "قرآن (عربی)")
            case .urdu: Bi("Urdu translation (Jalandhari)", "اردو ترجمہ (جالندھری)")
            case .english: Bi("English translation (Asad)", "انگریزی ترجمہ (اسد)")
            case .transliteration: Bi("Transliteration", "رومن عربی")
            }
            out.append(ResultSection(title, found.ayahs.map { .verse($0, found.field) }, total: found.total))
        }
    }
    return out
}

private func urduDigitsOf(_ n: Int) -> String {
    let digits = Array("۰۱۲۳۴۵۶۷۸۹")
    return String(String(n).map { $0.wholeNumberValue.map { digits[$0] } ?? $0 })
}

// ---------- Rows ----------

private struct IconRow: View {
    let icon: Glyph
    let title: String
    let subtitle: String?
    var trailing: String?
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        HStack(spacing: 12) {
            Icon(icon, p.accent, 22)
                .frame(width: 40, height: 40)
                .background(p.accent.opacity(0.1), in: Circle())
            VStack(alignment: .leading, spacing: 0) {
                Txt(title, 15, p.title, .semibold, lines: 1)
                if let subtitle, !subtitle.isEmpty { Txt(subtitle, 13, p.subtitle, lines: 1) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let trailing { Txt(trailing, 17, p.accent, .semibold, family: .sans) }
        }
        .padding(14)
        .card(p.card, radius: 14)
        .pressable(action)
    }
}

private struct FeatureRow: View {
    let entry: AppEntry
    let go: SearchGo

    var body: some View {
        IconRow(icon: entry.icon, title: entry.title.get, subtitle: entry.place.get) { entry.go(go) }
    }
}

private struct HitRow: View {
    let hit: Hit
    let query: String
    let quran: QuranText?
    let texts: QuranSearch.Texts?
    let go: SearchGo
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language == .urdu
        switch hit {
        case .feature(let entry):
            FeatureRow(entry: entry, go: go)
        case .prayer(let kind):
            PrayerHitRow(kind: kind, go: go)
        case .surah(let s, let why):
            IconRow(
                icon: .quranSolid,
                title: "\(localNumber(s.number)). \(urdu ? SurahNames.urdu[s.number] : s.englishName)",
                subtitle: [why?.get, urdu ? nil : s.englishNameTranslation, "\(localNumber(s.ayahs.count)) \(urdu ? "آیات" : "ayahs")"].compactMap { $0 }.joined(separator: "  ·  ")
            ) { go.push(.quranReader(surah: s.number, ayah: nil, juz: nil)) }
        case .juz(let n):
            IconRow(icon: .quranBookSolid, title: "\(urdu ? "پارہ" : "Juz") \(localNumber(n))", subtitle: urdu ? JuzNames.urdu[n - 1] : (n - 1 < JuzNames.english.count ? JuzNames.english[n - 1] : "")) {
                go.push(.quranReader(surah: nil, ayah: nil, juz: n))
            }
        case .ayahNumber(let s, let a):
            VerseCard(place: "\(urdu ? SurahNames.urdu[s.number] : s.englishName) \(localNumber(s.number)):\(localNumber(a))", arabic: s.ayahs[a - 1].text, arabicQuery: "", translation: nil, query: "") {
                go.push(.quranReader(surah: s.number, ayah: a, juz: nil))
            }
        case .name(let n):
            IconRow(icon: n.nabi ? .muhammadSolid : .allahSolid, title: n.transliteration, subtitle: n.meaning(urdu: urdu), trailing: localNumber(n.number)) {
                go.push(.asmaDetail(refs: [n.ref], index: 0))
            }
        case .verse(let index, let field):
            if let quran, index < quran.ayahs.count {
                let ayah = quran.ayahs[index]
                let surah = quran.surah(ayah.surahNumber)
                // An Arabic match shows the translation in the app's language for context.
                let shown: QuranSearch.Field = field == .arabic ? (urdu ? .urdu : .english) : field
                let other = texts?.original[shown].flatMap { index < $0.count ? $0[index] : nil }
                VerseCard(
                    place: "\(urdu ? SurahNames.urdu[surah.number] : surah.englishName) \(localNumber(surah.number)):\(localNumber(ayah.numberInSurah))",
                    arabic: ayah.text,
                    arabicQuery: field == .arabic ? query : "",
                    translation: other.map { Translation(text: $0, rtl: shown == .urdu, transliteration: shown == .transliteration) },
                    query: query
                ) { go.push(.quranReader(surah: surah.number, ayah: ayah.numberInSurah, juz: nil)) }
            }
        }
    }
}

private struct PrayerHitRow: View {
    let kind: PrayerKind
    let go: SearchGo
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language == .urdu
        let s = RafeeqCore.Settings.shared
        let at: String? = s.location.map { location in
            let day = PrayerDay.of(location, .today(), s.calcMethod, s.asrMethod, s.highLatitude)
            let t = day.today
            let value: LocalDateTime = switch kind {
            case .fajr: day.local(t.fajr)
            case .sunrise: day.local(t.sunrise)
            case .dhuhr: day.local(t.dhuhr)
            case .asr: day.local(t.asr)
            case .maghrib, .iftar: day.local(t.maghrib)
            case .isha: day.local(t.isha)
            case .sehri: day.local(t.fajr).plusMinutes(-1)
            case .tahajjud: day.tahajjudStart
            }
            return time(value)
        }
        IconRow(
            icon: kind.icon, title: kind.title.get,
            subtitle: s.location == nil ? (urdu ? "مقام منتخب کریں" : "Set your location to see the time") : (urdu ? "آج" : "Today"),
            trailing: at
        ) { go.push(s.location == nil ? .location : .prayerTimes) }
    }
}

private struct Translation {
    let text: String
    let rtl: Bool
    let transliteration: Bool
}

/// An ayah: where it is, its Arabic (match highlighted), and a translation (match highlighted).
private struct VerseCard: View {
    let place: String
    let arabic: String
    let arabicQuery: String
    let translation: Translation?
    let query: String
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Txt(place, 12, p.accent, .semibold, lines: 1)
            Text(marked(arabic, SearchText.fold(arabicQuery)))
                .font(AppFont.quran(22))
                .foregroundStyle(p.title)
                .lineSpacing(22 * 0.3)
                .lineLimit(3)
                // In a right-to-left layout, leading is the right-hand edge.
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, .rightToLeft)
                .padding(.top, 8)
            if let translation {
                let text = translation.transliteration
                    ? marked(translation.text, SearchText.translitRanges(translation.text, SearchText.translitKey(query)))
                    : marked(translation.text, SearchText.fold(query))
                Text(text)
                    .font(translation.rtl ? AppFont.urdu(16) : AppFont.sans(14))
                    .foregroundStyle(p.subtitle)
                    .lineSpacing(translation.rtl ? 2 : 14 * 0.2)
                    .lineLimit(4)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, translation.rtl ? .rightToLeft : .leftToRight)
                    .padding(.top, 6)
            }
        }
        .padding(14)
        .card(p.card, radius: 14)
        .pressable(action)
    }

    /// [text] with every match of the folded [query] marked: the phrase, or else each of its words.
    private func marked(_ text: String, _ query: String) -> AttributedString {
        if query.trimmingCharacters(in: .whitespaces).isEmpty { return AttributedString(text) }
        var ranges = SearchText.ranges(text, query)
        if ranges.isEmpty {
            ranges = query.split(separator: " ").filter { $0.count >= 2 }.flatMap { SearchText.ranges(text, String($0)) }.sorted { $0.lowerBound < $1.lowerBound }
        }
        return marked(text, ranges)
    }

    /// Ranges are UTF-16 offsets, inclusive.
    private func marked(_ text: String, _ ranges: [ClosedRange<Int>]) -> AttributedString {
        if ranges.isEmpty { return AttributedString(text) }
        let units = Array(text.utf16)
        func piece(_ from: Int, _ to: Int) -> String { String(decoding: units[from..<to], as: UTF16.self) }
        var out = AttributedString()
        var at = 0
        for r in ranges where r.lowerBound >= at && r.upperBound < units.count {
            out += AttributedString(piece(at, r.lowerBound))
            var hit = AttributedString(piece(r.lowerBound, r.upperBound + 1))
            hit.foregroundColor = p.accent
            hit.backgroundColor = p.accent.opacity(0.16)
            out += hit
            at = r.upperBound + 1
        }
        out += AttributedString(piece(at, units.count))
        return out
    }
}

/// The links the app opens outside itself.
enum Links {
    static let feedback = "https://forms.gle/cDLne2RtGvfmqrJn9"
    static let repository = "https://github.com/teamsazen/Rafeeq"
    static let reportIssue = "https://github.com/teamsazen/Rafeeq/issues/new"
    static let privacy = "https://rafeeq.teamsazen.com/privacy"
    static let terms = "https://rafeeq.teamsazen.com/terms"
    static let website = "https://rafeeq.teamsazen.com"
    static let sazen = "https://teamsazen.com"
    static let reportEmail = "teamsazen@gmail.com"

    /// An email draft to report a mistake in the content.
    static var reportMistake: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let subject = "Rafeeq: mistake report"
        let body = "Where in the app (e.g. Surah and ayah, or the screen):\n\nWhat is wrong:\n\n\nApp version: \(version)\n"
        var c = URLComponents()
        c.scheme = "mailto"
        c.path = reportEmail
        c.queryItems = [URLQueryItem(name: "subject", value: subject), URLQueryItem(name: "body", value: body)]
        return c.string ?? "mailto:\(reportEmail)"
    }
}
