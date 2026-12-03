// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AppCycler",
    platforms: [.macOS("26.0")],
    targets: [
        .executableTarget(
            name: "AppCycler",
            path: "Sources/AppCycler",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
