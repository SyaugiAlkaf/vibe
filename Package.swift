// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "vibe",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Vibe", targets: ["Vibe"]),
        .executable(name: "VibeApp", targets: ["VibeApp"]),
        .executable(name: "VibeHooks", targets: ["VibeHooks"]),
        .executable(name: "VibeSetup", targets: ["VibeSetup"]),
        .library(name: "VibeCore", targets: ["VibeCore"]),
    ],
    targets: [
        .target(
            name: "VibeCore",
            path: "Sources/VibeCore",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(
            name: "VibeApp",
            dependencies: ["VibeCore"],
            path: "Sources/VibeApp",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(
            name: "VibeHooks",
            dependencies: ["VibeCore"],
            path: "Sources/VibeHooks",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(
            name: "VibeSetup",
            dependencies: ["VibeCore"],
            path: "Sources/VibeSetup",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(
            name: "Vibe",
            dependencies: ["VibeCore"],
            path: "Sources/Vibe",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
