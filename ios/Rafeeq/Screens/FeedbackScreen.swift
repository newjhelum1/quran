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
/// cannot be changed; Send opens Mail or Gmail with it all ready for support@teamsazen.com.
struct FeedbackScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @Environment(\.openURL) private var openURL
    @State private var kind = FeedbackKind.ayah
    @State private var message = ""
    @State private var choosing = false
    @State private var composing = false
    @FocusState private var typing: Bool

    private var ready: Bool { !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            AppBar(tr("feedback"), onBack: { nav.pop() })
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    SectionTitle(tr("feedbackAbout"))
                    Spacer().frame(height: 10)
                    Menu {
                        Picker(selection: $kind) {
                            ForEach(FeedbackKind.allCases) { Text(tr($0.labelKey)).tag($0) }
                        } label: { EmptyView() }
                    } label: {
                        HStack(spacing: 12) {
                            Txt(tr(kind.labelKey), 15, p.title, .semibold, lines: 1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Icon(.arrowDown, p.subtitle, 22)
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 52)
                        .background(p.card, in: RoundedRectangle(cornerRadius: 12))
                    }

                    Spacer().frame(height: 22)
                    SectionTitle(tr("feedbackMessage"))
                    Spacer().frame(height: 10)
                    ZStack(alignment: .topLeading) {
                        if message.isEmpty {
                            Txt(tr("feedbackPlaceholder"), 15, p.subtitle.opacity(0.7))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 14)
                                .allowsHitTesting(false)
                        }
                        TextEditor(text: $message)
                            .focused($typing)
                            .font(.system(size: 15))
                            .foregroundStyle(p.title)
                            .scrollContentBackground(.hidden)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                    }
                    .frame(minHeight: 150)
                    .background(p.card, in: RoundedRectangle(cornerRadius: 12))

                    Spacer().frame(height: 22)
                    SectionTitle(tr("feedbackDevice"))
                    Spacer().frame(height: 10)
                    VStack(spacing: 0) {
                        DetailRow(label: tr("feedbackAppVersion"), value: DeviceInfo.appVersion)
                        Rectangle().fill(p.divider).frame(height: 1)
                        DetailRow(label: tr("feedbackSystem"), value: UIDevice.current.systemVersion)
                        Rectangle().fill(p.divider).frame(height: 1)
                        DetailRow(label: tr("feedbackDeviceModel"), value: DeviceInfo.model)
                        Rectangle().fill(p.divider).frame(height: 1)
                        DetailRow(label: tr("language"), value: languageLabel(language))
                    }
                    .background(p.card, in: RoundedRectangle(cornerRadius: 12))
                    Spacer().frame(height: 8)
                    Txt(tr("feedbackDeviceNote"), 13, p.subtitle)
                        .padding(.horizontal, 4)
                }
                .padding(.horizontal, 12)
                .padding(.top, 16)
                .padding(.bottom, 24)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            Txt(tr("feedbackSend"), 16, ready ? .white : p.subtitle, .semibold)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(ready ? p.accent : p.card, in: RoundedRectangle(cornerRadius: 14))
                .pressable(scale: 0.97) { if ready { typing = false; choosing = true } }
                .animation(.easeOut(duration: 0.2), value: ready)
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .frame(maxWidth: 760)
        }
        .background(p.background)
        .sheet(isPresented: $choosing) {
            SendWithSheet { app in
                choosing = false
                Task {
                    try? await Task.sleep(for: .milliseconds(350))
                    send(with: app)
                }
            }
        }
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

    private var subject: String { "Rafeeq: \(kind.subject)" }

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
                URLQueryItem(name: "to", value: Links.supportEmail),
                URLQueryItem(name: "subject", value: subject),
                URLQueryItem(name: "body", value: emailBody),
            ]
            if let url = c.url { openURL(url) }
        }
    }
}

/// One line of the phone's details: what it is, and its value.
private struct DetailRow: View {
    let label: String
    let value: String
    @Environment(\.palette) private var p

    var body: some View {
        HStack(spacing: 12) {
            Txt(label, 14, p.subtitle, lines: 1)
            Spacer(minLength: 8)
            Txt(value, 14, p.title, .semibold, lines: 1, tabular: true)
        }
        .padding(.horizontal, 14)
        .frame(height: 46)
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

/// Which app to send with: Mail, Gmail or both, whichever the phone has, each with its own
/// mark so it is plain where the message goes.
private struct SendWithSheet: View {
    let pick: (MailApp) -> Void
    @Environment(\.palette) private var p
    @State private var height: CGFloat = 300

    var body: some View {
        let apps = MailApp.allCases.filter(\.available)
        VStack(alignment: .leading, spacing: 0) {
            Txt(tr("feedbackSendWith"), 20, p.title, .bold)
            Spacer().frame(height: 4)
            Txt(apps.isEmpty ? tr("feedbackNoMailApp", Links.supportEmail) : tr("feedbackSendWithSubtitle", Links.supportEmail), 14, p.subtitle)
            Spacer().frame(height: 18)
            if apps.isEmpty {
                HStack(spacing: 12) {
                    Icon(.mail, p.accent, 22)
                    Txt(Links.supportEmail, 15, p.title, .semibold, lines: 1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 14)
                .frame(height: 56)
                .background(p.card, in: RoundedRectangle(cornerRadius: 14))
                .pressable {
                    UIPasteboard.general.string = Links.supportEmail
                    Toast.show(Links.supportEmail)
                }
            }
            VStack(spacing: 8) {
                ForEach(apps) { app in
                    HStack(spacing: 14) {
                        MailAppMark(app: app)
                        Txt(app == .mail ? "Mail" : "Gmail", 16, p.title, .semibold, lines: 1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Icon(.chevronRight, p.subtitle, 20)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 64)
                    .background(p.card, in: RoundedRectangle(cornerRadius: 14))
                    .pressable { pick(app) }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 28)
        .padding(.bottom, 12)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        .presentationBackground(p.background)
        .blursBehind()
    }
}

/// The app's mark on a tile: Mail's white envelope on blue, Gmail's M in its red on white.
private struct MailAppMark: View {
    let app: MailApp

    var body: some View {
        Group {
            switch app {
            case .mail:
                RoundedRectangle(cornerRadius: 9)
                    .fill(LinearGradient(colors: [Color(hex: 0x1E9BFF), Color(hex: 0x0A6CF0)], startPoint: .top, endPoint: .bottom))
                    .overlay { Icon(.mail, .white, 22) }
            case .gmail:
                RoundedRectangle(cornerRadius: 9)
                    .fill(.white)
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.black.opacity(0.08), lineWidth: 1))
                    .overlay {
                        Image("BrandGmail").renderingMode(.template).resizable().scaledToFit()
                            .foregroundStyle(Color(hex: 0xEA4335))
                            .frame(width: 22, height: 22)
                    }
            }
        }
        .frame(width: 40, height: 40)
    }
}

/// Mail's own compose sheet, filled in.
private struct MailComposer: UIViewControllerRepresentable {
    let subject: String
    let body: String
    let done: (Bool) -> Void

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let vc = MFMailComposeViewController()
        vc.setToRecipients([Links.supportEmail])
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
