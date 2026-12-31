// swift-tools-version: 5.9
import PackageDescription

let version = "1.14.12"
let checksum = "4a032ac976ffa4c42edfea423df7af315a5f97c6a5b6b299b8c4e213442caeae"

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
