// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "VisiKit",
    // macOS is here only so that `swift test` runs the package tests without a simulator.
    platforms: [.iOS("26.0"), .macOS("15.0")],
    products: [
        .library(name: "VisiDomain", targets: ["VisiDomain"]),
        .library(name: "VisiDesign", targets: ["VisiDesign"]),
    ],
    targets: [
        .target(name: "VisiDomain"),
        .testTarget(name: "VisiDomainTests", dependencies: ["VisiDomain"]),
        // Resources are links to ../shared, so both apps build from one set of files. The build copies the files.
        .target(name: "VisiDesign", resources: [.copy("Resources/fonts"), .copy("Resources/artwork")]),
        .testTarget(name: "VisiDesignTests", dependencies: ["VisiDesign"]),
    ],
    swiftLanguageModes: [.v6]
)
