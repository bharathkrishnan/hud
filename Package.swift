// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "HUD",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.11.1"),
    ],
    targets: [
        .executableTarget(
            name: "HUD",
            dependencies: [.product(name: "Sparkle", package: "Sparkle")],
            path: "HUD",
            exclude: ["Info.plist", "HUD.entitlements", "HUD.icns"],
            resources: [.copy("vendors.tsv")]
        ),
        .testTarget(name: "HUDTests", dependencies: ["HUD"], path: "Tests"),
    ]
)
