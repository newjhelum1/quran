import SwiftUI

/// A short message shown over the bottom of the app.
@MainActor @Observable
final class Toast {
    static let shared = Toast()
    private(set) var message: String?
    private(set) var id = 0

    static func show(_ text: String) {
        shared.message = text
        shared.id += 1
    }

    func clear() { message = nil }
}

struct ToastHost: View {
    @State private var toast = Toast.shared
    @Environment(\.palette) private var p

    var body: some View {
        VStack {
            Spacer()
            if let text = toast.message {
                Txt(text, 14, p.background, .medium, align: .center)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(p.title, in: Capsule())
                    .padding(.horizontal, 24)
                    .padding(.bottom, 96)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .id(toast.id)
            }
        }
        .animation(Motion.easeOut(0.26), value: toast.message)
        .allowsHitTesting(false)
        .task(id: toast.id) {
            guard toast.message != nil else { return }
            try? await Task.sleep(for: .seconds(2.2))
            if !Task.isCancelled { toast.clear() }
        }
    }
}
