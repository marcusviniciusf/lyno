// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Entrelinha",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Entrelinha", targets: ["EntrelinhaApp"]),
        .library(name: "EntrelinhaCore", targets: ["EntrelinhaCore"]),
    ],
    targets: [
        .target(name: "EntrelinhaCore"),
        .executableTarget(name: "EntrelinhaApp", dependencies: ["EntrelinhaCore"]),
        .testTarget(name: "EntrelinhaCoreTests", dependencies: ["EntrelinhaCore"]),
    ]
)
