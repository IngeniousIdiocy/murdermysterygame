// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PromptTuner",
    platforms: [
        .macOS(.v14)
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "PromptTuner",
            dependencies: [],
            path: "Sources"
        )
    ]
)
