// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Momentum",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "MomentumCore", targets: ["MomentumCore"]),
        .executable(name: "MomentumApp", targets: ["MomentumApp"])
    ],
    targets: [
        .target(
            name: "MomentumCore",
            dependencies: []
        ),
        .executableTarget(
            name: "MomentumApp",
            dependencies: ["MomentumCore"],
            resources: []
        ),
        .testTarget(
            name: "MomentumCoreTests",
            dependencies: ["MomentumCore"]
        )
    ]
)
