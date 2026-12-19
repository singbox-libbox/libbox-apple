// swift-tools-version: 5.9
import PackageDescription

let version = "1.14.10"
let checksum = "9359e849c0fe0a0d74777dc2cf87a4966d730c0261703691bdc92b4d552e8e5e"

let package = Package(
    name: "libbox-apple",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .library(name: "Libbox", targets: ["Libbox"]),
    ],
    targets: [
        .binaryTarget(
            name: "Libbox",
            url: "https://github.com/singbox-libbox/libbox-apple/releases/download/v\(version)/Libbox-macos-\(version).xcframework.zip",
            checksum: checksum
        ),
    ]
)
