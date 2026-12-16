/// Seconds as "1h 24m" or "12m", in the app's language and digits.
@MainActor func durationText(_ seconds: Int) -> String {
    let minutes = seconds / 60
    let hours = minutes / 60
    if hours > 0 { return tr("durationHM", localNumber(hours), localNumber(minutes % 60)) }
    return tr("durationM", localNumber(minutes))
}
