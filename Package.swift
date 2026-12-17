// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "OnboxTelemetry",
    platforms: [.macOS(.v26)],
    products: [.library(name: "OnboxCore", targets: ["OnboxCore"])],
    targets: [
        .target(name: "OnboxCore"),
        .testTarget(name: "OnboxCoreTests", dependencies: ["OnboxCore"])
    ]
)
