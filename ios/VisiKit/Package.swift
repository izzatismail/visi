// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "VisiKit",
    // macOS is here only so that `swift test` runs the domain tests without a simulator.
    platforms: [.iOS("26.0"), .macOS("15.0")],
    products: [
        .library(name: "VisiDomain", targets: ["VisiDomain"])
    ],
    targets: [
        .target(name: "VisiDomain"),
        .testTarget(name: "VisiDomainTests", dependencies: ["VisiDomain"]),
    ],
    swiftLanguageModes: [.v6]
)
