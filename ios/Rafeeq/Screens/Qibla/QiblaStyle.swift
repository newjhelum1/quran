/// How the Qibla compass is drawn, chosen from the Qibla tab and kept.
enum QiblaStyle: String, CaseIterable, Identifiable {
    /// A large reading in the middle of a ring of directions with no edge, fading away toward
    /// the bottom.
    case halo
    /// A heading tape across the screen under a large reading.
    case horizon

    var id: String { rawValue }

    var labelKey: String {
        switch self {
        case .halo: "qiblaStyleHalo"
        case .horizon: "qiblaStyleHorizon"
        }
    }

    var symbol: String {
        switch self {
        case .halo: "circle.dotted"
        case .horizon: "ruler"
        }
    }

    static let storageKey = "qibla.style"
}
