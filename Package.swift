// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GrokUsage",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(
            name: "GrokUsage",
            path: "Sources/GrokUsage"
        )
    ]
)
