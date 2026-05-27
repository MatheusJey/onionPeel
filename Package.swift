// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "OnionPeel",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .executable(name: "OnionPeel", targets: ["OnionPeel"]),
    ],
    targets: [
        .executableTarget(
            name: "OnionPeel"
        ),
        .testTarget(
            name: "OnionPeelTests",
            dependencies: ["OnionPeel"]
        ),
    ]
)
