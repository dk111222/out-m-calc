// swift-tools-version: 5.10

import PackageDescription

let package = Package(
    name: "myscript_runtime",
    platforms: [
        .iOS(.v15),
    ],
    products: [
        .library(name: "HandwritingInk", targets: ["HandwritingInk"]),
    ],
    targets: [
        .binaryTarget(
            name: "libiinkC",
            url: "https://github.com/MyScript/interactive-ink-packages-ios/releases/download/4.5.1/MyScriptSDK-libiink.xcframework.zip",
            checksum: "fce74dfdb292b03021266262c4187e5246cd9bd7a0ca5610f21b3909595ab61c"
        ),
        .target(
            name: "libiink",
            dependencies: ["libiinkC"],
            path: "Sources/libiink",
            publicHeadersPath: "include",
            linkerSettings: [
                .linkedFramework("Foundation"),
                .linkedFramework("Security"),
                .linkedFramework("SystemConfiguration"),
            ]
        ),
        .target(
            name: "HandwritingInk",
            dependencies: ["libiink"],
            path: "Sources/HandwritingInk"
        ),
    ]
)
