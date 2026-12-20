// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MicSlash",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "MicSlash", exclude: ["Resources"]),
        .testTarget(name: "MicSlashTests", dependencies: ["MicSlash"])
    ]
)
