// swift-tools-version: 5.9
import PackageDescription

let version = "1.14.13"
let checksum = "7b7eec26f0e52fbd3206fec87d57c1fc590b742cee84d3cca33a2d5a15f9cd9f"

let package = Package(
    name: "libbox-apple",
    platforms: [
        .macOS(.v13),
        .iOS(.v15),
        .tvOS(.v17),
    ],
    products: [
        .library(name: "Libbox", targets: ["Libbox"]),
    ],
    targets: [
        .binaryTarget(
            name: "Libbox",
            url: "https://github.com/singbox-libbox/libbox-apple/releases/download/v\(version)/Libbox-\(version).xcframework.zip",
            checksum: checksum
        ),
    ]
)
