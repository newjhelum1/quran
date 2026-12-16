import RafeeqCore

func soundTitle(_ urdu: Bool) -> String { urdu ? "آواز" : "Sound" }
func timingTitle(_ urdu: Bool) -> String { urdu ? "اطلاع کا وقت" : "Notification Time" }
func timingLabel(_ timing: NotificationTiming, _ urdu: Bool) -> String {
    if timing.minutesEarlier == 0 { return urdu ? "وقت پر" : "On time" }
    return "\(timing.minutesEarlier) \(urdu ? "منٹ پہلے" : "minutes earlier")"
}
