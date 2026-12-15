// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DSP",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "DSP", targets: ["DSP"])],
    targets: [
        .target(name: "DSP"),
        .testTarget(name: "DSPTests", dependencies: ["DSP"]),
    ]
)
