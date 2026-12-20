// swift-tools-version: 5.9
import PackageDescription

let version = "1.12.23"
let checksum = "db51dd0a3f6a743b24f5f540aa2a150ace3411ff2f91e2970695c1281a54ad53"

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
