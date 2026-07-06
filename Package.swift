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
            dependencies: ["ScrollClickCore", "ScrollClickKit"],
            linkerSettings: [
                .unsafeFlags([
                    "-Xlinker", "-sectcreate",
                    "-Xlinker", "__TEXT",
                    "-Xlinker", "__info_plist",
                    "-Xlinker", "Sources/ScrollClick/Info.plist"
                ])
            ]
        ),
        .testTarget(name: "ScrollClickCoreTests", dependencies: ["ScrollClickCore"]),
        .testTarget(name: "ScrollClickKitTests", dependencies: ["ScrollClickKit"])
    ]
)
