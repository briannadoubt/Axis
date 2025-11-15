// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Axis",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .tvOS(.v17),
        .visionOS(.v1)
    ],
    products: [
        .library(
            name: "Axis",
            targets: [
                "AxisCore",
                "AxisAdapters",
                "AxisConfig",
                "AxisHaptics",
                "AxisRealityKit",
                "AxisUI"
            ]
        ),
        .library(name: "AxisCore", targets: ["AxisCore"]),
        .library(name: "AxisAdapters", targets: ["AxisAdapters"]),
        .library(name: "AxisConfig", targets: ["AxisConfig"]),
        .library(name: "AxisHaptics", targets: ["AxisHaptics"]),
        .library(name: "AxisRealityKit", targets: ["AxisRealityKit"]),
        .library(name: "AxisUI", targets: ["AxisUI"]),
        .library(name: "AxisSamples", targets: ["AxisSamples"]),
        .library(name: "AxisDebug", targets: ["AxisDebug"]),
        .library(name: "AxisPresets", targets: ["AxisPresets"]),
        .library(name: "AxisMapDSL", targets: ["AxisMapDSL"])
    ],
    targets: [
        .target(
            name: "AxisCore"
        ),
        .target(
            name: "AxisConfig",
            dependencies: ["AxisCore", "AxisMapDSL"],
            resources: [
                .process("Resources")
            ]
        ),
        .target(
            name: "AxisHaptics",
            dependencies: ["AxisCore"]
        ),
        .target(
            name: "AxisAdapters",
            dependencies: [
                "AxisCore",
                "AxisConfig",
                "AxisHaptics"
            ]
        ),
        .target(
            name: "AxisRealityKit",
            dependencies: ["AxisCore"]
        ),
        .target(
            name: "AxisUI",
            dependencies: [
                "AxisCore",
                "AxisAdapters"
            ]
        ),
        .target(
            name: "AxisDebug",
            dependencies: [
                "AxisCore",
                "AxisHaptics"
            ],
            resources: []
        ),
        .target(
            name: "AxisPresets",
            dependencies: [
                "AxisCore",
                "AxisAdapters",
                "AxisConfig",
                "AxisHaptics",
                "AxisUI"
            ]
        ),
        .target(
            name: "AxisMapDSL",
            dependencies: [
                "AxisCore"
            ]
        ),
        .target(
            name: "AxisTestSupport",
            dependencies: [
                "AxisCore"
            ]
        ),
        .target(
            name: "AxisSamples",
            dependencies: [
                "AxisCore",
                "AxisAdapters",
                "AxisConfig",
                "AxisHaptics",
                "AxisRealityKit",
                "AxisUI",
                "AxisDebug",
                "AxisPresets",
                "AxisMapDSL"
            ]
        ),
        .executableTarget(
            name: "AxisDemo",
            dependencies: [
                "AxisCore",
                "AxisAdapters",
                "AxisHaptics",
                "AxisRealityKit",
                "AxisConfig",
                "AxisUI"
            ]
        ),
        .executableTarget(
            name: "AxisSampleApp",
            dependencies: [
                "AxisSamples"
            ]
        ),
        .executableTarget(
            name: "AxisMonitor",
            dependencies: [
                "AxisDebug"
            ]
        ),
        .executableTarget(
            name: "AxisTool",
            dependencies: [
                "AxisConfig"
            ]
        ),
        .testTarget(
            name: "AxisCoreTests",
            dependencies: [
                "AxisCore",
                "AxisConfig",
                "AxisHaptics",
                "AxisMapDSL"
            ]
        ),
        .testTarget(
            name: "AxisAdaptersTests",
            dependencies: [
                "AxisAdapters",
                "AxisCore",
                "AxisTestSupport"
            ]
        ),
        .testTarget(
            name: "AxisUITests",
            dependencies: [
                "AxisUI",
                "AxisCore"
            ]
        ),
        .testTarget(
            name: "AxisHapticsTests",
            dependencies: [
                "AxisHaptics",
                "AxisCore"
            ]
        )
    ]
)
