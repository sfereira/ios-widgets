// swift-tools-version:5.9
// Only for `swift test`. The app itself is Offset.xcodeproj.
import PackageDescription

let package = Package(
    name: "OffsetCore",
    platforms: [.macOS(.v14), .iOS(.v17)],
    targets: [
        .target(name: "OffsetCore", path: "Shared/Core"),
        .testTarget(name: "OffsetCoreTests", dependencies: ["OffsetCore"], path: "Tests/CoreTests"),
    ]
)
