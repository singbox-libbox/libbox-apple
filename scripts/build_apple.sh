#!/usr/bin/env bash
set -euo pipefail

# 使用官方 sing-box 仓库 Makefile 编译全平台 Libbox.xcframework 并生成 zip 与 SHA-256 校验和。
#
# 用法：
#   ./scripts/build_apple.sh <sing-box-repo-path> <version> [output-dir]
#
# 可选环境变量：
#   LIBBOX_PLATFORMS  指定单/多平台（例如 "macos"、"ios/arm64" 或 "macos,ios/arm64,iossimulator"），
#                     留空时直接调用官方 `make lib_apple` 编译全平台。
#                     注意：gomobile 中单独传 "ios"/"tvos" 会隐式附带 simulator，仅编真机请传 "ios/arm64"/"tvos/arm64"。
#   LIBBOX_SKIP_ZIP   设为 "true" 时仅产出 Libbox.xcframework 目录，跳过 zip 与校验和计算
#                     （用于 CI 矩阵单平台切片构建）。
#
# 示例：
#   ./scripts/build_apple.sh /path/to/sing-box 1.14.10 /tmp/libbox-release
#   LIBBOX_PLATFORMS=macos ./scripts/build_apple.sh /path/to/sing-box 1.14.10 /tmp/libbox-release

if [ "$#" -lt 2 ]; then
  echo "用法: $0 <sing-box-repo-path> <version> [output-dir]" >&2
  exit 1
fi

if [ ! -d "$1" ]; then
  echo "错误: sing-box 仓库目录不存在: $1" >&2
  exit 1
fi

SING_BOX_REPO="$(cd "$1" && pwd)"
VERSION="${2#v}"
OUT_DIR_RAW="${3:-$(pwd)/dist}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
  echo "错误: 版本号格式非法: $2（示例: v1.14.10 或 1.14.10）" >&2
  exit 1
fi

if [ ! -f "$SING_BOX_REPO/Makefile" ] || [ ! -f "$SING_BOX_REPO/go.mod" ]; then
  echo "错误: $SING_BOX_REPO 不是有效的 sing-box 仓库（缺少 Makefile 或 go.mod）" >&2
  exit 1
fi

mkdir -p "$OUT_DIR_RAW"
OUT_DIR="$(cd "$OUT_DIR_RAW" && pwd)"

XCFRAMEWORK_PATH="$OUT_DIR/Libbox.xcframework"
ZIP_PATH="$OUT_DIR/Libbox-${VERSION}.xcframework.zip"
CHECKSUM_PATH="${ZIP_PATH}.sha256"

if DESC_TAG="$(git -C "$SING_BOX_REPO" describe --tags 2>/dev/null)"; then
  if [ "$DESC_TAG" != "v${VERSION}" ]; then
    echo "警告: sing-box 当前 git describe 为 ${DESC_TAG}，与目标 v${VERSION} 不一致；LibboxVersion() 将随 git tag 注入。" >&2
  fi
else
  echo "警告: 无法在 $SING_BOX_REPO 中执行 git describe --tags，LibboxVersion() 可能退化为 unknown。" >&2
fi

rm -rf "$SING_BOX_REPO/Libbox.xcframework" "$XCFRAMEWORK_PATH" "$ZIP_PATH" "$CHECKSUM_PATH"

echo "==> 开始编译 Libbox.xcframework (v${VERSION})..."
(
  cd "$SING_BOX_REPO"
  # sing-box 的 FindMobile() 硬编码从 $(go env GOPATH)/bin 查找 gobind/gomobile
  unset GOBIN
  GOPATH_BIN="$(go env GOPATH)/bin"
  export PATH="$GOPATH_BIN:$PATH"

  echo "==> 安装 gomobile / gobind (make lib_install)..."
  make VERSION="${VERSION}" lib_install

  if [ -z "${LIBBOX_PLATFORMS:-}" ]; then
    echo "==> 编译全平台 Apple XCFramework (make lib_apple)..."
    make VERSION="${VERSION}" lib_apple
  else
    echo "==> 编译指定平台 Apple XCFramework (-platform ${LIBBOX_PLATFORMS})..."
    go run ./cmd/internal/build_libbox -target apple -platform "$LIBBOX_PLATFORMS"
  fi
)

SIBLING_APPLE_XCFRAMEWORK="$(cd "$SING_BOX_REPO/.." && pwd)/sing-box-for-apple/Libbox.xcframework"
if [ -d "$SING_BOX_REPO/Libbox.xcframework" ]; then
  mv "$SING_BOX_REPO/Libbox.xcframework" "$XCFRAMEWORK_PATH"
elif [ -d "$SIBLING_APPLE_XCFRAMEWORK" ]; then
  echo "==> 检测到 build_libbox 将产物移动到了同级 sing-box-for-apple 目录，正在复制到输出目录..."
  cp -R "$SIBLING_APPLE_XCFRAMEWORK" "$XCFRAMEWORK_PATH"
else
  echo "错误: 未找到编译产物 Libbox.xcframework" >&2
  exit 1
fi

if [ ! -f "$XCFRAMEWORK_PATH/Info.plist" ]; then
  echo "错误: $XCFRAMEWORK_PATH 缺少 Info.plist" >&2
  exit 1
fi

if [ -z "${LIBBOX_PLATFORMS:-}" ]; then
  for prefix in macos ios tvos; do
    if ! compgen -G "$XCFRAMEWORK_PATH/${prefix}-*" >/dev/null; then
      echo "错误: 全平台产物 $XCFRAMEWORK_PATH 缺少 ${prefix}-* 切片目录" >&2
      exit 1
    fi
  done
else
  if ! compgen -G "$XCFRAMEWORK_PATH/*-*" >/dev/null; then
    echo "错误: 产物 $XCFRAMEWORK_PATH 未包含任何平台切片目录" >&2
    exit 1
  fi
fi

if [ "${LIBBOX_SKIP_ZIP:-false}" = "true" ]; then
  echo "==> 已设置 LIBBOX_SKIP_ZIP=true，跳过 zip 打包与校验和计算"
  echo "    产物目录: $XCFRAMEWORK_PATH"
  exit 0
fi

echo "==> 使用 ditto 打包（保留 framework 符号链接）..."
ditto -c -k --sequesterRsrc --keepParent "$XCFRAMEWORK_PATH" "$ZIP_PATH"

CHECKSUM="$(swift package compute-checksum "$ZIP_PATH")"
printf '%s\n' "$CHECKSUM" > "$CHECKSUM_PATH"

echo "==> 构建完成："
echo "    产物: $ZIP_PATH"
echo "    SHA-256: $CHECKSUM"
