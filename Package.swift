// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ScrollClick",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "ScrollClick", targets: ["ScrollClick"])
    ],
    targets: [
        .target(name: "ScrollClickCore"),
        .target(name: "ScrollClickKit", dependencies: ["ScrollClickCore"]),
        .executableTarget(
            name: "ScrollClick",
            dependencies: ["ScrollClickCore", "ScrollClickKit"]
        ),
        .testTarget(name: "ScrollClickCoreTests", dependencies: ["ScrollClickCore"]),
        .testTarget(name: "ScrollClickKitTests", dependencies: ["ScrollClickKit"])
    ]
)
