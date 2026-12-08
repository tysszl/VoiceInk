// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "OfflineFormatting",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "OfflineFormatting", targets: ["OfflineFormatting"]),
    ],
    targets: [
        .target(name: "OfflineFormatting"),
        .testTarget(name: "OfflineFormattingTests", dependencies: ["OfflineFormatting"]),
    ]
)
