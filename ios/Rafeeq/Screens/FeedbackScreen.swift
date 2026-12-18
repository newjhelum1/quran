import MessageUI
import RafeeqCore
import SwiftUI
import UIKit

/// What a message is about; its title is the email's subject.
enum FeedbackKind: String, CaseIterable, Identifiable {
    case ayah, translation, prayer, qibla, bug, feature, other
    var id: String { rawValue }

    var labelKey: String {
        switch self {
        case .ayah: "feedbackTypeAyah"
        case .translation: "feedbackTypeTranslation"
        case .prayer: "feedbackTypePrayer"
        case .qibla: "feedbackTypeQibla"
        case .bug: "feedbackTypeBug"
        case .feature: "feedbackTypeFeature"
        case .other: "feedbackTypeOther"
        }
    }

    /// The subject in English whatever the app's language, so the inbox reads the same.
    var subject: String {
        switch self {
        case .ayah: "Mistake in an ayah"
        case .translation: "Mistake in a translation"
        case .prayer: "Wrong prayer time"
        case .qibla: "Qibla direction"
        case .bug: "Something is not working"
        case .feature: "Feature request"
        case .other: "Feedback"
        }
    }
}

/// The phone and app, sent along so a report can be looked into.
@MainActor
enum DeviceInfo {
    static var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? ""
        let build = info?["CFBundleVersion"] as? String ?? ""
        return build.isEmpty ? version : "\(version) (\(build))"
    }

    static var system: String { "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)" }

    /// The model's name, as "iPhone 15 Pro"; its identifier when it is not in the list.
    static var model: String {
        var info = utsname()
        uname(&info)
        let id = withUnsafeBytes(of: &info.machine) { raw in
            String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
        }
        return names[id] ?? id
    }

    private static let names: [String: String] = [
        "iPhone12,1": "iPhone 11", "iPhone12,3": "iPhone 11 Pro", "iPhone12,5": "iPhone 11 Pro Max", "iPhone12,8": "iPhone SE (2nd generation)",
        "iPhone13,1": "iPhone 12 mini", "iPhone13,2": "iPhone 12", "iPhone13,3": "iPhone 12 Pro", "iPhone13,4": "iPhone 12 Pro Max",
        "iPhone14,4": "iPhone 13 mini", "iPhone14,5": "iPhone 13", "iPhone14,2": "iPhone 13 Pro", "iPhone14,3": "iPhone 13 Pro Max",
        "iPhone14,6": "iPhone SE (3rd generation)", "iPhone14,7": "iPhone 14", "iPhone14,8": "iPhone 14 Plus",
        "iPhone15,2": "iPhone 14 Pro", "iPhone15,3": "iPhone 14 Pro Max", "iPhone15,4": "iPhone 15", "iPhone15,5": "iPhone 15 Plus",
        "iPhone16,1": "iPhone 15 Pro", "iPhone16,2": "iPhone 15 Pro Max", "iPhone17,3": "iPhone 16", "iPhone17,4": "iPhone 16 Plus",
        "iPhone17,1": "iPhone 16 Pro", "iPhone17,2": "iPhone 16 Pro Max", "iPhone17,5": "iPhone 16e",
        "iPhone18,1": "iPhone 17 Pro", "iPhone18,2": "iPhone 17 Pro Max", "iPhone18,3": "iPhone 17", "iPhone18,4": "iPhone Air",
    ]

    /// The details as the email's last lines.
    static func block(language: String) -> String {
        "App version: \(appVersion)\n\(UIDevice.current.systemName) version: \(UIDevice.current.systemVersion)\nDevice: \(model)\nLanguage: \(language)"
    }
}

/// Feedback: a mistake in the content, a wrong time, something broken or a feature to ask
/// for. The person picks what it is about and writes; the phone's details are filled in and
/// cannot be changed; Send opens Mail or Gmail with it all ready for the support address.
struct FeedbackScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.appLanguage) private var language
    @Environment(\.openURL) private var openURL
    @State private var kind = FeedbackKind.ayah
    @State private var message = ""
    @State private var choosing = false
    @State private var copied = 0
    @State private var composing = false
    @FocusState private var typing: Bool

    private var ready: Bool { !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        let apps = MailApp.allCases.filter(\.available)
        List {
            Section {
                Picker(selection: $kind) {
                    ForEach(FeedbackKind.allCases) { Text(tr($0.labelKey)).tag($0) }
                } label: {
                    Text(tr("feedbackAbout")).settingsFont(.body)
                }
                .pickerStyle(.menu)
            }

            Section {
                TextField(tr("feedbackPlaceholder"), text: $message, axis: .vertical)
                    .settingsFont(.body)
                    .lineLimit(6, reservesSpace: true)
                    .focused($typing)
            } header: {
                SettingsSectionHeader(title: tr("feedbackMessage"))
            }

            Section {
                LabeledContent(tr("feedbackAppVersion"), value: DeviceInfo.appVersion)
                LabeledContent(tr("feedbackSystem"), value: UIDevice.current.systemVersion)
                LabeledContent(tr("feedbackDeviceModel"), value: DeviceInfo.model)
                LabeledContent(tr("language"), value: languageLabel(language))
            } header: {
                SettingsSectionHeader(title: tr("feedbackDevice"))
            } footer: {
                Text(tr("feedbackDeviceNote")).settingsFont(.footnote)
            }
            .settingsFont(.body)
        }
        .readableMargins()
        .scrollDismissesKeyboard(.interactively)
        .settingsPageTitle(tr("feedback"))
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(tr("feedbackSend")) {
                    typing = false
                    choosing = true
                }
                .disabled(!ready)
            }
        }
        .confirmationDialog(tr("feedbackSendWith"), isPresented: $choosing, titleVisibility: .visible) {
            ForEach(apps) { app in
                Button(app == .mail ? "Mail" : "Gmail") { send(with: app) }
            }
            if apps.isEmpty {
                Button(tr("copyEmail")) {
                    UIPasteboard.general.string = Links.feedbackEmails.joined(separator: ", ")
                    copied += 1
                    Toast.show(Links.feedbackEmails.joined(separator: ", "))
                }
            }
            Button(tr("cancel"), role: .cancel) {}
        } message: {
            Text(apps.isEmpty ? tr("feedbackNoMailApp", Links.feedbackEmails.joined(separator: ", ")) : tr("feedbackSendWithSubtitle", Links.feedbackEmails.joined(separator: ", ")))
        }
        .haptic(.success, trigger: copied)
        .sheet(isPresented: $composing) {
            MailComposer(subject: subject, body: emailBody) { sent in
                composing = false
                if sent {
                    Toast.show(tr("feedbackThanks"))
                    nav.pop()
                }
            }
            .ignoresSafeArea()
        }
    }

    private var subject: String { "\(Brand.quran ? "Quran" : "Rafeeq"): \(kind.subject)" }

    private var emailBody: String {
        "\(message.trimmingCharacters(in: .whitespacesAndNewlines))\n\n\n— \(DeviceInfo.block(language: language.rtl ? "Urdu" : "English"))\n"
    }

    private func send(with app: MailApp) {
        switch app {
        case .mail:
            composing = true
        case .gmail:
            var c = URLComponents()
            c.scheme = "googlegmail"
            c.host = "co"
            c.queryItems = [
                URLQueryItem(name: "to", value: Links.feedbackEmails.joined(separator: ",")),
                URLQueryItem(name: "subject", value: subject),
                URLQueryItem(name: "body", value: emailBody),
            ]
            if let url = c.url { openURL(url) }
        }
    }
}

/// The mail apps a message can go with.
enum MailApp: CaseIterable, Identifiable {
    case mail, gmail
    var id: Self { self }

    @MainActor var available: Bool {
        switch self {
        case .mail: MFMailComposeViewController.canSendMail()
        case .gmail: UIApplication.shared.canOpenURL(URL(string: "googlegmail://")!)
        }
    }
}

/// Mail's own compose sheet, filled in.
private struct MailComposer: UIViewControllerRepresentable {
    let subject: String
    let body: String
    let done: (Bool) -> Void

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let vc = MFMailComposeViewController()
        vc.setToRecipients(Links.feedbackEmails)
        vc.setSubject(subject)
        vc.setMessageBody(body, isHTML: false)
        vc.mailComposeDelegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ vc: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(done: done) }

    @MainActor
    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let done: (Bool) -> Void
        init(done: @escaping (Bool) -> Void) { self.done = done }

        nonisolated func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
            let sent = result == .sent
            MainActor.assumeIsolated { done(sent) }
        }
    }
}
