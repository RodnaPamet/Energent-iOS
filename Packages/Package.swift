// swift-tools-version: 6.0
import PackageDescription

// One local package for all shared code. The kits share `package` symbols; the
// app sees only what is `public`.
//
// Direction: CoreKit imports no other kit. DesignKit may import CoreKit,
// AuthKit may import both. Swift refuses a cycle, and scripts/guards.py checks
// that nothing here points the wrong way.
//
// DesignKit, AuthKit and CoreKitTesting join in the next steps of sub-phase 1.4.
let package = Package(
    name: "EnergentKits",
    defaultLocalization: "bg",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "CoreKit", targets: ["CoreKit"]),
        .library(name: "TestSeamKit", targets: ["TestSeamKit"]),
    ],
    targets: [
        .target(name: "CoreKit", resources: [.process("Resources")]),
        .target(name: "TestSeamKit", dependencies: ["CoreKit"]),
        .testTarget(name: "CoreKitTests", dependencies: ["CoreKit"]),
        .testTarget(name: "TestSeamKitTests", dependencies: ["TestSeamKit", "CoreKit"]),
    ],
    swiftLanguageModes: [.v6]
)
