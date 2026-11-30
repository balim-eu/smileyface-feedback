// swift-tools-version: 6.0
// The Swift packages of the monorepo, which SwiftPM takes from the root of a git
// repository: each package keeps its sources, resources and tests in its folder.

import PackageDescription

let package = Package(
    name: "smileyface-feedback",
    defaultLocalization: "en",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "SmileyfaceFeedbackMacOS", targets: ["SmileyfaceFeedbackMacOS"])
    ],
    targets: [
        .target(
            name: "SmileyfaceFeedbackMacOS",
            path: "smileyface-feedback-macos/Sources/SmileyfaceFeedbackMacOS",
            resources: [.copy("Resources/Fonts")]
        ),
        .testTarget(
            name: "SmileyfaceFeedbackMacOSTests",
            dependencies: ["SmileyfaceFeedbackMacOS"],
            path: "smileyface-feedback-macos/Tests/SmileyfaceFeedbackMacOSTests"
        ),
    ]
)
