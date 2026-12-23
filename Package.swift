// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TrackEdge",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "TrackEdgeCore"),
        .executableTarget(name: "TrackEdge", dependencies: ["TrackEdgeCore"]),
        .testTarget(name: "TrackEdgeCoreTests", dependencies: ["TrackEdgeCore"]),
        .testTarget(name: "TrackEdgeTests", dependencies: ["TrackEdge", "TrackEdgeCore"]),
    ]
)
