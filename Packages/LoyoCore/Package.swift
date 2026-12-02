// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LoyoCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "LoyoCore", targets: ["LoyoCore"]),
    ],
    targets: [
        .target(name: "LoyoCore"),
        .testTarget(name: "LoyoCoreTests", dependencies: ["LoyoCore"]),
    ]
)
