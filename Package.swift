// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "image-sync",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "image-sync", targets: ["image-sync"])
    ],
    targets: [
        .executableTarget(
            name: "image-sync",
            path: "Sources/image-sync",
            swiftSettings: [
                .unsafeFlags(["-parse-as-library"])
            ]
        )
    ]
)
