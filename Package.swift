// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "QuickPhrase",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "QuickPhrase",
            targets: ["QuickPhrase"]
        )
    ],
    targets: [
        .executableTarget(
            name: "QuickPhrase"
        ),
        .testTarget(
            name: "QuickPhraseTests",
            dependencies: ["QuickPhrase"]
        )
    ]
)
