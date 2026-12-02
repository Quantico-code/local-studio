// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LocalStudioCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "LocalStudioCore", targets: ["LocalStudioCore"])
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift.git", exact: "7.12.0")
    ],
    targets: [
        .target(
            name: "LocalStudioCore",
            dependencies: [
                .product(name: "GRDB", package: "GRDB.swift")
            ],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .testTarget(
            name: "LocalStudioCoreTests",
            dependencies: ["LocalStudioCore"],
            swiftSettings: [.swiftLanguageMode(.v6)]
        )
    ]
)
