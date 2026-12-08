import SwiftUI

/// A turning arc whose length breathes, as the Android app's Spinner.
struct Spinner: View {
    let color: Color
    var size: CGFloat = 20
    var stroke: CGFloat = 2

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let angle = (t.truncatingRemainder(dividingBy: 1)) * 360
            // 30° to 270° and back every 1.4 s, eased.
            let phase = (t / 0.7).truncatingRemainder(dividingBy: 2)
            let x = phase < 1 ? phase : 2 - phase
            let eased = 1 - pow(1 - x, 3)
            let sweep = 30 + 240 * eased
            Circle()
                .trim(from: 0, to: sweep / 360)
                .stroke(color, style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                .rotationEffect(.degrees(angle))
                .padding(stroke / 2)
        }
        .frame(width: size, height: size)
    }
}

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
