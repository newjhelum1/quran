/// The first run's steps, in order.
enum OnboardingStep: Int, CaseIterable, Identifiable {
    case welcome, language, notifications, location, theme

    var id: Int { rawValue }

    /// The step's symbol, large above its title; the welcome shows the app icon instead.
    var symbol: String {
        switch self {
        case .welcome: "sparkles"
        case .language: "globe"
        case .notifications: "bell.badge.fill"
        case .location: "location.circle.fill"
        case .theme: "circle.lefthalf.filled"
        }
    }
}
