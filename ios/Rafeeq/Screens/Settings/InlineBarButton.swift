/// A button for an inline bar: its name (read out), SF Symbol and action.
struct InlineBarButton {
    let title: String
    let symbol: String
    let action: () -> Void
}
