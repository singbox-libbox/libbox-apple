// swift-tools-version: 5.9
import PackageDescription

let version = "1.14.9"
let checksum = "108fdaa14da3f9aa334fdbdaef807a9792ee7785a324654261c0d9c8e6b4125b"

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
