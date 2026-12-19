# libbox-apple

Prebuilt Apple `Libbox.xcframework` Swift Package distribution for [sing-box](https://github.com/SagerNet/sing-box).

## Current Release

- **sing-box version**: `v1.14.10`
- **Supported platforms**: `macOS 13.0+` (`arm64` + `x86_64`)

## Swift Package Manager Usage

```swift
dependencies: [
    .package(url: "https://github.com/singbox-libbox/libbox-apple.git", exact: "1.14.10"),
]
```

And in your target dependencies:

```swift
.product(name: "Libbox", package: "libbox-apple")
```

## Rebuilding Locally

Requires Go, `gomobile` (`sagernet/gomobile`), and Xcode command line tools:

```bash
./scripts/build_macos.sh /path/to/sing-box 1.14.10 /tmp/libbox-release
```

## License

See [LICENSE](./LICENSE).
