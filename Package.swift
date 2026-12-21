// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LidFade",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "LidFade", targets: ["LidFade"])],
    targets: [
        .target(name: "FadeCore"),
        .executableTarget(name: "LidFade", dependencies: ["FadeCore"]),
        .testTarget(name: "FadeCoreTests", dependencies: ["FadeCore"])
    ]
)
