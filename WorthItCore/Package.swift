// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "WorthItCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "WorthItCore", targets: ["WorthItCore"])
    ],
    targets: [
        .target(name: "WorthItCore"),
        .testTarget(name: "WorthItCoreTests", dependencies: ["WorthItCore"])
    ]
)
