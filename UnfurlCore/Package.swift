// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "UnfurlCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "UnfurlCore", targets: ["UnfurlCore"])
    ],
    dependencies: [
        // GitHub-flavoured Markdown (BSD-2 licence).
        .package(url: "https://github.com/swiftlang/swift-cmark.git", branch: "gfm")
    ],
    targets: [
        .target(
            name: "UnfurlCore",
            dependencies: [
                .product(name: "cmark-gfm", package: "swift-cmark"),
                .product(name: "cmark-gfm-extensions", package: "swift-cmark")
            ],
            // Vendored highlight.js 11.12.0 (BSD-3-Clause), run through JavaScriptCore.
            resources: [.copy("Resources")]
        ),
        .testTarget(name: "UnfurlCoreTests", dependencies: ["UnfurlCore"])
    ]
)
