// swift-tools-version: 6.0
import PackageDescription

// The app's logic, with no UI: prayer times, Hijri, the Quran text, search,
// the names and settings. Its tests run on the Mac with `swift test`.
let package = Package(
    name: "RafeeqCore",
    platforms: [.iOS(.v17), .macOS(.v14), .watchOS(.v10)],
    products: [.library(name: "RafeeqCore", targets: ["RafeeqCore"])],
    targets: [
        .target(name: "RafeeqCore"),
        .testTarget(name: "RafeeqCoreTests", dependencies: ["RafeeqCore"]),
    ]
)
