import RafeeqCore
import SwiftUI

/// A page of reading: the app bar and a centred column.
private struct ReadingPage<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p

    var body: some View {
        VStack(spacing: 0) {
            AppBar(title, onBack: { nav.pop() })
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0, content: content)
                    .padding(.horizontal, 12)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
            }
        }
        .background(p.background)
    }
}

/// Text in the app's language font.
private struct Local: View {
    let text: String
    let size: CGFloat
    let color: Color
    var weight: Weight = .regular
    var lineHeight: CGFloat = 1.3
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language == .urdu
        Txt(text, size, color, weight, family: urdu ? .urdu : .sans, leading: urdu ? max(0, size * (lineHeight - 1.45)) : size * (lineHeight - 1.2))
    }
}

/// One earlier release's notes, from releases.json (shared with the Android app).
struct Release: Decodable {
    let title: String
    let notes: [String]

    static let earlier: [Release] = {
        guard let url = Bundle.main.url(forResource: "releases", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([Release].self, from: data)) ?? []
    }()
}

/// What changed in this release, then in the ones before it. The store's mark in the app
/// bar opens Rafeeq in the App Store.
struct VersionScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.openURL) private var openURL

    var body: some View {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let sections = [
            ("versionDetailsFeatures", "release200FeaturesBody"),
            ("versionDetailsDesign", "release200DesignBody"),
            ("versionDetailsEnhancements", "release200EnhancementsBody"),
            ("versionDetailsBugFixes", "release200BugFixesBody"),
        ]
        VStack(spacing: 0) {
            AppBar(title: tr("version"), onBack: { nav.pop() }) {
                Image("BrandAppStore").renderingMode(.template).resizable().scaledToFit()
                    .foregroundStyle(p.title)
                    .frame(width: 22, height: 22)
                    .frame(width: 48, height: 48)
                    .contentShape(Rectangle())
                    .pressable(scale: 0.85) { openURL(URL(string: Links.store)!) }
                    .accessibilityLabel(tr("openInStore"))
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    Local(text: version, size: 24, color: p.title, weight: .bold)
                    Local(text: tr("release200Intro"), size: 15, color: p.subtitle, lineHeight: 1.6).padding(.top, 8)
                    ForEach(sections, id: \.0) { title, body in
                        VStack(alignment: .leading, spacing: 8) {
                            Local(text: tr(title), size: 17, color: p.title, weight: .bold, lineHeight: 1.35)
                            Local(text: tr(body), size: 15, color: p.subtitle, lineHeight: 1.65)
                        }
                        .padding(.top, 24)
                    }
                    if !Release.earlier.isEmpty {
                        Local(text: tr("versionEarlier"), size: 20, color: p.title, weight: .bold)
                            .padding(.top, 36)
                        ForEach(Release.earlier.indices, id: \.self) { i in
                            let release = Release.earlier[i]
                            VStack(alignment: .leading, spacing: 8) {
                                Text(release.title)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(p.title)
                                ForEach(release.notes.indices, id: \.self) { n in
                                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                                        Circle().fill(p.accent).frame(width: 5, height: 5).offset(y: -2)
                                        Text(release.notes[n])
                                            .font(.system(size: 14))
                                            .foregroundStyle(p.subtitle)
                                            .lineSpacing(3)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                }
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(p.card, in: RoundedRectangle(cornerRadius: 12))
                            .padding(.top, i == 0 ? 14 : 8)
                            .environment(\.layoutDirection, .leftToRight)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 12)
                .padding(.bottom, screenBottomPadding)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
        }
        .background(p.background)
    }
}

/// One entry in Licences: a library, font or text and its licence.
struct Licence: Sendable {
    let name: String
    let text: String
}

enum LicenceStore {
    /// licenses.json, the same list as the Android app's, without the parts only Android
    /// uses, and with Firebase's Apple SDK.
    static let all: [Licence] = {
        guard let url = Bundle.main.url(forResource: "licenses", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let json = (try? JSONSerialization.jsonObject(with: data)) as? [[String: String]] else { return [] }
        let androidOnly = ["Android Jetpack", "AndroidX Media3", "desugar_jdk_libs", "Kotlin and kotlinx"]
        var list = json.compactMap { o -> Licence? in
            guard let name = o["package"], let text = o["text"] else { return nil }
            if androidOnly.contains(where: name.hasPrefix) { return nil }
            return Licence(name: name.replacingOccurrences(of: "ported to Kotlin", with: "ported to Swift"), text: text)
        }
        if let apache = list.first(where: { $0.text.contains("Apache License") }) {
            list.append(Licence(name: "Firebase Apple SDK", text: apache.text))
            list.sort { $0.name.lowercased() < $1.name.lowercased() }
        }
        return list
    }()
}

/// What Rafeeq is built on.
struct LicencesScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        ReadingPage(title: tr("licenses")) {
            Local(text: tr("licensesIntro"), size: 15, color: p.subtitle, lineHeight: 1.55).padding(.bottom, 16)
            ForEach(LicenceStore.all.indices, id: \.self) { i in
                let licence = LicenceStore.all[i]
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        // Names are identifiers, so they stay Latin.
                        Txt(licence.name, 15, p.title, .semibold, family: .sans, lines: 1)
                        Local(text: trCount("licensesCount", 1), size: 13, color: p.subtitle)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Icon(.chevronRight, p.subtitle, 24).scaleEffect(x: direction == .rightToLeft ? -1 : 1)
                }
                .padding(12)
                .card(p.card)
                .pressable { nav.push(.licenceDetail(i)) }
                .padding(.bottom, 8)
            }
        }
    }
}

/// One licence in full.
struct LicenceDetailScreen: View {
    let index: Int
    @Environment(\.palette) private var p

    var body: some View {
        let licence = LicenceStore.all[index]
        // Licence texts are hard-wrapped: each paragraph's lines flow together again.
        let paragraphs = licence.text
            .split(separator: /\n\s*\n/)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).replacing(/\s*\n\s*/, with: " ") }
            .filter { !$0.isEmpty }
        ReadingPage(title: licence.name) {
            ForEach(paragraphs.indices, id: \.self) { i in
                Txt(paragraphs[i], 13, p.subtitle, family: .sans, leading: 13 * 0.3)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
                    .padding(.bottom, 10)
                    .environment(\.layoutDirection, .leftToRight)
            }
        }
    }
}
