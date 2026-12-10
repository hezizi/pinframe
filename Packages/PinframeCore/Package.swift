// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PinframeCore",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "PinframeCore", targets: ["PinframeCore"]),
    ],
    targets: [
        .target(name: "PinframeCore"),
        .executableTarget(name: "IconGenerator", dependencies: ["PinframeCore"]),
        .executableTarget(name: "DMGBackgroundGenerator"),
        .testTarget(name: "PinframeCoreTests", dependencies: ["PinframeCore"]),
    ],
    swiftLanguageModes: [.v5]
)
