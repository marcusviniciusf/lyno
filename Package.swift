// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Entrelinha",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Entrelinha", targets: ["EntrelinhaApp"]),
        .library(name: "EntrelinhaCore", targets: ["EntrelinhaCore"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "3.0.0"),
    ],
    targets: [
        .target(name: "EntrelinhaCore"),
        .executableTarget(name: "EntrelinhaApp", dependencies: [
            "EntrelinhaCore",
            .product(name: "KeyboardShortcuts", package: "KeyboardShortcuts"),
        ]),
        .testTarget(name: "EntrelinhaCoreTests", dependencies: ["EntrelinhaCore"]),
    ]
)
