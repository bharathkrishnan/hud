// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "HUD",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "HUD", path: "HUD", exclude: ["Info.plist", "HUD.entitlements", "HUD.icns"],
                          resources: [.copy("vendors.tsv")]),
        .testTarget(name: "HUDTests", dependencies: ["HUD"], path: "Tests"),
    ]
)
