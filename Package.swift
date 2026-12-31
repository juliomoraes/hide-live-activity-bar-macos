// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "HideLiveActivityBar",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .executable(name: "HideLiveActivityBar", targets: ["HideLiveActivityBar"]),
        .library(name: "HideLiveActivityBarCore", targets: ["HideLiveActivityBarCore"])
    ],
    targets: [
        .target(
            name: "HideLiveActivityBarCore"
        ),
        .executableTarget(
            name: "HideLiveActivityBar",
            dependencies: ["HideLiveActivityBarCore"]
        ),
        .testTarget(
            name: "HideLiveActivityBarCoreTests",
            dependencies: ["HideLiveActivityBarCore"]
        )
    ]
)
