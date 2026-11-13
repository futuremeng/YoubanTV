#!/bin/sh
# 1.0 的装机那一条命令（D93、docs/install.md §2）。
#
# 走的是四条走法里最后那一条——adb（前三条是人工：包工具 / U 盘 / 手机传包，见 install.md §1）。
# 这条脚本存在的理由不是「自动化」，是把装机那几步里**会做错的两件事**消掉：
#   一、忘了那两格授权——这台可能根本没有那一页可点（F33），忘了就是永远降着跑；
#   二、装上就算完——没跑设备自检，屏上说什么都不知道。
# 做不到的它自己打印做不到的那一句：这一台装不上 / 装上了但那格没给成，是两句话，不合成「装机失败」。
#
# 用法：sh tools/tv-install-1.0.sh --serial=192.168.1.44:5555
#       sh tools/tv-install-1.0.sh --serial=bc33c626 --skip-build
set -e
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
serial=''
skip_build=0
for a in "$@"; do
  case "$a" in
    --serial=*) serial=${a#--serial=} ;;
    --skip-build) skip_build=1 ;;
    *) echo "不认识这一项：${a}（用法：sh tools/tv-install-1.0.sh --serial=<序列号> [--skip-build]）" >&2; exit 2 ;;
  esac
done
[ -n "$serial" ] || { echo '要 --serial=<序列号>：adb devices 里那一串。网络 adb 写成 ip:5555' >&2; exit 2; }
command -v adb >/dev/null || { echo '这一步做不了：PATH 里没有 adb（先装 platform-tools）' >&2; exit 3; }

say() { printf '%s\n' "── $*"; }
die() { printf '%s\n' "装机没成：$*" >&2; printf '%s\n' '   这一条不算装好。上面那一句说了卡在哪一步，那一步之外的事没做。' >&2; exit 1; }

say '0/5 这台通不通'
# 网络 adb 要先 connect；USB 那一台 devices 里已经在。连不上不要往下走——后面的每一步都会误报成「这台不行」。
case "$serial" in
  *:*) adb connect "$serial" >/dev/null 2>&1 || true ;;
esac
adb -s "$serial" get-state >/dev/null 2>&1 || die "$serial 不通：先在那台电视的设置里把调试口打开（各家路径不一样，见 docs/install.md §1——那一段本家没逐台实测，不算事实）"

if [ "$skip_build" -eq 0 ]; then
  say '1/5 打内核与 APK（不用 Gradle：aapt2 → javac → d8 → 签名）'
  sh "$root/tools/build-core.sh" >/dev/null
  sh "$root/device/android/build-apk.sh" >/dev/null
fi
apk="$root/device/android/out/youban-tv.apk"
[ -f "$apk" ] || die 'APK 不在：device/android/out/youban-tv.apk（去掉 --skip-build 再跑一遍）'

say '2/5 装到这台（-r：原地升，账不删）'
adb -s "$serial" install -r "$apk" >/dev/null || die "$serial 装不上：这台可能禁装了第三方包。换 install.md §1 那三条走法，别在 adb 这一条上耗"

say '3/5 那两格授权（这两格是脚本给的——这台可能没有那一页可点，F33）'
# 不给就按最保守档降，不重试、不排队、不提示（ONBOARD-06）。这里打印的是「给成没有」，不是「应该给成了」。
for op in SYSTEM_ALERT_WINDOW GET_USAGE_STATS; do
  if adb -s "$serial" shell appops set com.youban.tv "$op" allow >/dev/null 2>&1; then
    printf '      %-20s %s\n' "$op" "$(adb -s "$serial" shell appops get com.youban.tv "$op" 2>/dev/null | tr -d '\r' | tail -1)"
  else
    printf '      %-20s %s\n' "$op" '这一台不给这条命令：降着跑，屏上会如实说是哪一档为什么（LAYER-08）'
  fi
done

say '4/5 起一次界面（让契约与那几份文件落到这台的应用目录）'
adb -s "$serial" shell input keyevent 224 >/dev/null 2>&1 || true # WAKEUP：屏睡了先戳醒，屏保也是深色画面（F15）
adb -s "$serial" shell am start -n com.youban.tv/.MainActivity >/dev/null
sleep 3

say '5/5 设备测试（8 步判定 + 15 步设备自检；这一步不算绿就不算装好）'
cd "$root" && ruby tools/tv-at.rb --serial="$serial" --only=COMMIT-11

printf '%s\n' '── 装完了。这三句是这一台现在的事实，不是承诺：'
printf '%s\n' '   · 屏上那一句「题在另一台上做」是这台答不了题的现值（D90）；装了绑到这一档的内容包就换回原来那一句。'
printf '%s\n' '   · 「请求播放器暂停」在本家两台是 0/20（F12），1.0 不把 focused 当默认档。'
printf '%s\n' '   · 开机自启那条通道在本家这台量不到（F3、F41），这一片不承诺「开机就自己在跑」。'
