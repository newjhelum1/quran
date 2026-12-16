import Observation

/// Whether the Qibla tab's guide (calibrating the compass, finding the Qibla) is open: from
/// the info button there, or from search.
@MainActor @Observable
final class QiblaGuide {
    static let shared = QiblaGuide()
    var visible = false
}
