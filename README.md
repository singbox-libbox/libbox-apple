# libbox-apple

Prebuilt Apple `Libbox.xcframework` Swift Package distribution for [sing-box](https://github.com/SagerNet/sing-box).

## Current Release

- **sing-box version**: `v1.14.11`
- **Supported platforms**: `macOS 13.0+` (`arm64` + `x86_64`), `iOS 15.0+` (device + simulator), `tvOS 17.0+` (device + simulator)

## Swift Package Manager Usage

```swift
dependencies: [
    .package(url: "https://github.com/singbox-libbox/libbox-apple.git", exact: "1.14.11"),
]
```

And in your target dependencies:

```swift
.product(name: "Libbox", package: "libbox-apple")
```

## Automated Release (GitHub Actions)

本仓库提供 `.github/workflows/release.yml`（`Build and Release Libbox`），支持每日定时自动同步 `SagerNet/sing-box` 最新正式版 Release，也支持手动指定 tag，通过 5 平台并行矩阵（`macos` / `ios` / `iossimulator` / `tvos` / `tvossimulator`）编译并合并全平台 `Libbox.xcframework`（`macOS 13.0+`、`iOS 15.0+`、`tvOS 17.0+`，含模拟器切片）、更新 `Package.swift` / `README.md`、打 tag 并发布 GitHub Release。

### 方式一：定时自动同步
- 每日 `20:00 UTC`（北京时间次日 `04:00`）自动查询 `SagerNet/sing-box` 最新正式版 Release；若本仓库尚未发布该版本则自动编译发版，已发布则在轻量检查阶段直接跳过（不消耗 macOS Runner 时长）。

### 方式二：GitHub 网页端手动触发
1. 打开仓库页面的 **Actions** → 左侧选择 **Build and Release Libbox**。
2. 点击右上角 **Run workflow**。
3. 在 `sing_box_tag` 输入框填写目标 `sing-box` tag（例如 `v1.14.10` 或 `1.14.10`；留空则自动拉取最新正式版）。
4. 如需重新打包并覆盖当前仓库已存在的同名 tag / Release，勾选 `overwrite`。
5. 点击 **Run workflow** 开始构建。

### 方式三：GitHub CLI (`gh`) 触发
```bash
# 指定版本编译发布
gh workflow run release.yml -f sing_box_tag=v1.14.11

# 自动同步最新正式版
gh workflow run release.yml

# 覆盖已有同名 tag / Release
gh workflow run release.yml -f sing_box_tag=v1.14.11 -f overwrite=true
```

## Rebuilding Locally

Requires Go (matching `sing-box/go.mod`) and Xcode (with macOS, iOS, and tvOS SDKs):

```bash
./scripts/build_apple.sh /path/to/sing-box 1.14.11 /tmp/libbox-release
```

For a faster single-platform local build (e.g. macOS only), set `LIBBOX_PLATFORMS`:

```bash
LIBBOX_PLATFORMS=macos ./scripts/build_apple.sh /path/to/sing-box 1.14.11 /tmp/libbox-release
```

## Related Projects

- **[libbox-android](https://github.com/singbox-libbox/libbox-android)**: Prebuilt Android `libbox.aar` (GitHub Releases + JitPack Maven) distribution for sing-box.
- **[ClashSingApp](https://github.com/clash-sing/clash_sing_app)**: A high-performance cross-platform proxy client developed with Flutter and powered by sing-box, featuring Clash config support.
- **[flutter_sing_box](https://github.com/clash-sing/flutter_sing_box)**: The specialized Flutter plugin for sing-box integration, providing efficient kernel communication.

## License

See [LICENSE](./LICENSE).
