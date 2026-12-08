import Foundation

/// The repository's files the tests read: the Android app's assets and the Dart reference data.
enum Paths {
    static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
    static let assets = root.appendingPathComponent("android/app/src/main/assets")
    static let raw = root.appendingPathComponent("android/app/src/main/res/raw")
    static let reference = root.appendingPathComponent("android/app/src/test/resources")

    static func json(_ url: URL) throws -> Any { try JSONSerialization.jsonObject(with: Data(contentsOf: url)) }
}
