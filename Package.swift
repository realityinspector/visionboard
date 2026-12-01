// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Visionboard",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "VisionboardKit", targets: ["VisionboardKit"])
    ],
    targets: [
        .target(name: "VisionboardKit"),
        .executableTarget(name: "Visionboard", dependencies: ["VisionboardKit"]),
        .testTarget(name: "VisionboardTests", dependencies: ["VisionboardKit"])
    ]
)
