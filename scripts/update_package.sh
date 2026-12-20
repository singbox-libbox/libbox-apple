#!/usr/bin/env bash
set -euo pipefail

# 更新 Package.swift（全平台 macOS / iOS / tvOS）与 README.md 中的版本号和校验和，
# 并用 swift package dump-package 校验清单语法。
#
# 用法：
#   ./scripts/update_package.sh <version> <checksum> [repo-slug]
#
# 示例：
#   ./scripts/update_package.sh 1.14.10 <64-hex-sha256> singbox-libbox/libbox-apple

if [ "$#" -lt 2 ]; then
  echo "用法: $0 <version> <checksum> [repo-slug]" >&2
  exit 1
fi

VERSION="${1#v}"
CHECKSUM="$2"
REPO_SLUG="${3:-singbox-libbox/libbox-apple}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
  echo "错误: 版本号格式非法: $1" >&2
  exit 1
fi

if [[ ! "$CHECKSUM" =~ ^[0-9a-f]{64}$ ]]; then
  echo "错误: SHA-256 校验和格式非法（应为 64 位小写十六进制）: $CHECKSUM" >&2
  exit 1
fi

if [[ ! "$REPO_SLUG" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]; then
  echo "错误: 仓库标识格式非法: $REPO_SLUG" >&2
  exit 1
fi

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

cat > "$REPO_ROOT/Package.swift" <<EOF
// swift-tools-version: 5.9
import PackageDescription

let version = "${VERSION}"
let checksum = "${CHECKSUM}"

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
            url: "https://github.com/${REPO_SLUG}/releases/download/v\(version)/Libbox-\(version).xcframework.zip",
            checksum: checksum
        ),
    ]
)
EOF

if [ -f "$REPO_ROOT/README.md" ]; then
  README_PATH="$REPO_ROOT/README.md" \
  TARGET_VERSION="$VERSION" \
  TARGET_REPO_SLUG="$REPO_SLUG" \
  python3 - <<'PY'
import os
import re

readme_path = os.environ["README_PATH"]
version = os.environ["TARGET_VERSION"]
repo_slug = os.environ["TARGET_REPO_SLUG"]

with open(readme_path, "r", encoding="utf-8") as f:
    content = f.read()

content = re.sub(
    r"(?m)^- \*\*sing-box version\*\*: `v[^`]+`$",
    f"- **sing-box version**: `v{version}`",
    content,
)
content = re.sub(
    r"(?m)^- \*\*Supported platforms\*\*: .*$",
    "- **Supported platforms**: `macOS 13.0+` (`arm64` + `x86_64`), `iOS 15.0+` (device + simulator), `tvOS 17.0+` (device + simulator)",
    content,
)
content = re.sub(
    r'(\.package\(url:\s*"https://github\.com/)[^"]+(/libbox-apple\.git"|\.\w+"|[^"]+\.git)(",\s*exact:\s*")[^"]+("\))',
    lambda m: f'.package(url: "https://github.com/{repo_slug}.git", exact: "{version}")',
    content,
)
content = re.sub(
    r"(gh workflow run release\.yml -f sing_box_tag=)v[^\s]+",
    rf"\g<1>v{version}",
    content,
)
content = re.sub(
    r"(\./scripts/build_apple\.sh /path/to/sing-box )[^\s]+( /tmp/libbox-release)",
    rf"\g<1>{version}\g<2>",
    content,
)

with open(readme_path, "w", encoding="utf-8") as f:
    f.write(content)
PY
fi

echo "==> 校验更新后的 Package.swift..."
(
  cd "$REPO_ROOT"
  # shellcheck disable=SC2086
  swift package ${SWIFT_PACKAGE_FLAGS:-} dump-package >/dev/null
)

echo "==> 已更新 Package.swift 与 README.md (v${VERSION})"
