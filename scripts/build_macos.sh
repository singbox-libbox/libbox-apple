#!/usr/bin/env bash
set -euo pipefail

# 从官方 sing-box 源码编译 macOS (arm64 + x86_64) Libbox.xcframework 并生成 zip 与 SHA-256 校验和。
#
# 用法：
#   ./scripts/build_macos.sh <sing-box-repo-path> <version> [output-dir]
#
# 示例：
#   ./scripts/build_macos.sh /path/to/sing-box 1.14.10 /tmp/libbox-release

if [ "$#" -lt 2 ]; then
  echo "用法: $0 <sing-box-repo-path> <version> [output-dir]" >&2
  exit 1
fi

SING_BOX_REPO="$1"
VERSION="$2"
OUT_DIR="${3:-$(pwd)/dist}"

mkdir -p "$OUT_DIR"
XCFRAMEWORK_PATH="$OUT_DIR/Libbox.xcframework"
ZIP_PATH="$OUT_DIR/Libbox-macos-${VERSION}.xcframework.zip"

rm -rf "$XCFRAMEWORK_PATH" "$ZIP_PATH"

BUILD_TAGS="with_gvisor,with_quic,with_dhcp,with_wireguard,with_utls,with_clash_api,with_tailscale,with_ccm,with_ocm,with_naive_outbound,badlinkname,tfogo_checklinkname0"
LDFLAGS="-X github.com/sagernet/sing-box/constant.Version=${VERSION} -s -w -buildid= -checklinkname=0"

echo "==> 编译 Libbox.xcframework (macOS arm64 + x86_64, v${VERSION})..."
(
  cd "$SING_BOX_REPO"
  CGO_ENABLED=1 gomobile bind \
    -v \
    -target macos \
    -macosversion 13.0 \
    -libname box \
    -tags "$BUILD_TAGS" \
    -ldflags "$LDFLAGS" \
    -o "$XCFRAMEWORK_PATH" \
    github.com/sagernet/sing-box/experimental/libbox
)

echo "==> 使用 ditto 打包（保留 framework 符号链接）..."
ditto -c -k --sequesterRsrc --keepParent "$XCFRAMEWORK_PATH" "$ZIP_PATH"

CHECKSUM="$(swift package compute-checksum "$ZIP_PATH")"
echo "==> 构建完成："
echo "    产物: $ZIP_PATH"
echo "    SHA-256: $CHECKSUM"
