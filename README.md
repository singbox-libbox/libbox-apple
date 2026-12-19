# libbox-apple

Prebuilt Apple `Libbox.xcframework` Swift Package distribution for [sing-box](https://github.com/SagerNet/sing-box).

## Current Release

- **sing-box version**: `v1.14.10`
- **Supported platforms**: `macOS 13.0+` (`arm64` + `x86_64`), `iOS 15.0+` (device + simulator), `tvOS 17.0+` (device + simulator)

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

## Automated Release (GitHub Actions)

本仓库提供 `.github/workflows/release.yml`（`Build and Release Libbox`），支持手动指定 `SagerNet/sing-box` 的 tag 自动编译全平台 `Libbox.xcframework`（`macOS 13.0+`、`iOS 15.0+`、`tvOS 17.0+`，含模拟器切片）、更新 `Package.swift` / `README.md`、打 tag 并发布 GitHub Release。

### 方式一：GitHub 网页端触发
1. 打开仓库页面的 **Actions** → 左侧选择 **Build and Release Libbox**。
2. 点击右上角 **Run workflow**。
3. 在 `sing_box_tag` 输入框填写目标 `sing-box` tag（例如 `v1.14.10` 或 `1.14.10`）。
4. 如需重新打包并覆盖当前仓库已存在的同名 tag / Release（例如把旧版仅 macOS 的 `v1.14.10` 升级为全平台产物），勾选 `overwrite`。
5. 点击 **Run workflow** 开始构建。

### 方式二：GitHub CLI (`gh`) 触发
```bash
gh workflow run release.yml -f sing_box_tag=v1.14.10

# 覆盖已有同名 tag / Release：
gh workflow run release.yml -f sing_box_tag=v1.14.10 -f overwrite=true
```

## Rebuilding Locally

Requires Go (matching `sing-box/go.mod`) and Xcode (with macOS, iOS, and tvOS SDKs):

```bash
./scripts/build_apple.sh /path/to/sing-box 1.14.10 /tmp/libbox-release
```

For a faster single-platform local build (e.g. macOS only), set `LIBBOX_PLATFORMS`:

```bash
LIBBOX_PLATFORMS=macos ./scripts/build_apple.sh /path/to/sing-box 1.14.10 /tmp/libbox-release
```

## License

See [LICENSE](./LICENSE).
