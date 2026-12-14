// swift-tools-version: 6.0
import PackageDescription

// Swift 6 language mode (the default for tools 6.0), so strict concurrency checking is on.
let package = Package(
    name: "WorthCore",
    platforms: [
        .iOS("26.0"),
        .macOS(.v15),
    ],
    products: [
        .library(name: "WorthCore", targets: ["WorthCore"]),
    ],
    targets: [
        .target(name: "WorthCore"),
        .testTarget(name: "WorthCoreTests", dependencies: ["WorthCore"]),
    ]
)
