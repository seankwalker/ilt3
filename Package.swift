// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "ilt3",
    platforms: [.macOS(.v26)],
    targets: [
        .executableTarget(name: "ilt3"),
        .testTarget(name: "ilt3Tests", dependencies: ["ilt3"]),
    ]
)
