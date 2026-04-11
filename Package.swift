// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BigDataCloudClient",
    platforms: [
        .iOS(.v15),
        .macOS(.v12),
        .tvOS(.v15),
        .watchOS(.v8),
    ],
    products: [
        .library(name: "BigDataCloudClient", targets: ["BigDataCloudClient"]),
    ],
    targets: [
        .target(
            name: "BigDataCloudClient",
            path: "Sources/BigDataCloud"
        ),
        .testTarget(
            name: "BigDataCloudClientTests",
            dependencies: ["BigDataCloudClient"],
            path: "Tests/BigDataCloudTests"
        ),
    ]
)
