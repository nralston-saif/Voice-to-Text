// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "VoiceToText",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "VoiceToText", targets: ["VoiceToText"])
    ],
    dependencies: [
        .package(url: "https://github.com/argmaxinc/WhisperKit.git", from: "0.9.0")
    ],
    targets: [
        .executableTarget(
            name: "VoiceToText",
            dependencies: [
                .product(name: "WhisperKit", package: "WhisperKit")
            ],
            path: "Sources/VoiceToText",
            resources: [
                .copy("Resources")
            ]
        )
    ]
)
