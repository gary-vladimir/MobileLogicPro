// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Native",
    products: [.library(name: "Native", type: .dynamic, targets: ["Native"])],
    dependencies: [.package(path: "../../DSP")],
    targets: [
        .systemLibrary(name: "CAAudio"),
        .target(name: "Native", dependencies: ["CAAudio", "DSP"]),
    ]
)
