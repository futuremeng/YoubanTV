#!/bin/sh
# 把内核那台编译器放到一个不会消失的地方（make setup）。
#
# 为什么要这一条：build-core.sh 原先只认 /tmp/kotlinc——重启就没了，于是这台之后
# 编不动内核，`make check` 第一件事就红在编译器上，839 条夹具一条也跑不到。
# 编译器不入库（96MB），本机缓存就够：~/.cache/youban-kotlin/kotlinc。
#
# 认的顺序与 build-core.sh 一致：KOTLINC= → PATH → ~/.cache/youban-kotlin/kotlinc → /tmp/kotlinc。
set -eu
cache=${YOUBAN_CACHE:-"$HOME/.cache/youban-kotlin"}
version=1.9.24 # 与 core/src 的字节码目标一起定：-jvm-target 1.8，跑在 Android 9 上（build-core.sh）
url="https://github.com/JetBrains/kotlin/releases/download/v${version}/kotlin-compiler-${version}.zip"

found() {
  for c in "${KOTLINC:-}" "$(command -v kotlinc 2>/dev/null || true)" "$cache/kotlinc/bin/kotlinc" /tmp/kotlinc/bin/kotlinc; do
    [ -n "$c" ] && [ -x "$c" ] && { echo "$c"; return 0; }
  done
  return 1
}

c=$(found || true)
if [ -n "$c" ]; then
  got=$("$c" -version 2>&1 | grep -o '[0-9][0-9.]*' | head -1)
  if [ "$got" = "$version" ]; then
    echo "编译器已在：${c}（${got}）"
    [ "$c" = /tmp/kotlinc/bin/kotlinc ] && echo "  ↑ 这一份在 /tmp，重启会没。搬进缓存：mv /tmp/kotlinc \"$cache/kotlinc\""
    exit 0
  fi
  echo "编译器版本不对：$c 报 ${got}，这一份要 ${version}（内核字节码与 align 都按它跑）"
  exit 1
fi

mkdir -p "$cache"
tmpzip=$(mktemp -t kotlin-compiler)
trap 'rm -f "$tmpzip"' EXIT
echo "下载 kotlin-compiler-${version}.zip → $cache/kotlinc"
curl -fL --retry 3 -o "$tmpzip" "$url"
# 下载时算出的 sha256 会打出来。这份编译器不入库（96MB），能核的就是「跑起来报的版本 == 钉的那一个」；
# 要长期钉校验和，就把下面打印的那一行补进 docs/STATUS.md 的工具链那一行（这里不写一个没核过的数字）。
shasum -a 256 "$tmpzip" || true
unzip -q "$tmpzip" -d "$cache"
got=$("$cache/kotlinc/bin/kotlinc" -version 2>&1 | grep -o '[0-9][0-9.]*' | head -1)
[ "$got" = "$version" ] || { echo "解压后的编译器报 ${got}，不是钉的 ${version}——这一份不算装好"; exit 1; }
echo "编译器就位：$cache/kotlinc（${got}）"
# stdlib 的路径：tools/align-core.rb 与 device/android/build-apk.sh 会到同一个目录里找，不用另指。
