// swift-tools-version: 5.9
import PackageDescription

let version = "1.14.11"
let checksum = "0af63695516dbe950cc11eab84d2b7679afa07bdedf9b6d1f130f40e010d4473"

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
