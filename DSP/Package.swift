// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DSP",
    products: [.library(name: "DSP", targets: ["DSP"])],
    targets: [
        .target(name: "DSP"),
        .testTarget(name: "DSPTests", dependencies: ["DSP"]),
    ]
)
