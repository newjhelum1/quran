import RafeeqCore
import SwiftUI

/*
 * The namaz guide: the five prayers with their rak'at, the complete guide to praying,
 * wudu, Janaza and the two Eid prayers, as the Android app's NamazScreens.kt and
 * NamazTabs.kt. Like there, the words are written in both languages in place.
 * This content needs a scholar's review before release.
 */

struct NamazStep: Sendable {
    let id: String
    let titleEn: String
    let titleUr: String
    let arabic: String?
    let urdu: String?
    let repeatCount: Int?
}

struct NamazPrayer: Sendable {
    let id: String
    let nameEn: String
    let nameUr: String
    let fard: Int
    let sunnah: Int
    let steps: [NamazStep]
}

struct WuduStep: Sendable {
    let step: Int
    let titleEn: String
    let titleUr: String
    let descriptionEn: String
    let descriptionUr: String
    let arabic: String?
    let repeatCount: Int?
}

/// namaz_prayers.json and wudu_steps.json, read once.
@MainActor @Observable
final class NamazStore {
    static let shared = NamazStore()
    private(set) var prayers: [NamazPrayer]?
    private(set) var wudu: [WuduStep]?

    func load() async {
        guard prayers == nil else { return }
        let loaded = await Task.detached { () -> ([NamazPrayer], [WuduStep]) in
            func read(_ name: String) -> [[String: Any]] {
                guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
                      let data = try? Data(contentsOf: url) else { return [] }
                return (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] ?? []
            }
            func text(_ o: [String: Any], _ key: String) -> String? { (o[key] as? String).flatMap { $0.isEmpty ? nil : $0 } }
            let prayers = read("namaz_prayers").map { o in
                NamazPrayer(
                    id: o["id"] as? String ?? "", nameEn: o["nameEn"] as? String ?? "", nameUr: o["nameUr"] as? String ?? "",
                    fard: o["rakaatFard"] as? Int ?? 0, sunnah: o["rakaatSunnah"] as? Int ?? 0,
                    steps: (o["components"] as? [[String: Any]] ?? []).map { c in
                        NamazStep(
                            id: c["id"] as? String ?? "", titleEn: c["titleEn"] as? String ?? "", titleUr: c["titleUr"] as? String ?? "",
                            arabic: text(c, "arabicText"), urdu: text(c, "urduTranslation"), repeatCount: c["repeatCount"] as? Int
                        )
                    }
                )
            }
            let wudu = read("wudu_steps").map { o in
                WuduStep(
                    step: o["step"] as? Int ?? 0, titleEn: o["titleEn"] as? String ?? "", titleUr: o["titleUr"] as? String ?? "",
                    descriptionEn: o["descriptionEn"] as? String ?? "", descriptionUr: o["descriptionUr"] as? String ?? "",
                    arabic: text(o, "arabicText"), repeatCount: o["repeatCount"] as? Int
                )
            }
            return (prayers, wudu)
        }.value
        prayers = loaded.0
        wudu = loaded.1
    }
}

/// Text in English and Urdu.
struct Bi: Sendable {
    let en: String
    let ur: String

    init(_ en: String, _ ur: String) {
        self.en = en
        self.ur = ur
    }

    @MainActor var get: String { RafeeqCore.Settings.shared.language == .urdu ? ur : en }
}

/// One step: a title, an optional Arabic text and its meaning or instruction.
struct PrayerStep: Sendable {
    let title: Bi
    let arabic: String?
    let text: Bi
    let repeatCount: Int?

    init(_ title: Bi, _ arabic: String?, _ text: Bi, repeat count: Int? = nil) {
        self.title = title
        self.arabic = arabic
        self.text = text
        repeatCount = count
    }

    init(_ title: Bi, text: Bi, repeat count: Int? = nil) {
        self.init(title, nil, text, repeat: count)
    }
}

private struct GuideStep {
    let id: String
    let titleEn: String
    let titleUr: String
    let english: String

    init(_ id: String, _ titleEn: String, _ titleUr: String, _ english: String) {
        self.id = id
        self.titleEn = titleEn
        self.titleUr = titleUr
        self.english = english
    }
}

private struct RakatPart {
    let type: String
    let count: Int

    func label(_ urdu: Bool) -> String {
        switch type {
        case "sunnah": urdu ? "سنت" : "Sunnah"
        case "fard": urdu ? "فرض" : "Fard"
        case "nafl": urdu ? "نفل" : "Nafl"
        case "witr": urdu ? "وتر" : "Witr"
        default: type
        }
    }
}

/// The rak'at of each prayer in order.
private func breakdown(_ prayer: NamazPrayer) -> [RakatPart] {
    switch prayer.id {
    case "fajr": [RakatPart(type: "sunnah", count: 2), RakatPart(type: "fard", count: 2)]
    case "duhr": [RakatPart(type: "sunnah", count: 4), RakatPart(type: "fard", count: 4), RakatPart(type: "sunnah", count: 2), RakatPart(type: "nafl", count: 2)]
    case "asr": [RakatPart(type: "sunnah", count: 4), RakatPart(type: "fard", count: 4)]
    case "maghrib": [RakatPart(type: "fard", count: 3), RakatPart(type: "sunnah", count: 2), RakatPart(type: "nafl", count: 2)]
    case "isha": [
        RakatPart(type: "sunnah", count: 4), RakatPart(type: "fard", count: 4), RakatPart(type: "sunnah", count: 2),
        RakatPart(type: "nafl", count: 2), RakatPart(type: "witr", count: 3), RakatPart(type: "nafl", count: 2),
    ]
    default: [prayer.sunnah > 0 ? RakatPart(type: "sunnah", count: prayer.sunnah) : nil, prayer.fard > 0 ? RakatPart(type: "fard", count: prayer.fard) : nil].compactMap { $0 }
    }
}

/// Text in the app's language: Nastaliq in Urdu with its taller lines.
private struct Local: View {
    let text: String
    let size: CGFloat
    let color: Color
    var weight: Weight = .regular
    var urduHeight: CGFloat = 1.5
    var englishHeight: CGFloat = 1.3
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language == .urdu
        // Line height is a multiple of the size, as on Android; SwiftUI adds the extra between lines.
        Txt(text, size, color, weight, family: urdu ? .urdu : .sans, leading: max(0, size * ((urdu ? urduHeight : englishHeight) - (urdu ? 1.45 : 1.2))))
    }
}

/// Rises a little and fades in, a step after the one before; only the first screenful waits.
private struct RiseIn: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var shown = false

    func body(content: Content) -> some View {
        let on = shown || still || index > 8
        content
            .opacity(on ? 1 : 0)
            .offset(y: on ? 0 : 24)
            .onAppear {
                guard !shown else { return }
                withAnimation(.easeOut(duration: 0.32).delay(0.04 * Double(index))) { shown = true }
            }
    }
}

private extension View {
    func riseIn(_ index: Int) -> some View { modifier(RiseIn(index: index)) }
}

/// A list of cards under the app bar, once the namaz data is read.
private struct NamazList<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var store = NamazStore.shared
    @Environment(\.palette) private var p

    var body: some View {
        if store.prayers == nil {
            ProgressView().tint(p.accent).frame(maxWidth: .infinity, maxHeight: .infinity).task { await store.load() }
        } else {
            ScrollView {
                LazyVStack(spacing: 8, content: content)
                    .padding(12)
                    .padding(.bottom, screenBottomPadding)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

// ---------- The tabs ----------

/// The Namaz section: daily prayers, Janaza, Eid ul-Fitr and Eid ul-Adha.
struct NamazScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @State private var page: Int

    init(tab: Int = 0) { _page = State(initialValue: min(max(tab, 0), 3)) }

    var body: some View {
        let urdu = language == .urdu
        VStack(spacing: 0) {
            AppBar(urdu ? "نماز" : "Namaz", onBack: { nav.pop() })
            Tabs(labels: urdu ? ["نماز", "جنازہ", "عید الفطر", "عید الاضحیٰ"] : ["Namaz", "Janaza", "Eid ul-Fitr", "Eid ul-Adha"], selected: page) { i in
                withAnimation { page = i }
            }
            TabView(selection: $page) {
                NamazList { dailyPrayers }.tag(0)
                NamazList { janaza }.tag(1)
                NamazList { eid(adha: false) }.tag(2)
                NamazList { eid(adha: true) }.tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
        .background(p.background)
    }

    @ViewBuilder private var dailyPrayers: some View {
        let urdu = language == .urdu
        LinkCard(
            title: urdu ? "مکمل نماز گائیڈ" : "Complete Namaz Guide",
            subtitle: urdu ? "وضو، اذکار، دعائیں اور نماز کا طریقہ" : "Wudu, recitations, duas and prayer method"
        ) { nav.push(.namazGuide) }
        .riseIn(0)
        let prayers = NamazStore.shared.prayers ?? []
        ForEach(prayers.indices, id: \.self) { i in
            PrayerTile(prayer: prayers[i]).riseIn(i + 1)
        }
    }

    @ViewBuilder private var janaza: some View {
        Note(text: janazaAbout.get).riseIn(0)
        let darood = NamazStore.shared.prayers?.first?.steps.first { $0.id == "darood" }?.arabic
        ForEach(janazaSteps.indices, id: \.self) { i in
            let step = janazaSteps[i]
            StepCard(
                title: "\(localNumber(i + 1))- \(step.title.get)", repeatCount: step.repeatCount,
                arabic: step.arabic ?? (i == 2 ? darood : nil), arabicSize: 26, explanation: step.text.get, arabicFirst: false
            )
            .riseIn(i + 1)
        }
        DuaCard(number: janazaSteps.count + 1).riseIn(janazaSteps.count + 1)
        ForEach(janazaEnd.indices, id: \.self) { i in
            let step = janazaEnd[i]
            let n = janazaSteps.count + 2 + i
            StepCard(title: "\(localNumber(n))- \(step.title.get)", repeatCount: step.repeatCount, arabic: step.arabic, arabicSize: 26, explanation: step.text.get, arabicFirst: false)
                .riseIn(n)
        }
    }

    @ViewBuilder private func eid(adha: Bool) -> some View {
        Note(text: eidAbout.get).riseIn(0)
        let steps = eidSteps(adha)
        ForEach(steps.indices, id: \.self) { i in
            let step = steps[i]
            StepCard(title: "\(localNumber(i + 1))- \(step.title.get)", repeatCount: step.repeatCount, arabic: step.arabic, arabicSize: 26, explanation: step.text.get, arabicFirst: false)
                .riseIn(i + 1)
        }
        Sunnahs(items: eidSunnahs(adha)).riseIn(steps.count + 1)
        StepCard(
            title: adha ? Bi("Takbeer-e-Tashreeq", "تکبیرِ تشریق").get : Bi("Takbeer on the way", "راستے کی تکبیر").get,
            repeatCount: nil, arabic: TASHREEQ, arabicSize: 26,
            explanation: (adha ? tashreeqAdha : tashreeqFitr).get, arabicFirst: false
        )
        .riseIn(steps.count + 2)
    }
}

private let tashreeqAdha = Bi(
    "Said once after every fard prayer, from Fajr on 9 Dhul Hijjah to Asr on 13 Dhul Hijjah: men aloud, women quietly. Allah is the Greatest, Allah is the Greatest; there is no deity but Allah; Allah is the Greatest, Allah is the Greatest, and to Allah belongs all praise.",
    "9 ذوالحجہ کی فجر سے 13 ذوالحجہ کی عصر تک ہر فرض نماز کے بعد ایک بار کہنا: مرد بلند آواز سے، عورتیں آہستہ۔ اللہ سب سے بڑا ہے، اللہ سب سے بڑا ہے، اللہ کے سوا کوئی معبود نہیں، اللہ سب سے بڑا ہے، اللہ سب سے بڑا ہے، اور تمام تعریفیں اللہ ہی کے لیے ہیں۔"
)

private let tashreeqFitr = Bi(
    "Said quietly on the way to the Eid prayer: Allah is the Greatest, Allah is the Greatest; there is no deity but Allah; Allah is the Greatest, Allah is the Greatest, and to Allah belongs all praise.",
    "عید گاہ جاتے ہوئے آہستہ آواز سے کہیں: اللہ سب سے بڑا ہے، اللہ سب سے بڑا ہے، اللہ کے سوا کوئی معبود نہیں، اللہ سب سے بڑا ہے، اللہ سب سے بڑا ہے، اور تمام تعریفیں اللہ ہی کے لیے ہیں۔"
)

/// The complete guide: wudu, then each step of the prayer.
struct NamazGuideScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language == .urdu
        VStack(spacing: 0) {
            AppBar(urdu ? "مکمل نماز گائیڈ" : "Complete Namaz Guide", onBack: { nav.pop() })
            NamazList {
                LinkCard(
                    title: urdu ? "وضو کا طریقہ" : "Wudu Guide",
                    subtitle: urdu ? "نماز سے پہلے وضو کے مراحل" : "Step-by-step ablution before prayer"
                ) { nav.push(.wudu) }
                .riseIn(0)
                let components = Dictionary((NamazStore.shared.prayers?.first?.steps ?? []).map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
                let steps = guideSteps.compactMap { g in components[g.id].map { (g, $0) } }
                ForEach(steps.indices, id: \.self) { i in
                    let (guide, step) = steps[i]
                    StepCard(
                        title: "\(localNumber(i + 1))- \(urdu ? guide.titleUr : guide.titleEn)", repeatCount: step.repeatCount,
                        arabic: step.arabic, arabicSize: 30, explanation: urdu ? (step.urdu ?? "") : guide.english
                    )
                    .riseIn(i + 1)
                }
            }
        }
        .background(p.background)
    }
}

/// The steps of wudu.
struct WuduScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language == .urdu
        VStack(spacing: 0) {
            AppBar(urdu ? "وضو کا طریقہ" : "Wudu Guide", onBack: { nav.pop() })
            NamazList {
                let steps = NamazStore.shared.wudu ?? []
                ForEach(steps.indices, id: \.self) { i in
                    let step = steps[i]
                    StepCard(
                        title: "\(localNumber(step.step))- \(urdu ? step.titleUr : step.titleEn)", repeatCount: step.repeatCount,
                        arabic: step.arabic, arabicSize: 28, explanation: urdu ? step.descriptionUr : step.descriptionEn, arabicFirst: false
                    )
                    .riseIn(i)
                }
            }
        }
        .background(p.background)
    }
}

// ---------- Cards ----------

private struct PrayerTile: View {
    let prayer: NamazPrayer
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language == .urdu
        let parts = breakdown(prayer)
        VStack(alignment: .leading, spacing: 6) {
            Local(text: "\(urdu ? prayer.nameUr : prayer.nameEn) (\(localNumber(parts.reduce(0) { $0 + $1.count })))", size: 15, color: p.title, weight: .bold, urduHeight: 1.45, englishHeight: 1.25)
            HStack(spacing: 5) {
                ForEach(parts.indices, id: \.self) { i in
                    Local(text: "\(localNumber(parts[i].count)) \(parts[i].label(urdu))", size: 13, color: p.subtitle, urduHeight: 1.45, englishHeight: 1.25)
                        .fixedSize()
                    if i != parts.count - 1 {
                        // Points the way the parts are read.
                        Icon(.cupertinoArrowRight, p.subtitle, 12).scaleEffect(x: urdu ? -1 : 1)
                    }
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(p.card)
    }
}

/// A highlighted card that opens another guide.
private struct LinkCard: View {
    let title: String
    let subtitle: String
    let action: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Local(text: title, size: 16, color: p.selectedTitle, weight: .bold, urduHeight: 1.45, englishHeight: 1.25)
                Local(text: subtitle, size: 13, color: p.selectedSubtitle, urduHeight: 1.45, englishHeight: 1.25)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Icon(.cupertinoChevronForward, p.selectedSubtitle, 18).scaleEffect(x: language == .urdu ? -1 : 1)
        }
        .padding(16)
        .card(p.selectedCard)
        .pressable(action)
    }
}

/// A numbered step: its title and how many times, the Arabic and the meaning.
private struct StepCard: View {
    let title: String
    let repeatCount: Int?
    let arabic: String?
    let arabicSize: CGFloat
    let explanation: String
    var arabicFirst = true
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language == .urdu
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 8) {
                Local(text: title, size: 15, color: p.title, weight: .bold, urduHeight: 1.5, englishHeight: 1.25)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let repeatCount, repeatCount > 1 {
                    Txt("\(localNumber(repeatCount))×", 14, p.accent, .bold, family: .sans)
                }
            }
            if arabicFirst {
                arabicText
                explanationText(urdu)
            } else {
                explanationText(urdu)
                arabicText
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(p.card)
    }

    @ViewBuilder private var arabicText: some View {
        if let arabic, !arabic.isEmpty {
            ArabicText(text: arabic, size: arabicSize, color: p.title)
                .padding(.top, arabicFirst ? 12 : 10)
        }
    }

    @ViewBuilder private func explanationText(_ urdu: Bool) -> some View {
        if !explanation.isEmpty {
            Local(text: explanation, size: urdu ? 20 : 17, color: p.subtitle, urduHeight: 1.55, englishHeight: 1.4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 8)
        }
    }
}

/// Arabic, right-aligned in the Quran font, never letter-spaced.
struct ArabicText: View {
    let text: String
    let size: CGFloat
    let color: Color
    var lineHeight: CGFloat = 1.75

    var body: some View {
        Text(verbatim: text)
            .font(AppFont.quran(size))
            .foregroundStyle(color)
            .lineSpacing(size * max(lineHeight - 1.5, 0))
            // In a right-to-left layout, leading is the right-hand edge.
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, .rightToLeft)
    }
}

/// A highlighted note at the top of a tab.
private struct Note: View {
    let text: String
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        Local(text: text, size: language == .urdu ? 17 : 14, color: p.selectedTitle, urduHeight: 1.65, englishHeight: 1.45)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(p.selectedCard)
    }
}

private struct Sunnahs: View {
    let items: [Bi]
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Local(text: Bi("Sunnahs of Eid", "عید کی سنتیں").get, size: 15, color: p.title, weight: .bold, urduHeight: 1.5, englishHeight: 1.25)
            ForEach(items.indices, id: \.self) { i in
                HStack(alignment: .top, spacing: 8) {
                    Txt("•", 16, p.accent, .bold)
                    Local(text: items[i].get, size: language == .urdu ? 18 : 15, color: p.subtitle, urduHeight: 1.55, englishHeight: 1.4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(p.card)
    }
}

/// Who the Janaza prayer is for; adult men and women share one dua.
private enum Deceased: Int, CaseIterable {
    case man, woman, boy, girl

    var label: Bi {
        switch self {
        case .man: Bi("Man", "مرد")
        case .woman: Bi("Woman", "عورت")
        case .boy: Bi("Boy", "لڑکا")
        case .girl: Bi("Girl", "لڑکی")
        }
    }
}

/// The third takbeer's dua, with a switch for who the prayer is for.
private struct DuaCard: View {
    let number: Int
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @State private var who = Deceased.man

    var body: some View {
        let urdu = language == .urdu
        // Man and woman share the dua, so it stays put between them.
        let shown: Deceased = who == .woman ? .man : who
        let (arabic, meaning, note): (String, Bi, Bi) = switch shown {
        case .boy: (DUA_BOY, boyMeaning, childNote)
        case .girl: (DUA_GIRL, girlMeaning, childNote)
        default: (DUA_ADULT, adultMeaning, adultNote)
        }
        VStack(alignment: .leading, spacing: 0) {
            Local(text: "\(localNumber(number))- \(Bi("3rd takbeer, then the dua for the deceased", "تیسری تکبیر، پھر میت کے لیے دعا").get)", size: 15, color: p.title, weight: .bold, urduHeight: 1.5, englishHeight: 1.25)
            Spacer().frame(height: 6)
            Local(text: Bi("Say Allahu Akbar without raising the hands, then read the dua:", "ہاتھ اٹھائے بغیر اللہ اکبر کہیں، پھر یہ دعا پڑھیں:").get, size: urdu ? 18 : 15, color: p.subtitle, urduHeight: 1.55, englishHeight: 1.4)
            Spacer().frame(height: 12)
            HStack(spacing: 4) {
                ForEach(Deceased.allCases, id: \.self) { d in
                    let on = d == who
                    Local(text: d.label.get, size: 14, color: on ? p.checkForeground : p.title, weight: .semibold, urduHeight: 1.4, englishHeight: 1.2)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(on ? p.accent : p.background, in: Capsule())
                        .pressable(scale: 0.95) { withAnimation(.easeInOut(duration: 0.22)) { who = d } }
                }
            }
            .padding(4)
            .background(p.background, in: Capsule())
            VStack(alignment: .leading, spacing: 10) {
                ArabicText(text: arabic, size: 26, color: p.title, lineHeight: 1.9)
                Local(text: meaning.get, size: urdu ? 19 : 16, color: p.subtitle, urduHeight: 1.6, englishHeight: 1.45)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Local(text: note.get, size: 13, color: p.accent, weight: .semibold, urduHeight: 1.5, englishHeight: 1.3)
            }
            .padding(.top, 14)
            .id(shown)
            .transition(.asymmetric(insertion: .offset(y: 20).combined(with: .opacity), removal: .opacity))
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(p.card)
    }
}

// ---------- The words ----------

private let TAKBEER = "اللّٰهُ أَكْبَرُ"

private let SANA_JANAZA = "سُبْحَانَكَ اللّٰهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالٰى جَدُّكَ وَجَلَّ ثَنَاؤُكَ وَلَا إِلٰهَ غَيْرُكَ"

private let SANA = "سُبْحَانَكَ اللّٰهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالٰى جَدُّكَ وَلَا إِلٰهَ غَيْرُكَ"

private let SALAM = "السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللّٰهِ"

private let TASHREEQ = "اللّٰهُ أَكْبَرُ اللّٰهُ أَكْبَرُ لَا إِلٰهَ إِلَّا اللّٰهُ وَاللّٰهُ أَكْبَرُ اللّٰهُ أَكْبَرُ وَلِلّٰهِ الْحَمْدُ"

private let janazaAbout = Bi(
    "Namaz-e-Janaza is Fard-e-Kifayah: if some Muslims offer it, the rest are freed of it. It is prayed standing, with four takbeers, without ruku or sajdah, and without Azan or Iqamah. The hands are raised only at the first takbeer.",
    "نمازِ جنازہ فرضِ کفایہ ہے: کچھ مسلمان ادا کر لیں تو باقی سب سے ذمہ داری ختم ہو جاتی ہے۔ یہ کھڑے ہو کر چار تکبیروں کے ساتھ پڑھی جاتی ہے، اس میں رکوع، سجدہ، اذان اور اقامت نہیں۔ ہاتھ صرف پہلی تکبیر پر اٹھائے جاتے ہیں۔",
)

private let janazaSteps = [
    PrayerStep(
        Bi("Niyyat (intention)", "نیت"),
        text: Bi(
            "Intend in the heart: \"I am offering the Janaza prayer with four takbeers, for Allah, as a dua for this deceased, behind this imam, facing the Qibla.\"",
            "دل میں نیت کریں: \"میں نمازِ جنازہ ادا کرتا ہوں چار تکبیروں کے ساتھ، واسطے اللہ تعالیٰ کے، دعا اس میت کے لیے، پیچھے اس امام کے، منہ کعبہ شریف کی طرف۔\"",
        ),
    ),
    PrayerStep(
        Bi("1st takbeer, then Sana", "پہلی تکبیر، پھر ثناء"),
        SANA_JANAZA,
        Bi(
            "Raise the hands to the ears, say Allahu Akbar and fold them. Then read Sana: Glory and praise be to You, O Allah. Blessed is Your name, exalted is Your majesty, sublime is Your praise, and there is no deity besides You.",
            "کانوں تک ہاتھ اٹھا کر اللہ اکبر کہیں اور ہاتھ باندھ لیں۔ پھر ثناء پڑھیں: اے اللہ! تو پاک ہے اور تیری ہی تعریف ہے، تیرا نام بابرکت ہے، تیری شان بلند ہے، تیری ثنا بڑی ہے، اور تیرے سوا کوئی معبود نہیں۔",
        ),
    ),
    // The Durood comes from the daily prayer's own step (namaz_prayers.json).
    PrayerStep(
        Bi("2nd takbeer, then Durood Ibrahimi", "دوسری تکبیر، پھر درودِ ابراہیمی"),
        nil,
        Bi(
            "Say Allahu Akbar without raising the hands, then read the Durood Ibrahimi, the same as in the daily prayer.",
            "ہاتھ اٹھائے بغیر اللہ اکبر کہیں، پھر وہی درودِ ابراہیمی پڑھیں جو نماز میں پڑھتے ہیں۔",
        ),
    ),
]

private let janazaEnd = [
    PrayerStep(
        Bi("4th takbeer, then Salam", "چوتھی تکبیر، پھر سلام"),
        SALAM,
        Bi(
            "Say Allahu Akbar, then turn the face to the right and to the left, saying Assalamu alaikum wa rahmatullah each time. The prayer is complete.",
            "اللہ اکبر کہیں، پھر دائیں اور بائیں جانب منہ پھیرتے ہوئے ہر بار السلام علیکم ورحمۃ اللہ کہیں۔ نماز مکمل ہو گئی۔",
        ),
    ),
]

private let DUA_ADULT = "اللّٰهُمَّ اغْفِرْ لِحَيِّنَا وَمَيِّتِنَا وَشَاهِدِنَا وَغَائِبِنَا وَصَغِيرِنَا وَكَبِيرِنَا وَذَكَرِنَا وَأُنْثَانَا، اللّٰهُمَّ مَنْ أَحْيَيْتَهُ مِنَّا فَأَحْيِهِ عَلَى الْإِسْلَامِ، وَمَنْ تَوَفَّيْتَهُ مِنَّا فَتَوَفَّهُ عَلَى الْإِيمَانِ"

private let DUA_BOY = "اللّٰهُمَّ اجْعَلْهُ لَنَا فَرَطًا وَاجْعَلْهُ لَنَا أَجْرًا وَذُخْرًا وَاجْعَلْهُ لَنَا شَافِعًا وَمُشَفَّعًا"

private let DUA_GIRL = "اللّٰهُمَّ اجْعَلْهَا لَنَا فَرَطًا وَاجْعَلْهَا لَنَا أَجْرًا وَذُخْرًا وَاجْعَلْهَا لَنَا شَافِعَةً وَمُشَفَّعَةً"

private let adultMeaning = Bi(
    "O Allah, forgive our living and our dead, those present and those absent, our young and our old, our men and our women. O Allah, whoever of us You keep alive, keep alive upon Islam, and whoever of us You take, take upon faith.",
    "اے اللہ! ہمارے زندوں اور مُردوں کو، حاضر اور غائب کو، چھوٹوں اور بڑوں کو، مردوں اور عورتوں کو بخش دے۔ اے اللہ! ہم میں سے جسے تو زندہ رکھے اسے اسلام پر زندہ رکھ، اور جسے موت دے اسے ایمان پر موت دے۔",
)

private let adultNote = Bi(
    "For an adult, man or woman, the same dua is read.",
    "بالغ مرد اور بالغ عورت دونوں کے لیے یہی دعا پڑھی جاتی ہے۔",
)

private let boyMeaning = Bi(
    "O Allah, make him a forerunner for us, make him a reward and a treasure for us, and make him one who intercedes for us and whose intercession is accepted.",
    "اے اللہ! اس بچے کو ہمارے لیے آگے جا کر سامان کرنے والا بنا، اسے ہمارے لیے اجر اور ذخیرہ بنا، اور اسے ہماری سفارش کرنے والا اور مقبول سفارش والا بنا۔",
)

private let girlMeaning = Bi(
    "O Allah, make her a forerunner for us, make her a reward and a treasure for us, and make her one who intercedes for us and whose intercession is accepted.",
    "اے اللہ! اس بچی کو ہمارے لیے آگے جا کر سامان کرنے والی بنا، اسے ہمارے لیے اجر اور ذخیرہ بنا، اور اسے ہماری سفارش کرنے والی اور مقبول سفارش والی بنا۔",
)

private let childNote = Bi(
    "For a child who had not reached puberty.",
    "نابالغ بچے کے لیے۔",
)

private let eidAbout = Bi(
    "The Eid prayer is two rak'at, Wajib, prayed in congregation with six extra takbeers: three in the first rak'ah and three in the second. There is no Azan or Iqamah. Its time is from about 20 minutes after sunrise until just before Zawal, and the khutbah comes after the prayer.",
    "عید کی نماز دو رکعت واجب ہے، جو جماعت کے ساتھ چھ زائد تکبیروں کے ساتھ پڑھی جاتی ہے: تین پہلی رکعت میں اور تین دوسری میں۔ اس کے لیے اذان اور اقامت نہیں۔ اس کا وقت طلوعِ آفتاب کے تقریباً بیس منٹ بعد سے زوال سے پہلے تک ہے، اور خطبہ نماز کے بعد ہوتا ہے۔",
)

private func eidSteps(_ adha: Bool) -> [PrayerStep] { [
    PrayerStep(
        Bi("Niyyat (intention)", "نیت"),
        text: adha ? Bi(
            "Intend in the heart: \"I am offering two rak'at Wajib of Eid ul-Adha with six extra takbeers, for Allah, behind this imam, facing the Qibla.\"",
            "دل میں نیت کریں: \"میں دو رکعت نمازِ عید الاضحیٰ واجب، چھ زائد تکبیروں کے ساتھ، واسطے اللہ تعالیٰ کے، پیچھے اس امام کے، منہ کعبہ شریف کی طرف ادا کرتا ہوں۔\"",
        ) : Bi(
            "Intend in the heart: \"I am offering two rak'at Wajib of Eid ul-Fitr with six extra takbeers, for Allah, behind this imam, facing the Qibla.\"",
            "دل میں نیت کریں: \"میں دو رکعت نمازِ عید الفطر واجب، چھ زائد تکبیروں کے ساتھ، واسطے اللہ تعالیٰ کے، پیچھے اس امام کے، منہ کعبہ شریف کی طرف ادا کرتا ہوں۔\"",
        ),
    ),
    PrayerStep(
        Bi("Takbeer-e-Tahreema, then Sana", "تکبیرِ تحریمہ، پھر ثناء"),
        SANA,
        Bi("Raise the hands to the ears, say Allahu Akbar, fold them and read Sana.", "کانوں تک ہاتھ اٹھا کر اللہ اکبر کہیں، ہاتھ باندھیں اور ثناء پڑھیں۔"),
    ),
    PrayerStep(
        Bi("Three extra takbeers", "تین زائد تکبیریں"),
        TAKBEER,
        Bi(
            "With the imam, say Allahu Akbar three times, raising the hands to the ears each time. After the first and second, let the hands hang at the sides; after the third, fold them.",
            "امام کے ساتھ تین بار اللہ اکبر کہیں اور ہر بار کانوں تک ہاتھ اٹھائیں۔ پہلی اور دوسری کے بعد ہاتھ چھوڑ دیں، تیسری کے بعد باندھ لیں۔",
        ),
        repeat: 3,
    ),
    PrayerStep(
        Bi("First rak'ah", "پہلی رکعت"),
        text: Bi(
            "Listen quietly as the imam recites Al-Fatiha and a surah, then do ruku and both sajdahs as in any prayer.",
            "امام سورۃ الفاتحہ اور کوئی سورت پڑھے گا، خاموشی سے سنیں، پھر عام نماز کی طرح رکوع اور دونوں سجدے کریں۔",
        ),
    ),
    PrayerStep(
        Bi("Second rak'ah: recitation, then three extra takbeers", "دوسری رکعت: قراءت، پھر تین زائد تکبیریں"),
        TAKBEER,
        Bi(
            "After the imam's recitation, say Allahu Akbar three times, raising the hands each time and letting them hang. At the fourth Allahu Akbar, go into ruku without raising the hands.",
            "امام کی قراءت کے بعد تین بار اللہ اکبر کہیں، ہر بار ہاتھ اٹھا کر چھوڑ دیں۔ چوتھی بار اللہ اکبر کہہ کر ہاتھ اٹھائے بغیر رکوع میں چلے جائیں۔",
        ),
        repeat: 3,
    ),
    PrayerStep(
        Bi("Complete the prayer", "نماز مکمل کریں"),
        SALAM,
        Bi(
            "Do both sajdahs, sit for Tashahhud, Durood and dua, and finish with salam to the right and to the left, as in any prayer.",
            "دونوں سجدے کریں، تشہد، درود اور دعا کے لیے بیٹھیں، اور عام نماز کی طرح دائیں اور بائیں سلام پھیر کر نماز مکمل کریں۔",
        ),
    ),
    PrayerStep(
        Bi("Khutbah", "خطبہ"),
        text: Bi(
            "After the prayer the imam gives the khutbah. Stay and listen to it in silence.",
            "نماز کے بعد امام خطبہ دیتا ہے۔ بیٹھے رہیں اور خاموشی سے سنیں۔",
        ),
    ),
]
}

private func eidSunnahs(_ adha: Bool) -> [Bi] { [
    Bi("Take a bath (ghusl) and use miswak", "غسل کرنا اور مسواک کرنا"),
    Bi("Wear your best clean clothes and use perfume", "اپنے بہترین صاف کپڑے پہننا اور خوشبو لگانا"),
    adha ? Bi("Eat nothing before the prayer; eat first from your qurbani", "نماز سے پہلے کچھ نہ کھانا، پہلے قربانی کا گوشت کھانا")
    : Bi("Eat something sweet, such as an odd number of dates, before leaving", "نماز کے لیے جانے سے پہلے کوئی میٹھی چیز، جیسے طاق کھجوریں، کھانا"),
    adha ? Bi("Say the takbeer aloud on the way to the prayer", "عید گاہ جاتے ہوئے بلند آواز سے تکبیر کہنا")
    : Bi("Pay Sadaqat-ul-Fitr before the prayer", "نماز سے پہلے صدقۂ فطر ادا کرنا"),
    adha ? Bi("Offer the qurbani after the Eid prayer", "عید کی نماز کے بعد قربانی کرنا")
    : Bi("Say the takbeer quietly on the way to the prayer", "عید گاہ جاتے ہوئے آہستہ آواز سے تکبیر کہنا"),
    Bi("Go early, and come back by a different way", "جلدی جانا اور واپسی پر دوسرا راستہ اختیار کرنا"),
]
}

private let FATIHA_EN = "All praise belongs to Allah, Lord of all worlds, the Most Compassionate, the Most Merciful, Master of the Day of Judgment. You alone we worship and You alone we ask for help. Guide us to the straight path, the path of those You have blessed, not those who earned anger nor those who went astray."

private let IKHLAS_EN = "Say: He is Allah, the One. Allah, the Eternal Refuge. He neither begets nor is born, and none is comparable to Him."

private let guideSteps = [
    GuideStep("takbeer", "Takbeer", "تکبیر", "Allah is the Greatest."),
    GuideStep("thana", "Sana", "ثناء", "Glory and praise are Yours, O Allah. Blessed is Your name, exalted is Your majesty, and there is no deity besides You."),
    GuideStep("tauz", "Ta'awwuz", "تعوذ", "I seek refuge in Allah from Satan, the rejected."),
    GuideStep("tasmiah", "Tasmiah", "تسمیہ", "In the name of Allah, the Most Compassionate, the Most Merciful."),
    GuideStep("fatiha", "Al-Fatiha", "الفاتحہ", FATIHA_EN),
    GuideStep("ameen", "Aameen", "آمین", "O Allah, accept this prayer."),
    GuideStep("surah_ikhlas", "Al-Ikhlas", "الاخلاص", IKHLAS_EN),
    GuideStep("ruku", "Ruku", "رکوع", "Glory be to my Lord, the Magnificent."),
    GuideStep("qiyam_ruku", "Standing From Ruku", "رکوع سے قیام", "Allah hears the one who praises Him."),
    GuideStep("response_qiyam", "Response", "جواب", "Our Lord, all praise belongs to You."),
    GuideStep("sajdah_1", "First Sajdah", "پہلا سجدہ", "Glory be to my Lord, the Most High."),
    GuideStep("jalsa_1", "Jalsa", "جلسہ", "Allah is the Greatest."),
    GuideStep("sajdah_2", "Second Sajdah", "دوسرا سجدہ", "Glory be to my Lord, the Most High."),
    GuideStep("second_rakat", "Second Raka - Standing", "دوسری رکعت کے لیے قیام", "Allah is the Greatest."),
    GuideStep("fatiha_2", "Al-Fatiha", "الفاتحہ", FATIHA_EN),
    GuideStep("surah_ikhlas", "Al-Ikhlas", "الاخلاص", IKHLAS_EN),
    GuideStep("ruku_2", "Ruku", "رکوع", "Glory be to my Lord, the Magnificent."),
    GuideStep("qiyam_ruku_2", "Standing From Ruku", "رکوع سے قیام", "Allah hears the one who praises Him."),
    GuideStep("response_qiyam_2", "Response", "جواب", "Our Lord, all praise belongs to You."),
    GuideStep("sajdah_1_2", "First Sajdah", "پہلا سجدہ", "Glory be to my Lord, the Most High."),
    GuideStep("jalsa_2", "Jalsa", "جلسہ", "Allah is the Greatest."),
    GuideStep("sajdah_2_2", "Second Sajdah", "دوسرا سجدہ", "Glory be to my Lord, the Most High."),
    GuideStep(
        "tashahhud", "Tashahhud", "تشہد",
        "All greetings, prayers, and pure words belong to Allah. Peace, mercy, and blessings of Allah be upon you, O Prophet. Peace be upon us and upon the righteous servants of Allah. I testify that there is no deity but Allah, and Muhammad ﷺ is His servant and messenger.",
    ),
    GuideStep(
        "darood", "Darood Sharif", "درود شریف",
        "O Allah, send mercy and blessings upon Muhammad ﷺ and the family of Muhammad ﷺ as You sent mercy and blessings upon Ibrahim and the family of Ibrahim. Surely You are Praiseworthy and Glorious.",
    ),
    GuideStep(
        "dua", "Dua", "دعا",
        "O Allah, I seek refuge in You from the punishment of Hell, the punishment of the grave, the trials of life and death, and the evil trial of the Dajjal.",
    ),
    GuideStep("salam_right", "Salam - Turn Right", "سلام - دائیں جانب", "Peace and the mercy of Allah be upon you."),
    GuideStep("salam_left", "Salam - Turn Left", "سلام - بائیں جانب", "Peace and the mercy of Allah be upon you."),
]

