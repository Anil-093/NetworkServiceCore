// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "NetworkServiceCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "NetworkServiceCore",
            targets: ["NetworkServiceCore"]),
    ],
    targets: [
        .target(
            name: "NetworkServiceCore",
            dependencies: [],
            path: "Sources/NetworkServiceCore"
        ),
        .testTarget(
            name: "NetworkServiceCoreTests",
            dependencies: ["NetworkServiceCore"],
            path: "Tests/NetworkServiceCoreTests"
        ),
    ]
)

