// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Hem",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "HemCore"),
        .executableTarget(name: "Hem", dependencies: ["HemCore"]),
        .testTarget(name: "HemCoreTests", dependencies: ["HemCore"]),
        .testTarget(name: "HemTests", dependencies: ["Hem", "HemCore"]),
    ]
)
