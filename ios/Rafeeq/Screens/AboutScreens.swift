import RafeeqCore
import SwiftUI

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

/// What changed in this release, then in the ones before it. The store's mark in the bar
/// opens the app in the App Store.
struct VersionScreen: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        // The Quran app has its own history: only its version and what it holds, not Rafeeq's releases.
        let earlier = Brand.quran ? [] : Release.earlier
        let sections = Brand.quran ? [] : [
            ("versionDetailsFeatures", "release200FeaturesBody"),
            ("versionDetailsDesign", "release200DesignBody"),
            ("versionDetailsEnhancements", "release200EnhancementsBody"),
            ("versionDetailsBugFixes", "release200BugFixesBody"),
        ]
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(version).font(.title2.bold()).monospacedDigit()
                    Text(tr("release200Intro")).settingsFont(.subheadline).foregroundStyle(Color.secondary)
                }
                .padding(.vertical, 4)
            }
            ForEach(sections, id: \.0) { title, body in
                Section {
                    Text(tr(body)).settingsFont(.subheadline).foregroundStyle(Color.secondary)
                } header: {
                    SettingsSectionHeader(title: tr(title))
                }
            }
            if !earlier.isEmpty {
                ForEach(earlier.indices, id: \.self) { i in
                    let release = earlier[i]
                    Section {
                        ForEach(release.notes.indices, id: \.self) { n in
                            Text(release.notes[n]).font(.subheadline).foregroundStyle(Color.secondary)
                        }
                    } header: {
                        VStack(alignment: .leading, spacing: 4) {
                            if i == 0 {
                                Text(tr("versionEarlier")).settingsFont(.headline).foregroundStyle(Color.primary).padding(.top, 8)
                            }
                            Text(release.title).font(.footnote)
                        }
                    }
                    // The notes are in English.
                    .environment(\.layoutDirection, .leftToRight)
                }
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .settingsPageTitle(tr("version"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { openURL(URL(string: Links.store)!) } label: {
                    Image("BrandAppStore").renderingMode(.template).resizable().scaledToFit()
                        .frame(width: 22, height: 22)
                }
                .accessibilityLabel(tr("openInStore"))
            }
        }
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
        return Brand.quran ? [rafeeq] + list : list
    }()

    /// The Quran app is built from Rafeeq, whose MIT licence asks for its notice in every copy (LICENSE).
    private static let rafeeq = Licence(
        name: "Rafeeq",
        text: "This app is built from Rafeeq.\nhttps://github.com/teamsazen/Rafeeq\n\nMIT License\n\nCopyright (c) 2026 Rafeeq contributors\n\nPermission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the \"Software\"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:\n\nThe above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.\n\nTHE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE."
    )
}

/// What the app is built on: each library, font and text, opening its licence.
struct LicencesScreen: View {
    var body: some View {
        List {
            Section {
                ForEach(LicenceStore.all.indices, id: \.self) { i in
                    NavigationLink(value: Route.licenceDetail(i)) {
                        // Names are identifiers, so they stay Latin.
                        Text(LicenceStore.all[i].name).lineLimit(1)
                    }
                }
            } header: {
                Text(tr("licensesIntro")).settingsFont(.footnote).textCase(nil)
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .settingsPageTitle(tr("licenses"))
    }
}

/// One licence in full.
struct LicenceDetailScreen: View {
    let index: Int

    var body: some View {
        let licence = LicenceStore.all[index]
        // Licence texts are hard-wrapped: each paragraph's lines flow together again.
        let paragraphs = licence.text
            .split(separator: /\n\s*\n/)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).replacing(/\s*\n\s*/, with: " ") }
            .filter { !$0.isEmpty }
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(paragraphs.indices, id: \.self) { i in
                        Text(paragraphs[i]).font(.footnote).foregroundStyle(Color.secondary)
                    }
                }
                .textSelection(.enabled)
                .padding(.vertical, 6)
            }
            .environment(\.layoutDirection, .leftToRight)
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .navigationTitle(licence.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
