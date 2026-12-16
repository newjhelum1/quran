/// Resumes a continuation once, whichever of several racers gets there first.
@MainActor
final class Once<T: Sendable> {
    private var continuation: CheckedContinuation<T, Never>?

    init(_ continuation: CheckedContinuation<T, Never>) { self.continuation = continuation }

    func resume(_ value: T) {
        continuation?.resume(returning: value)
        continuation = nil
    }
}
