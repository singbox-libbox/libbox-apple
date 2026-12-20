#!/usr/bin/env bash
set -euo pipefail

# 合并多个单平台/单架构 Libbox.xcframework 切片为全平台 Libbox.xcframework，
# 校验平台切片与 Mach-O 架构完整性，并生成 ditto zip 与 SwiftPM SHA-256 校验和。
#
# 优先调用 sing-box 仓库内置的 cmd/internal/merge_apple_xcframework；若目标 tag 无此工具
# （< v1.13.15）或显式指定 --builtin-only，则使用内置 Python + lipo + xcodebuild 合并器。
#
# 用法：
#   ./scripts/merge_xcframework.sh [--builtin-only] <sing-box-repo-path> <version> <output-dir> <xcframework-1> [<xcframework-2> ...]
#
# 可选环境变量：
#   EXPECTED_SLICES  逗号分隔的期望切片规则（格式 platform[:variant]=arch1+arch2），默认：
#                    "macos=arm64+x86_64,ios=arm64,ios:simulator=arm64+x86_64,tvos=arm64,tvos:simulator=arm64+x86_64"
#   LIBBOX_SKIP_ZIP  设为 "true" 时跳过 zip 与 swift package compute-checksum（默认 false）。

BUILTIN_ONLY=false
if [ "${1:-}" = "--builtin-only" ]; then
  BUILTIN_ONLY=true
  shift
fi

if [ "$#" -lt 4 ]; then
  echo "用法: $0 [--builtin-only] <sing-box-repo-path> <version> <output-dir> <xcframework-1> [<xcframework-2> ...]" >&2
  exit 1
fi

SING_BOX_REPO_RAW="$1"
VERSION="${2#v}"
OUT_DIR_RAW="$3"
shift 3

if [ ! -d "$SING_BOX_REPO_RAW" ]; then
  echo "错误: sing-box 仓库目录不存在: $SING_BOX_REPO_RAW" >&2
  exit 1
fi

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
  echo "错误: 版本号格式非法: $VERSION（示例: v1.14.10 或 1.14.10）" >&2
  exit 1
fi

SING_BOX_REPO="$(cd "$SING_BOX_REPO_RAW" && pwd)"
mkdir -p "$OUT_DIR_RAW"
OUT_DIR="$(cd "$OUT_DIR_RAW" && pwd)"

INPUT_XCFRAMEWORKS=()
for xcf in "$@"; do
  if [ ! -d "$xcf" ] || [ ! -f "$xcf/Info.plist" ]; then
    echo "错误: 输入 XCFramework 无效或缺少 Info.plist: $xcf" >&2
    exit 1
  fi
  INPUT_XCFRAMEWORKS+=("$(cd "$xcf" && pwd)")
done

XCFRAMEWORK_PATH="$OUT_DIR/Libbox.xcframework"
ZIP_PATH="$OUT_DIR/Libbox-${VERSION}.xcframework.zip"
CHECKSUM_PATH="${ZIP_PATH}.sha256"

rm -rf "$XCFRAMEWORK_PATH" "$ZIP_PATH" "$CHECKSUM_PATH"

if [ "$BUILTIN_ONLY" = "false" ] && [ -f "$SING_BOX_REPO/cmd/internal/merge_apple_xcframework/main.go" ]; then
  echo "==> 使用 sing-box 官方 cmd/internal/merge_apple_xcframework 合并 ${#INPUT_XCFRAMEWORKS[@]} 个切片..."
  (
    cd "$SING_BOX_REPO"
    go run ./cmd/internal/merge_apple_xcframework -output "$XCFRAMEWORK_PATH" "${INPUT_XCFRAMEWORKS[@]}"
  )
else
  echo "==> 使用内置 Python + lipo + xcodebuild 合并器合并 ${#INPUT_XCFRAMEWORKS[@]} 个切片..."
  XCFRAMEWORK_PATH="$XCFRAMEWORK_PATH" python3 - "${INPUT_XCFRAMEWORKS[@]}" <<'PY'
import os
import plistlib
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

output_path = Path(os.environ["XCFRAMEWORK_PATH"]).resolve()
input_paths = [Path(p).resolve() for p in sys.argv[1:]]

groups: dict[tuple[str, str], list[tuple[Path, dict]]] = {}
for root in input_paths:
    with (root / "Info.plist").open("rb") as f:
        info = plistlib.load(f)
    for lib in info.get("AvailableLibraries", []):
        key = (lib["SupportedPlatform"], lib.get("SupportedPlatformVariant", ""))
        groups.setdefault(key, []).append((root, lib))

if not groups:
    raise SystemExit("错误: 输入 XCFramework 中未找到任何 AvailableLibraries 切片")

with tempfile.TemporaryDirectory(prefix=".merge-xcframework-", dir=str(output_path.parent)) as td:
    tmp_dir = Path(td)
    framework_paths: list[str] = []

    for idx, key in enumerate(sorted(groups.keys())):
        slices = groups[key]
        first_root, first_lib = slices[0]
        first_fw = first_root / first_lib["LibraryIdentifier"] / first_lib["LibraryPath"]

        if len(slices) == 1:
            framework_paths.append(str(first_fw))
            continue

        seen_archs: set[str] = set()
        binary_paths: list[str] = []
        for slice_root, lib in slices:
            if lib["LibraryPath"] != first_lib["LibraryPath"] or lib["BinaryPath"] != first_lib["BinaryPath"]:
                raise SystemExit(f"错误: 平台 {key} 下的切片 LibraryPath/BinaryPath 不一致")
            for arch in lib.get("SupportedArchitectures", []):
                if arch in seen_archs:
                    raise SystemExit(f"错误: 平台 {key} 存在重复架构: {arch}")
                seen_archs.add(arch)
            binary_paths.append(str(slice_root / lib["LibraryIdentifier"] / lib["BinaryPath"]))

        merged_fw = tmp_dir / f"framework-{idx}" / Path(first_lib["LibraryPath"]).name
        merged_fw.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["ditto", str(first_fw), str(merged_fw)], check=True)

        rel_bin = os.path.relpath(first_lib["BinaryPath"], first_lib["LibraryPath"])
        if rel_bin == "." or rel_bin.startswith(".."):
            raise SystemExit(f"错误: 非法 BinaryPath: {first_lib['BinaryPath']}")
        merged_bin = merged_fw / rel_bin
        tmp_bin = Path(f"{merged_bin}.merged")
        subprocess.run(["xcrun", "lipo", "-create", *binary_paths, "-output", str(tmp_bin)], check=True)
        os.replace(tmp_bin, merged_bin)
        framework_paths.append(str(merged_fw))

    if output_path.exists():
        shutil.rmtree(output_path)

    cmd = ["xcodebuild", "-create-xcframework"]
    for fw in framework_paths:
        cmd.extend(["-framework", fw])
    cmd.extend(["-output", str(output_path)])
    subprocess.run(cmd, check=True)
PY
fi

echo "==> 校验合并后的 Libbox.xcframework 切片与 Mach-O 架构..."
XCFRAMEWORK_PATH="$XCFRAMEWORK_PATH" \
EXPECTED_SLICES="${EXPECTED_SLICES:-macos=arm64+x86_64,ios=arm64,ios:simulator=arm64+x86_64,tvos=arm64,tvos:simulator=arm64+x86_64}" \
python3 - <<'PY'
import os
import plistlib
import subprocess
from pathlib import Path

xcf = Path(os.environ["XCFRAMEWORK_PATH"])
info_plist = xcf / "Info.plist"
if not info_plist.is_file():
    raise SystemExit(f"错误: 合并产物缺少 Info.plist: {xcf}")

with info_plist.open("rb") as f:
    info = plistlib.load(f)

found: dict[tuple[str, str], dict] = {}
for lib in info.get("AvailableLibraries", []):
    key = (lib["SupportedPlatform"], lib.get("SupportedPlatformVariant", ""))
    found[key] = lib

verified_summary: list[str] = []
for raw_rule in os.environ["EXPECTED_SLICES"].split(","):
    rule = raw_rule.strip()
    if not rule:
        continue
    lhs, rhs = rule.split("=", 1)
    if ":" in lhs:
        plat, variant = lhs.split(":", 1)
    else:
        plat, variant = lhs, ""
    expected_archs = sorted(a.strip() for a in rhs.split("+") if a.strip())

    key = (plat, variant)
    if key not in found:
        raise SystemExit(f"错误: 合并产物缺少必需切片 {lhs} (实际包含: {sorted(found.keys())})")

    lib = found[key]
    plist_archs = sorted(lib.get("SupportedArchitectures", []))
    if plist_archs != expected_archs:
        raise SystemExit(f"错误: 切片 {lhs} Info.plist 架构不匹配: expected={expected_archs}, got={plist_archs}")

    binary = xcf / lib["LibraryIdentifier"] / lib["BinaryPath"]
    if not binary.is_file():
        raise SystemExit(f"错误: 切片 {lhs} 缺少二进制文件: {binary}")

    lipo_out = subprocess.check_output(["xcrun", "lipo", "-archs", str(binary)], text=True).strip()
    actual_archs = sorted(lipo_out.split())
    if actual_archs != expected_archs:
        raise SystemExit(f"错误: 切片 {lhs} Mach-O 架构不匹配: expected={expected_archs}, got={actual_archs}")

    verified_summary.append(f"{lhs}({'+'.join(actual_archs)})")

print(f"    Verified slices: {', '.join(verified_summary)}")
PY

if [ "${LIBBOX_SKIP_ZIP:-false}" = "true" ]; then
  echo "==> 已设置 LIBBOX_SKIP_ZIP=true，跳过 zip 打包与校验和计算"
  echo "    产物目录: $XCFRAMEWORK_PATH"
  exit 0
fi

echo "==> 使用 ditto 打包（保留 framework 符号链接）..."
ditto -c -k --sequesterRsrc --keepParent "$XCFRAMEWORK_PATH" "$ZIP_PATH"

CHECKSUM="$(swift package compute-checksum "$ZIP_PATH")"
printf '%s\n' "$CHECKSUM" > "$CHECKSUM_PATH"

echo "==> 合并与打包完成："
echo "    产物: $ZIP_PATH"
echo "    SHA-256: $CHECKSUM"
