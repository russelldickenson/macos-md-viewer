// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "md.Viewer",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "md.Viewer", targets: ["MDViewer"]),
        .library(name: "md.ViewerLib", targets: ["MDViewerLib"])
    ],
    dependencies: [
        .package(url: "https://github.com/gonzalezreal/MarkdownUI", from: "2.1.0"),
        .package(url: "https://github.com/scinfu/SwiftSoup.git", from: "2.6.0")
    ],
    targets: [
        .target(
            name: "MDViewerLib",
            dependencies: [
                .product(name: "MarkdownUI", package: "MarkdownUI"),
                .product(name: "SwiftSoup", package: "SwiftSoup")
            ],
            resources: [
                .process("Resources")
            ]
        ),
        .executableTarget(
            name: "MDViewer",
            dependencies: [
                "MDViewerLib"
            ],
            resources: [
                .copy("Assets.xcassets")
            ]
        ),
        .testTarget(
            name: "MDViewerTests",
            dependencies: ["MDViewerLib"]
        )
    ]
)
