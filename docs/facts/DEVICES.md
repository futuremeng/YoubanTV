# 实机事实（现象 → 复核命令 → 结论）

写代码前先读这一页。规则：每条都必须能被复核命令重跑；结论只说做到了什么，不说"应该能"。
设备代号：`BOX-A` = 电视盒子（Android 5+，Amlogic，1080p，75 寸 / 3 米）；
`BOX-B` = 电视（Android 7+，厂商定制固件）；`PHONE-C` = 手机（Android 7.1 / API 25 / 骁龙 625）。

## F1 厂商固件会在重启时静默清掉悬浮窗授权

- 现象：重启后 `SYSTEM_ALERT_WINDOW` 由 `allow` 变回 `ignore`，应用外呈现静默失效，界面上毫无痕迹。
- 复核：`adb shell appops get <pkg> SYSTEM_ALERT_WINDOW`（重启前后各一次）。
- 结论：授权状态**必须**由能力登记表定期探测；降级必须画在应用画面上（F2）。升层文案要写明这条可能失效。

## F2 电视上几乎收不到通知

- 现象：通知栏在电视形态里基本不可用，靠通知提示「呈现已失效」等于没提示。
- 复核：装包后触发一次提示，看通知栏；对照 `dumpsys notification --noredact | grep <pkg>`。
- 结论：**每一层提示都必须有应用内替代**（常驻提示条或悬浮提示）；通知只是锦上添花，写进分层措辞规则。

## F3 开机自启的可靠通道只有一条

- 现象：开机广播在部分固件上根本不会为未运行应用拉起进程；手动 `am broadcast` 能让界面"点亮"，
  开机自启的判定只认**开机后 300 秒内**收到的广播。
- 复核：`adb shell dumpsys activity broadcast | grep BOOT`；对照应用内开机时间线。
- 结论：自启那一行**只报事实**（做到了 / 断在哪一条 / 该去系统里勾哪个开关）。厂商白名单里的
  「启用应用」实测有效（约 23 秒前台启动），归入 L5。界面按实测能力描述每一条。

## F4 Android 7（API 25）上现成姿态模型起不来

- 现象：`libmediapipe_tasks_jni.so` `dlopen` 失败，报缺 `strtod_l`。
- 复核：对每个候选 `.so` 取 `.dynsym` 里 `st_shndx==SHN_UNDEF` 的符号，减去本机 `libc.so` 导出集合。
- 结论：这类库是照更高 API 构建的，**manifest 的 minSdk 是声明，ABI 需实测**。运动计数走无模型信号，
  或换后端；**计次逻辑与信号源解耦**（摄像头 / IMU / 手动确认三条路共用同一入口）。

## F5 那台盒子的 load average 判读方式

- 现象：`load average` 常年 50–60，但 CPU 三四成到七八成空闲、`procs_blocked=0`、iowait 0–4%。
- 复核：`adb shell cat /proc/loadavg` 对照 `top`；D 状态的是厂商视频/显示内核线程。
- 结论：**不要拿 load 当"等机器安静"的条件**（等不到）。性能对比用帧计数与尾帧耗时。

## F6 帧流稀，小于帧代价的卡顿测不出来

- 现象：答题页定速按键一轮只有 30–40 帧，带不带重资源各三轮看不出差别。
- 复核：`dumpsys gfxinfo <pkg> --reset` → 定速按键 → 读计数。
- 结论：静态页面用 gfxinfo 的帧数判小卡顿无效；改用 Choreographer 回调自记帧间隔。
  资源装载的代价用包体与导入耗时度量。

## F7 Gradle Sync 会删掉不属于自己产出的文件

- 现象：随包资产放进被 `Sync` 的目录后，在干净工作树上构出的包**少了一个目录、包体小约 2MB**，
  而且构建"成功"——假通过。
- 复核：构完 `unzip -l app.apk | grep -c assets/<dir>` 必须等于预期文件数；比较包体大小。
- 结论：非产出资产放独立目录或改 `Copy` + 前置清理；**任何验证构包都要看目录命中数**，不看大小猜。

## F8 老库升级路径是全新装机测不出来的盲区

- 现象：新表建表少一列，全新装机一切正常，老库覆盖升级后第一条插入整批失败，只留一条失败记录。
- 复核：装旧版本 → 塞一条自定义数据 → `install -r` 新版本 → 查数据与失败事件。
- 结论：**建表语句必须单点定义**、列名由行对象的 `cells()` 单点提供，并用单测逐张核对；
  每次带 schema 变更的发版必跑升级演练。

## F9 观看距离决定字号下限

- 现象：75 寸 / 1080p / density 1.5 / 3 米下，13–16f 只有约 19–24′ 张角，坐远处读不动。
- 复核：`wm density` + 字号换算张角。
- 结论：电视端正文 ≥20f、说明 ≥18f、任何文字 ≥16f；新增文字必须用字号档位，不写裸字号（有门禁）。

## F10 设备级强制在厂商固件上的可达性

- 现象：设备管理员状态无法用 adb 证实；无障碍在部分固件上绑不上；设备所有者一般要求设备未初始化。
- 复核：`dpm set-active-admin` / `settings get secure enabled_accessibility_services`。
- 结论：设备管理员与拦设置在这批设备上做到一半是常态；本项目已把设备级强制从产品中移除（D23）。
  界面只描述这台设备做得到的能力，引导流程只请求达成当前层所必需的授权。
  设备可被随时卸载；需要物理停止观看时由 L5 承担。

## F11 改系统时间会刷新当天额度

- 现象：把时间调到明天，当天的账与约定线被重新起算（旧模型下表现为「当天额度重新发放」）。远程控制额外
  用开机经过时间核对，改表不能延长它。
- 复核：改表前后读状态。
- 结论：当日账侧要补一道完整性：持久化「见过的最大墙上时间 + dayToken」，往回跳不得重当天，
  往前跳需要单调时钟差值佐证才能滚动到新一天。

## F12 请求播放器暂停的响应率（两台设备已实测）

- 跑法与样本：[`PROBES.md`](PROBES.md) §F12；样本登记在 [`probes/f12.yaml`](probes/f12.yaml)；
  一致性与反造假由 `tools/probe-gate.sh` 守（来源不是 adb/manual 的样本不得抬默认档）。

- 实测结果（2026-11-09，本机 adb，`source: adb`）：

  | 设备 | 通路 | n | 响应率 | 默认档 |
  | --- | --- | --- | --- | --- |
  | Konka Android TV 9652（Android 9，自带播放器） | `KEYCODE_MEDIA_PAUSE` | 20 | 0% | ambient |
  | 同上 | `media dispatch pause` | 20 | 0% | ambient |
  | Smartisan OD103（Android 7.1.1，自带浏览器网页播放器） | `KEYCODE_MEDIA_PAUSE` | 20 | 0% | ambient |
  | 同上 | `media dispatch pause` | 20 | 0% | ambient |

  四行都先过了两道控制（时间码在走 + 静止区均值恒定），所以「没停」是结论，不是测量失败。

- **结论：这两台设备拿不到 `focused` 作默认档**，界面停在 `ambient` 并写明原因（`LAYER-07`）。
  这不是缺陷，是设计。
- 会话状态只能当旁证。两个方向都不可靠：这台 Smartisan 在预试验里发完暂停后 `dumpsys media_session`
  报 `state=2`（Paused），而画面里的 burned-in 时间码照走；正式四行样本里会话状态又一律读不到
  （自带播放器不发布 `PlaybackState`）。所以判据以画面为准，每轮额外记一笔「会话自称已暂停 N/n」作旁证
  （`PROBES.md` §F12、D44）。
- 不响应不是「某个键码没猜对」：这台电视对 `85 / 126 / 127 / 128 / 23 / 66 / 92` 与屏幕中心点按都无反应。
- **仍未测**：第三方播放器（两台设备各一轮）。电视端第三方 App 首页是广告轮播，进正片要账号与导航；
  手机端没有本地视频的 VIEW 处理器。下次真实观影时按同一脚本补测，不要拿估计值填。
- 仍未测：音频焦点丢失通路——需要一个能稳定抢走焦点的旁路 App，本机没有。

## F13 手机端姿态计次的可用性与误计率待实测

- 跑法与样本：[`PROBES.md`](PROBES.md) §F13；样本登记在 [`probes/f13.yaml`](probes/f13.yaml)（自检 + 对照两段）。
  本次两台设备都没测：没有可用的姿态通路，所以没有可对照的算法计数样本；不拿人工估计值填。
- **算法那一支已经落定**（`facts/DEVICES.md#F31`）：`Core::Sense.count` 一处判「这一下算不算一次」，
  数字来自契约 `sense.rhythm` + `sense.counting`。对照实验要数的是它的 `countedReps`，
  人工与算法逐次比对时看 `verdicts` 那一条序列。

- 待测：前置摄像头姿态计次在手机上的可用距离、光照下限、遮挡影响与误计率；与人工计数对照 ≥200 次，
  按项目（开合跳 / 深蹲 / 坐姿操）与机型分档。
- 复核：固定机位与固定节奏对照录制，人工计数与算法计数逐次比对；同时记录帧处理耗时与温升。
- 结论：在数据回填前，摄像头通道的默认值为关，界面按加速度计与手动确认两条路径描述（`SENSE-04`）。
  **本条不再阻塞默认值**（D36）：开启只看首次标定的自检门槛（连续 20 次误计率 ≤5%，`SENSE-02`），
  未达标就停在加速度计 + 手动确认，不卡住其他功能。
  无标记动作捕捉在临床量级存在系统偏差，本项目的用途限于计次与节律（`SENSE-03`、
  `research/MOBILE-COMPANION.md` §4）。

## F14 自带浏览器画不出网页里的中文（呈现通路，不是产品界面）

- 现象（2026-11-09，PHONE-C）：用 `tools/tv-present.rb` 把一块状态页推到手机自带浏览器，
  中文全是方块；指名包名 `-p com.android.browser` 并在页里 `@font-face` 引
  `/system/fonts/DroidSansFallback.ttf` 之后，只有开头几个字有字形，其余仍是方块。
  另外两次时序坑也在这里：不 force-stop 前台应用会看到上一轮的旧页面；force-stop 后立刻
  `am start` 会拿到白页。现在这条命令自己验：画面平均亮度（`signalstats` 的 YAVG）低于
  200 才算画出来了，否则直接报错，不出「已显示」。
- 复核：`ruby tools/tv-present.rb fixtures/day.yaml DAY-01 --serial=<手机> --shot=/tmp/x.png`
  然后看截图；对照 `adb shell pm list packages | grep browser`（这台机器上同时装了 Chromium，
  它会按同源策略挡掉 `file://` 页面里的字体引用）。
- 结论：**网页这条路只够验证「判定 → 落层 → 这一层该说什么」这条链，不能当设备端界面**；
  M3 的界面必须是 device/ 的原生 UI（用系统字体，不走这条路）。电视端见下一条（BOX-B 连网页都不接）。

## F15 这台电视不接任何网页：免安装的呈现只能走图片，而且黑屏会骗过亮度检查

- 现象（2026-11-09，BOX-B，Konka Android TV 9652 / Android 9）：
  `cmd package resolve-activity -a VIEW -t text/html` 解不到任何组件——自带的
  `com.giant.htmlviewer` 不接 `file://` 的 HTML；系统字体里也没有 `DroidSansFallback.ttf`，
  只有 `DroidSans*.ttf` + `NotoColorEmoji.ttf`，所以就算能开网页也是方块。
  能接的是 `com.bytedance.giant.gallery`（`image/png` ✓ 已解到）。
- 三个坑都实测踩过：① 电视会自己进屏保，屏保是深色画面，光看「画面变暗」会把屏保当成显示成功；
  ② 相册载入时是一屏黑 + 转圈，同样过不了「变暗」这一条；③ 灰度比对如果按 `txt:` 的
  `(n,n,n)` 格式解析灰度图，读回来全是空 → 差值恒为 0 → 黑屏也判「一致」。现在按
  `-depth 8 gray:-` 的原始字节读，并把这条踩坑写在代码注释里。
- 复核：`ruby tools/tv-present.rb fixtures/layer.yaml LAYER-07 --serial=<电视> --shot=/tmp/x.png`
  （它会打印「通路：image/png 交给 com.bytedance.giant.gallery」和灰度平均差；对不上就直接报错）。
  对照 `adb shell cmd package resolve-activity --brief -a android.intent.action.VIEW -t text/html`。
- 结论：在这台电视上，**免安装的呈现通路只有一条：本地图形 + 相册打开**；它验证的是
  「判定 → 落层 → 措辞」这条链，不是界面。要用原生界面必须装 APK → 需要 Android SDK
  （今晚 `dl.google.com` 不可达）。字形要用常规体：`45 Light` 这类薄体在 72px + 电视缩放下糊成重影。

## F16 adb 在这两台设备上能到哪、不能到哪（电视端设备测试的前提）

- 实测（2026-11-09，BOX-B 与 PHONE-C 各跑同一份 `fixtures/tv-device.yaml`，8 步全过）：
  - **能到的**：推文件、`am start -W` 打开、`screencap`、`dumpsys window` 看前台、读一手事实
    （`date +%s`、`/proc/uptime`、`persist.sys.timezone`、`wm size`、`dumpsys power` 的醒/睡）。
    这五项正好是内核要的时间输入（`probedAt` / 墙钟差 / 单调钟差）与呈现自证所需的全部。
  - **不能到的**：这台设备上没有任何组件认领我们的状态更新
    （`cmd package query-receivers -a com.youban.STATE` → 空），所以**遥控器按键现在没人接**，
    换页只能从 Mac 侧走 adb。要让遥控器能用，必须有 `device/` 的原生 APK。
  - **老设备的坑**：OD103 / Android 7.1 上 `resolve-activity` 对 `file://` 的 HTML 问不到组件，
    但 `am start -a VIEW` 打得开；而且此时 `mCurrentFocus` 是 `android`，真正在前台的是 `mFocusedApp`。
    只看前者会把确实打开着的应用当成没打开——通路探测现在两处都读，问不到就现场开一次，
    用「前台换了 + 画面是深的」认定这条通路真能用。
- 复核：`ruby tools/tv-at.rb --serial=<序列号> --facts`（打印上述事实与「输入通路」）、
  `ruby tools/tv-at.rb --serial=<序列号>`（跑清单）、`--only=LAYER-07`（跑一步）、`--cycle=3`（连播）。
- 结论：**adb 能承担调试与设备测试**——判定 → 落层 → 措辞 → 呈现这条链每一步都要自证；
  但它替代不了界面：输入、按键受理、焦点这些必须有原生 APK。M3 之前电视端的「测试」就是这条命令。

## F17 汉字这条：真正要记的是「我读截屏读错了」

**设备的回答（不看分辨率、不看字体名、不看肉眼）**：应用把这一屏句子里每个字单独画进 72×72 的小图、
比像素哈希，写回 `/sdcard/Android/data/com.youban.tv/files/youban-glyphs.json`：

```
{"distinct":14,"blank":"","font":"系统中文回退可用：NotoSansCJK-Regular.ttc"}
```

14 个 CJK/标点 → **14 种不同的图，没有一张是空白**。也就是说：这台电视一直在正常画中文，
我前面几轮写在文档里的「每个字都塌成同一个字形」是**我读低分辨率截屏读出来的**，不是设备的事实。
同样，那句「改了 `textAppearance` 就通了」也是同一类误读——它没有可复核的判据。

留下的真事实（都有字节级或机器判据）：

1. `javac` 必须带 `-encoding UTF-8`：那时 `classes.dex` 里的中文常量字节就是错的，这条查的是字节，不是眼睛。
2. 到达 TextView 的码位是对的：`youban-diag.json` 与文案逐位相同，且不含 U+FFFD。
   这台设备上有 `NotoSansCJK-Regular.ttc` / `NotoSerifCJK-Regular.ttc` / `SourceHanSerifSC-Bold|Heavy.otf`。
3. 屏幕上「哪个层、哪句措辞」由设备上的内核给：见 F19。
4. 广播带 JSON 字符串会被两道 shell 吃掉字符；`adb push` 出来的文件属主是 shell，应用读不到；
   事件账末尾的空行不是事件——这三条是这一晚真正的 bug，都不是字形。

以后中文这条怎么算验过（写死在这三条，别再靠我看图）：

- `probe text`：码位全是真汉字、没有 U+FFFD；
- `probe glyphs`：`distinct` 明显大于 1 且 `blank` 为空——**塌没塌由这条说**；
- 判定链正确性由设备清单那 8 步的「本地卡 vs 设备截图」灰度比分管（F15）。

顺带说清那条走不通的路：这台机器**没有单字面的中文字体**，汉字只在 `.ttc` 里，而选面的
`Typeface.Builder(String, int)` 在我们编译用的 android.jar 里没有。既然系统回退本来就画得对，
这一层就不干预了（代码里写明「不干预」，别再试第第四种字体）。

## F18 本地 ImageMagick 出图不是中文显示的验收依据

- 现象：同一份字体文件，`magick -font <ttf/otf> -annotate` 在 Mac 上把每个汉字画成同一个字形
  （DroidSansFallback 原文件如此，子集也如此），换 Mac 自己的 Songti/STHeiti 就正常。
  也就是说：本地出图只能验**英文与版式**，验不了中文。
- 复核：`magick -size 900x80 xc:#101014 -font <字体> -annotate +20+40 '还没有读到内核的结论' x.png`
  再用 `magick compare -metric AE` 与设备截图比——只能证伪「英文/版式」那部分。
- 结论：**设备端中文只能在这台设备上验**（截图 + 前台窗口确认）。写进 `tools/tv-at.rb` 的清单才算数，
  别拿本地图或 `fc-list` 推断设备行为。
## F20 设备测试的设备侧改走装了 APK 的那条：三个只在真机上才遇到的坑

设备清单那八步的「设备侧」以前是 Mac 画一张卡推到相册，同一台旧设备八步里只开得出四步屏，
而且它验的是 Mac 画的图。现在走 `tools/tv-app-state.rb`：把该 case 的事实灌进设备的事件账 →
设备上的内核算 → 读回结论逐字段比 → 屏上自证。**两台设备上 12 道全绿**（8 步判定 + 4 步自检）。

路上三个坑，都是「只在真机上」的那种：

1. **被 force-stop 的应用收不到广播**（Android 7 起）。所以要先 `am start` 把界面拉起来再灌事件；
   在那台旧设备上表现为账是空的、屏幕上是一句「还没到期」——看着像判定错了，其实是没进去。
2. **白屏要再试一次**：旧设备上 `mCurrentFocus` 写着 `android` 而真正在前面的在 `mFocusedApp`，
   只信一半就会拿到桌面那一屏白。现在是：亮度 >235 → 再戳醒、再拉起 → 第二次还白才算不过。
3. **空值的 extra 不能带**：`--es fieldKind ""` 在 adb shell 里直接抛 `IllegalArgumentException`，
   整条广播静默丢掉——那一晚「八条事件只落了两条」就是这个；没有空的字段就不带这个参数。
4. **广播是并发的，账不能「读全文 + 写全文」**：连着几条进来会互相覆盖。改成真正的追加流之后才对。
5. **「受理了的动议」要看是哪一种**：只看有没有 `MOTION_SETTLED` 会把「延一延」当暂停，
   COMMIT-04 那一步就从 due 掉回 honored。种类在 `fields.kind` 里，得跟着事件一起进账。
6. **中文标点不是坏字符**：自检那步把 `FF1F`（全角问号）当成「文本在途中坏了」误报过一次。
   现在只拦两类：`FFFD` 与控制字符。

## F19 结论是设备自己算的：事件进账，内核在包里跑，两端再逐字段比一次


免安装那条路（adb 呈现演练）之外，装了 APK 之后内核可以跟着包走：`core/` 用 kotlinc 编出来，
和 `kotlin-stdlib` 一起 d8 进同一个 dex（APK 0.60 MB），契约作为 `assets/contract.json` 随包带，
第一次起来解到应用目录给内核取那张层级表。界面上没有一条自己判层级的分支：读事件账 → `Kernel.state()` → 照着画。

- 事实来源是设备本地的 `youban-events.jsonl`（一行一条 JSON），不是别人算好推上来的文件。
  adb 只能往里追加事件：`am broadcast -n com.youban.tv/.StateReceiver -a com.youban.STATE --es kind WATCHED --es profile member:kid --el ms 3600000`。
- 实测：账里一条 `WATCHED ms=3600000` → 屏幕给出「超出约定时间。今天已按约定使用完。」，
  码位 17 个逐位对得上（`youban-diag.json`），字形自检 14 种不重复（`youban-glyphs.json`）。
- 设备把自己算的那份写回 `youban-state-out.json`；设备清单的 `state` 那一步把它读回 Mac，
  用同一份事件账喂 Ruby 那份规范模型，再按契约 `commitState.fields` 逐字段比：
  `state PASS 11 个字段与 Mac 上的规范模型逐位相同（overdue · L1.5）`。**这才是「设备在跑同一个内核」的证据**，
  不是「屏幕看起来一样」。反证过一次：把设备端 Kotlin 的 tier 写死成 L3 → 这一步立刻红（align 同时红）。
- 四个坑（都是这一晚真 bug）：`adb push` 出来的文件属主是 shell，应用读不到——要 push 进应用自己那个目录；
  广播带 `--es state '{...}'` 会被两道 shell 吃掉 `{},"`，看起来像广播不通；事件账末尾的空行不是事件；
  **契约是手拷进 assets 的**，改了契约忘了拷，设备上就带着旧那张表跑（align 绿、设备红）——
  现在打包脚本每次重新拷，应用每次起来也重新解一遍，不留旧副本。

## F21 缺约定这件事由内核在设备上说下一步，不靠界面猜；顺手补了「装了旧包」这个坑

- 设备上什么约定都没有（事件账是空的）时，屏幕上是这么写的：
  `nextAction = agreement`、`tier = L1`、常驻一栏 `还剩 30 分钟 · 约定：未签·按默认`，
  状态句仍是「今天已按约定使用。」——**缺约定不抢下一步、不抬档位、不弹窗**（AGREE-01、AGREE-04）。
  补一条签署事件 `am broadcast … --es kind PLAN_SIGNED --el version 1` 之后，
  同一台设备上立刻变成 `nextAction = None`，那一栏消失。**「初始化就是立约定」这条在真机上是个可翻转的开关**，
  不是一句口号。
- 有一条到期项要做时，`nextAction` 仍是那件事（quiz），缺的那份约定只多一栏常驻说明——
  这条也进了夹具（`fixtures/agree.yaml` AGREE-01 第 3 例），两端各自实现过。
- 第五个坑：**手机装的是旧包，8 步设备测试全红**，看着像内核少实现了一条规则。真相是设备端跑的是上一次
  编译的产物。现在设备自检多一道 `apk`：比设备上 `base.apk` 的 md5 与仓库里编译产物是否一致，
  不一致直接 FAIL 并说「先 install -r 再测」。反证过一次：往本地 APK 里塞一个文件不重装 →
  `apk FAIL 设备上装的不是这份编译产物（md5 不同）`。设备算不出 md5 时退到比大小，并说明退到了哪一档。

## F22 遥控器那一下终于进了账：按键 → 事件 → 设备上的内核重算

- 屏幕上挂着一条要受理的动议时（`CommitState.pendingMotion = {kind: pause}`），按确认键在真机上走出这条链：
  ```
  input keyevent 23
  → 账里多一条 {"kind":"MOTION_SETTLED","fields":{"kind":"pause","pauseMs":900000,"reason":"用遥控器受理"}}
  → 设备上的内核重算：status due·L2 → honored·L1.5，pendingMotion 变 null，
    状态句换成「暂停中：倒数已冻住，恢复后再继续。」
  ```
  设备测试第 6 道 `key` 把这条链钉住：受理前后各读一次结论，最后把设备上的账读回 Mac 喂规范模型，
  **13 个字段逐位相同**才算过。反证过一次：让按键不落账 → `key FAIL 确认键没落进事件账——按键不许只落回执`。
- 三条设计约束在这一步落了地：**按键不许变成回执、签到、第二次提醒**（没挂着要受理的东西时，账上一个字都不写）；
  受理要附的那句理由由设备写明来源「用遥控器受理」——遥控器打不出字，写明来源比编一句理由诚实；
  **婉拒在账上与未受理是同一件事**（D34），所以 BACK 键什么都不写。
- 顺手把两端一条规则的第三处补齐了：受理了的暂停此前在 Kotlin 那边从账里推、在 Ruby 这边从参数读——
  设备只带账本，所以 Ruby 也改成从 `MOTION_SETTLED` 推（`Ledger#accepted_pause`，COMMIT-07）。
  改之前那条 `key` 就是红的：设备上 honored·L1.5，Mac 那边还是 overdue。
- 写这道自检时踩到三个只在真机上才有的坑，都长一个样：**伪装成「内核没反应」**。
  1. `am force-stop` 之后应用处在 stopped 状态，广播被直接丢掉——**先起应用再广播**（F20 那条的下一层）；
  2. 广播用 `CLEAR_TOP` 起 Activity 时可以另起一个实例。按键落在旧实例上、它看的是自己那份旧结论，
     「按键像没被听见」。现在这份结论放在进程级（`static displayed`），按键读的就是屏幕上这一份；
     也不在按键那一刻重跑内核——账是追加式的，赶上一条写到一半的行会让内核读到断掉的一行。
  3. **`input keyevent 82` 是 POWER，是「切换」不是「唤醒」**：屏本来就醒着时它把手机屏按熄了，
     应用进 `onPause`，后面的确认键没人接，账上一个字都不写——看着像受理那条规则没实现。
     改用 `keyevent 224`（WAKEUP：只叫醒，不睡下）。电视上 82 一直没出事，因为它一直是熄屏状态。
- 这类坑的处理办法统一：**失败时把看到的原样贴出来**。现在 `key` 失败会带上前台窗口、
  按键有没有落 `input.json`、以及按键那一刻设备手里那份结论里的 `pendingMotion` 片段
  （`youban-settle.json`）。贴出来的东西比我的猜测便宜。

## F23 首启那六步在真机上走通了：确认键进流程，最后一屏写 PLAN_SIGNED

- 什么约定都没有时按确认键，设备上是这么走的（9 下确认键，其中一屏一步）：
  ```
  今天已按约定使用。 · 还剩 30 分钟 · 约定：未签·按默认      ← 起屏，下一步=立约定
  第 1/8 步 · 给这个身份起名字…（这一步没有要选的 · 遥控器打不出名字…）
  第 2/8 步 · 选这一档是谁（受众）：学龄                      ← ←→ 改这一项
  第 3–5/8 步 · 约定三段：每天使用时长 / 约定线 / 运动段起点
  第 6/8 步 · 时段与免题段（这一步没有要选的 · 遥控器改不好，按默认）
  第 7/8 步 · 这一档的委托强度：协商式
  第 8/8 步 · 双方签署 · 确认后写入这一份约定（v1）
  → 账里 {"kind":"PLAN_SIGNED","profile":"member:kid","fields":{"version":1}}
  → 下一屏：nextAction 归位，「约定：未签·按默认」那一栏消失，13 个字段与规范模型逐位相同
  ```
  设备自检第 7 道 `setup` 钉住这条链（`fixtures/tv-device.yaml`）：屏上问什么、有哪些可选，
  **必须**是设备上的内核从契约里给的——壳层一个字段名都不认（AGREE-05、D47）。
- 这一路挖出四个真 bug，都属于「契约改了、只有一边跟着改」那一类（D45）：
  1. **单位换算做了两遍**：契约 `agreement.defaults` 存的是毫秒，Kotlin 那边 `Day.defaultPlan`
     又乘了一次 60000 → 屏幕上「还剩 1800000 分钟」。Ruby 那边直接读毫秒，所以只有设备红。
     修法是单位只在契约那边定一次，两边不许各自换算。
  2. 设备端 `Kernel.state` 没把契约那张默认表垫在方案底下：新设备（没存过方案）算出
     `allowanceMs=0` → 「超出 0 分钟」。现在垫了，屏幕上写明「这台设备还没读到已存的约定，按默认跑」（AGREE-13）。
  3. 账还没有第一条时把 `null` 传给了 Kotlin 的非空参数 → 按确认键直接崩（`Parameter specified as
     non-null is null: Kernel.signingVersion`）。屏幕上只显示那句兜底话，病因得翻 logcat 才看见——
     现在交 `""`，并且壳层加了 `eventsOrEmpty()`。
  4. 契约 `agreement.fields` 里根本没有 `audience`（它属于身份那一层，`PROFILE-02`）→ 第二步 `getValue`
     抛 `Key audience is missing`。现在它带着 `kind: profile` 与三个可选值进那张表，签署那一栏也说明了它归谁签。
- 一个壳层的老毛病也被这一步抓到：`last` 是 JSON 布尔，而壳层那个 `field()` 只认字符串——
  「最后一屏」永远读成 false，确认键就在签署那屏上一遍遍「下一步」（第 10/9 步、第 11/9 步…）。
  现在按 `"last":true` 判。**这类"解析器只会读字符串"的坑，靠屏幕是看不出来的**，得把屏上那句原样写回文件读。

## F24 换这一档在真机上是一条事件加一组约定的加载：kid 签过的不算 dad 签的

- INFO 键开那一屏，名单是**从设备上的事件账里读出来的**（这一台见过谁来用），不是在设备上编名字（`PROFILE-01`）：
  ```
  换这一档 · member:kid → member:kid
    member:kid · 已签 · v3
    member:dad · 未签·按默认 · v—
  ←→ 选另一档 · 确认键切过去 · 返回不切
  ```
  切过去之后：账里落 `{"kind":"PROFILE_SWITCH",…,"from":"member:kid","to":"member:dad"}`，
  这一屏换成 `activeProfile=member:dad · nextAction=agreement · 约定：未签·按默认`——
  **另一档没签过，下一步就回到立约定**（AGREE-08、AGREE-09）。设备自检第 8 道 `switch` 钉这条链，
  最后把设备上的账读回 Mac 喂规范模型：13 个字段逐位相同。反证过一次：切换时不带那一档的签署状态 →
  `AGREE-09.3` 立刻红。
- 三处「只在一边」的真问题被这一步抓到：
  1. **签没签是按身份算的**：两端以前都是「账里有过 PLAN_SIGNED 就算签过」→ kid 签过，切到 dad 也显示已签。
     现在两端都按当前身份判。
  2. `changed` / `last` 这类**布尔**字段不能用只认字符串的 `field()` 读——一律退回兜底，
     于是确认键永远切不过去。同一个坑在「最后一屏」上已经犯过一次（F23）；这次补了 `flag()`，
     并写下：布尔有布尔的读法，别再拿字符串那把尺子量。
  3. 两端同源那条比对以前**不带另一档的方案**：设备切到了 dad，Mac 这边还拿 kid 存的那份算——
     那是比对器的错，不是内核的分歧。现在自检把设备上按身份存的那几份方案一起读回来喂给规范模型。
- 自检之间不许互相留残留：`switch` 会把「现在是哪一档」写在别人身上，`state` 就红了一道。
  现在 `state` 自己把输入摆回去。**「上一道自检改过设备状态」这一类，和旧包、熄屏那两类一样，会伪装成判定错了**（F20、F22）。

## F25 装包清单里那三条权限，一条都没在用；开机重探这一路不靠开机广播

- 翻开 `device/android/app/src/main/AndroidManifest.xml` 之前写的是三条：
  `SYSTEM_ALERT_WINDOW`、`FOREGROUND_SERVICE`、`RECEIVE_BOOT_COMPLETED`。
  对着源码 grep：**一条都没有被用到**——L2 那张卡的悬浮层还没做，后台常驻与开机自启这两条路压根不许有。
  这就是「权限声明比实现多」：装的时候看着一切正常，只是白要了三样东西，屏上完全看不出来。
- 现在清单里**一条权限都不声明**，每条权限的交代挪到契约 `devicePermissions`（用途、声明没声明、做了没做、依据哪条），
  并加了一道 `tools/check-manifest.rb`（已进门）：
  - 清单里每条 `uses-permission` 必须在契约那一处有交代，且 `declared: true` 才准出现；
  - 契约说该声明而清单没有 → 红；清单多出来 → 红（**双向**，一条不许多一条不许少）；
  - 清单里有 `<service>`、有 `BOOT_COMPLETED`、`allowBackup` 不是 `false`、或声明了定位权限 → 红。
  反证三处都红：塞回 `FOREGROUND_SERVICE` → 「声明了但实现还没做」；`allowBackup` 改 `true` →
  「这台设备上的账与约定不许备份到别处」；加一个 `<service>` → 「这台设备上不许有后台常驻」。
- **开机重探这条路改了实现方式，也写回规格**（`ONBOARD-07`）：不再依赖开机广播——
  每一次到前台都重跑一遍并把时间记进 `youban-probe.json`，开机后的第一次打开就是那一次重跑。
  开机不自启界面、不在后台探（契约 `devicePermissions.never`）。设备事实里带上
  `deviceProbedAt` / `deviceProbeAgeS`，「证据不过期」那一条看的是这个，不是广播。
- 顺手把 `--facts` 那句过时的话改了：以前它无论如何都说「遥控器按键现在没人接」——
  那是免安装那条通路的结论（F16），装了 APK 之后已经不成立。现在按装没装分开说。

## F26 写入口那四条规则原来散在四处：一处答之后，四处反证才全都咬得住

「谁来改这一份约定」以前是四处各写一点：契约 `writeGuards` 一句话、执行器里 `action_allowed`
的分支、`derived_values` 里的两个**常量**（`'writable' => false`、`'httpStatus' => 403`）、
以及夹具里各条断言各问各的。把常量当结论是这一轮最贵的一课：`PROFILE-02.3`、`AUTO-14.2` 那两条
**一直是绿的**——不是规则成立，是断言在跟常量比。把规则收进 `model/write.rb`（一处）之后：

- `通过 595 → 615`，`未支持 48 → 42`（Kotlin 对齐同时从 232 涨到 248 个 case）。
- 四条规则各自反证，各自有**独有**的用例：
  | 规则 | 独有用例 | 拆掉之后红的是 |
  |---|---|---|
  | 跨身份的写入不存在（带 `profile` 参数只许是当前档或 `none`） | PROFILE-10.1 | `allowed` + `httpStatus` |
  | 长期令牌只带读范围 | PROFILE-02.4、SENSE-06.4 | `allowed` + `httpStatus` + `rolesDerivableFromToken` |
  | 面板那一面只能查阅与修订 | PROFILE-05.3（**本人**从面板） | `writable` + `allowed` + `shown:[现值]` |
  | 一台设备同一时刻一个操作者 | PROFILE-10.4（另一个人站着直接改） | `allowed` + `httpStatus` |
  头两条一开始互相兜住——拆掉任何一条都是绿的。那就是同一类规则分两处的下场，已并成一条。
- 两条**没有独有场景**的分支被处理掉了：面板那一条补了「本人从面板」的用例（身份那两条对它都是过的）；
  「一个操作者」那一条补了 PROFILE-10.4。剩下的空分支不留——规范模型里不许有没人证明的分支。
- 生效时间也只由这一处答（契约 `agreement.signers` 那两张字段表）：全是自己那档的字段 → `now` +
  `PLAN_CHANGE`；掺了要双方签的字段 → `nextPlanVersion` + `PLAN_CHANGE`（AUTO-04）。
  以前这个问法在界面上、在断言里各猜一次。
- 顺带把 `writable` 这个键的意思定死：**当场生效**，不是「有没有权限」。掺共意字段的写入是合法的，
  但它是待签的修订，不是当场生效（AUTO-02.3 就是钉这一条）。
- 断言键也归位了一次：`endpoint` 以前同时答「出题走哪条路」和「这一次写的是哪条路径」——
  后者改名 `writeEndpoint`。一个键一个意思（D41、D45）。

## F26 邀请那三个数字以前不在契约里：三处 `notify = 'none'` 把它们盖住了

`SENSE-07` 那五条一直是「未支持」，原因不在规则不清，在**答题的人不在场**：执行器里有三处
`@extras['notify'] = 'none'`（动议未受理、动议已受理、截止未达成），它们答的是
「这一轮动作不推第二条」（D34），但同一个键被它们当常量占住，邀请那一档从来没被算过。

- 数字搬到契约 `sense.invite`：`quiet` 不主动邀请；`light` 每 30–50 分钟最多一条；
  `engaged` 每 20–30 分钟；单日 6 条上限；拒绝只让**本档内**不再邀请（不改档位、不减次数、
  不进任何「今天表现」的记录）。改这些数字要走变更条目（`SENSE-07`）。
- 判定只有一处：`Core::Sense.invite(tier:, declined:, today:)`。执行器那三处常量改成一句
  `@notify_suppressed = true`——**「这一轮不许推」是一个开关，不是一个答案**；
  档位那一边的答案仍由模型给。在场形态 `presence` 不进这一支（spec 明写无关；该档已于 `D79` 划出范围）。
- 三处反证各自红各自那条：把结果写死 `once` → `SENSE-07.1 / .3 / .5` 三条红；
  去掉「拒绝」这一支 → `.3` 与 `.5` 红；去掉「单日上限」这一支 → 只有 `.5` 红。
- 这一族闭上之后：`SENSE-07` 12 道全绿，全局 `通过 615 → 625`，`未支持 42 → 37`。

## F27 老人那几类动作项目的安全上限进契约；`fallbackApplied` 那个键差点被两处同时答

- 契约新增 `sense.exerciseSafety`：`safety` 是必填项（缺了**不是**按默认跑，是这一项无效、
  退回通用目标并把这件事说出来）；平衡与单腿类单次 ≤5 分钟、当日累计 ≤15 分钟；
  支撑物提示只说一次；达当日轮数上限后不再邀请（用的就是 `sense.invite.dailyCap` 那**一个**数字，不另立）。
- 判定只有一处 `Core::Sense.project(...)`，执行器只搬运：`SENSE-05` 四条从「未支持」转绿，
  全局 `通过 625 → 634`，`未支持 37 → 33`。
- 两处「同一个问题两个答案」当场现形：
  1. `fallbackApplied`：ONBOARD-09 那一条本来由出网降级那一路答，`refresh_project!` 无脑把
     `fallbackApplied => false` 写进 extras，把它**盖成假**了。现在项目这一路只在被问到时才答
     （`given` 里没有 `projectSafety` 就不动这个键）——没问就不答，比答错安静更重要。
  2. 当日轮数上限那里，`notify` 一边由模型的 `row['notify']` 答、一边由执行器的
     `@notify_suppressed = true` 答。现在执行器只读模型那一个。
- 反证四条各自红：缺 `safety` 当有效 → `SENSE-05.1`；上限翻倍 → `.2`；
  轮数上限的 `allowed` 拆掉 → `.3`；提示次数改成 0 → `.4`（`shown` 与 `promptCount` 一起红）。
  一处诚实交代：`.3` 的 `notify: none` 这半边**没有独有能力**——那个用例没给邀请档位，
  「没登记档位就不邀请」那条本来就答了 `none`。它有能力的半边是 `allowed: false`。

## F28 「实际应用了几个能力上限」现在由契约那张表答；两条一直没跑的用例现形

- `AUTO-01` 那三条问的是 `ceilingApplied: 0`。这一条以前谁都没答——它是「未支持」，
  因为**没有任何一处**知道「哪些字段算能力上限」。现在那一处是契约 `forbiddenFields.kinds.ceiling`，
  判定是 `Core::Enforcement.ceiling_applied(plan:, capability:)`：数一数这一次真正用上的上限类字段。
  代码里不许自己点这些名字——点成第二处不说，那些名字还会出现在 `model/*.rb` 里，
  把 PROFILE-01 那条「这些名字不该出现在代码与定义里」的 `absent` 断言弄脏（第一次就踩了这个）。
- 这张表**空着就是红**，不是退成 0：`raise '契约 …kinds.ceiling 没登记：这条结论答不出来，不许当通过'`。
  反证：往这张表里塞一个每个方案都有的字段 → `AUTO-01` 三条同时红；把表清空 → 直接炸，不看绿。
- 两条一直没跑的用例现形，两条的**期望自身不自洽**（不是模型错了）：
  `AUTO-01.1` 种的是「看 40 分钟 / 边界 45 分钟」，却要 `events: [OVER]`——按 `DAY-02`，
  没过边界写不出 `OVER`；而 `OVER` 又必然意味着 `overdue`，它同时断言 `status: due`。
  改法是让它真的越过边界（看 50 分钟 > 45 分钟），断言随之为 `status: overdue` + `OVER`。
  **这条用例真正要钉的是「协商式的边界是默认值不是上限」＝不阻断**，`blocked: false` 一个字没动。
  这种「整条一直没跑、期望互相矛盾」的用例，比红着的更贵：它看起来是绿的清单里的一行。
- 全局：`通过 634 → 640`，`未支持 33 → 30`。

## F29 夹具的「未支持」清到 0：706 条全部真的在跑；两处一直没跑的用例期望自相矛盾

这一轮把最后 30 条「未支持」一条条问到底，结论大多不是「规则难」，而是**没有人答这道题**：

| 那一题 | 以前怎么答 | 现在由哪一处答 |
|---|---|---|
| 邀请频率与打扰上限 | 三处 `notify = 'none'` 常量占着同一个键 | 契约 `sense.invite` + `Core::Sense.invite` |
| 老人动作项目安全上限 | 哪儿都不在 | 契约 `sense.exerciseSafety` + `Core::Sense.project` |
| 实际应用了几个能力上限 | 没人知道哪些字段算上限 | 契约 `forbiddenFields.kinds.ceiling` + `Core::Enforcement.ceiling_applied`（表空着直接 raise） |
| 谁来改这一份约定 | 四处各写一点，两处是常量 | `model/write.rb`（路径/跨身份/令牌范围/面板/操作者/生效时间） |
| 每次任务最多几题 | 上限从没进过模型 | `Core::Day.max_questions`（组数×每组，再被自管上限截住） |
| 收紧类什么时候生效 | 动议一律 `now` | 契约 `motion.tightening`（`planChange+tighten` → 次日；延一延当场） |
| 修订与「查阅更新说明」 | 动作键没人认 | `revision()` 一处：不改约定的修订走 REVISION，查阅走 REMOTE，都不装东西 |
| 计次的输入形状 | `rhythm` 动作没人接 | 契约 `sense.rhythm.fields` + `Core::Sense.rhythm_counted?` |
| 呈现档的字号与对比度 | 数字不在任何一处 | 契约 `profile.defaults.tiers/byAudience/ladder`（8 档阶梯、正文 ≥20f 是门禁） |
| 按受众的分支位点 | 那道 CI 门压根没写 | 代码里的 `audience-site:` 标记 + 执行器一处扫描（断言与门读同一处） |
| 两台设备的事件流 | `sessions` 只是被摆着 | 每段落成带 `device` 的 `WATCHED`，按段相加（PROFILE-04、DAY-04b） |

清的过程中值得记下的四类：

1. **常量当结论**（第三次撞上）：`writable`、`httpStatus`、`notify`、`stars` 都曾在 `derived_values`
   里是常量——断言在跟常量比，`PROFILE-02.3`、`AUTO-14.2`、`ASK-04.x` 这类一直绿。
   `stars` 这个键还同时答两件事（数量 vs 状态词），已拆：数量走 `value: {stars: N}`，状态词走断言。
2. **两条一直没跑的用例，期望自己打架**：`AUTO-01.1`（没越边界却要 `OVER`，又断言 `due`）与
   `PROFILE-06.1`（`effectiveGroups: 4` 其实是 `组×每题` 的数）✓ 按模型自身的规则摆正，
   每条都留下真正承重的那半边（`blocked: false`、「自己定的两档组数当场生效」）✓ 这类用例比红着的贵：
   它是绿清单里看着绿的一行。
3. **两处触发把不该改的条目打回待确认**：`memberAdded` 的模式 `*.agree.plan` 会把**别人那一组**
   已签的约定也重开（AGREE-08 明写一份不改另一组）✓ 现在「关于某个成员的触发只追加、不重开」。
4. **`probe_status` 里 `unknown` 与 `pending` 是两件事**（ONBOARD-06）：从没探过是 `unknown`，
   探过了不过/证据过期是 `pending`——后者走的是「重开那一条路」（`derive(reopened:)`），不改能力现值。
5. 扫描那条也踩了一次：窗口写成了 `lines[start, i]`（长度而不是区间），把后面某处标记当成了前面的标记，
   整片洗白 ✓ 反证「删掉一处标记」把它逼了出来 ✓

**现在的状态**：`合计：通过 706，失败 0，未支持 0`；Kotlin 对齐 261 个 case × 13 个字段；
两台设备各 8 步判定 + 8 道自检全绿。反证都跑过：删标记、加没标记的受众分支、上限截断拆掉、
收紧时机拆掉、`forbiddenFields.kinds.ceiling` 清空、`selfTestFailed` 重开拆掉、修订不写 REVISION。

## F30 L3 那一张在两台真机上落成了：截图拍不到这一层，依据换成窗口管理器

`device/android/app/src/main/java/com/youban/tv/OverlayCard.java` + 设备自检第 9 道 `overlay`，
两台设备各跑过（Konka TV / 锤子 OD103）。三条规则各有一处答：

- **装完默认不开**：`Settings.canDrawOverlays` 为假时连窗都不加（不是「加了被系统挡掉」）；
  记录里 `attempted` 与 `shown` 分开写，就是为把这两件事分得开——把那句判断拆掉，
  自检立刻红在「只靠系统挡着，代码自己没守」这一句上。
- **不进字幕带**：落点按 gravity 算准（`layering.overlay.subtitleBandPct` 一处给数），
  算出来越过上沿就宁可没有这一张，不显示成半个。把 gravity 挪到最底下，红在
  「授权后那一张没出来：落点进字幕带了」。
- **话是内核的**：交给视图去写的那一句从 `TextView.getText()` 读回来记着，
  与内核那句逐字比。在壳层给那句加个「（该抓紧了）」，红在「记录里是内核那句，交出去的却是另一句」。

三个只在真机上才遇到的坑，都伪装成「那一张没出来」：

1. **先前那句「这台电视 `screencap` 拍不到悬浮窗层」是我说错了**，这里收回。
   当时两张截图逐格一样，不是截图的问题，是**那一格根本没有画面**：窗口是在 `onStop()` 里用
   activity 的 context 加的，那时候 activity 的窗口令牌正在拆，窗口进了窗口管理器但
   `mHasSurface=false`——记录写着显示了，屏上什么都没有。改成 application context 之后，
   同一个比对立刻有数（整屏平均差：电视 1.42、手机 14.4；那张卡只占一角，所以电视的数小）。
   教训：**程序自己报的「显示了」不能当依据**，得看窗口管理器那一格（长这样——
   `Window #1 Window{c672f25 u0 Sys2038:com.youban.tv/com.youban.tv.MainActivity}`，
   2038 就是 `TYPE_APPLICATION_OVERLAY`，它带着 activity 的名字是因为窗口令牌挂在 activity 上
   （同一台手机 API 25 上那条是 `Sys2002:`，即 `TYPE_PHONE`；用 application context 加的那格
   直接写着包名，不带组件名）；再要求可见性字段成立——`mViewVisibility` 是 `View` 的常量，
   0 才是 VISIBLE，8 是 INVISIBLE。拿字符串前缀去比会把 `0x8` 当成 `0`，这一条把一次「其实没画出来」
   洗成了通过，直到把「换到别的应用后那一张还在不在」这条加上去才露出来（真实遮挡那条）。
   再要求可见性字段（`mViewVisibility=0` / `mIsVisible=true` / `mHasSurface=true`）里至少有一个成立。
2. **这条授权的时限在这台机器上被压到约 4 秒**（`appops get` 里写着 `duration=+3s876ms`，
   给它 `1d` 也照样压）——于是「那一张出没出」会变成看运气。自检的做法是**重新授权后立刻离开前台**，
   最多三次；三次都赶不上就如实报「这台设备留不住这条授权」，那是设备事实，不算通过。
3. **量到的落点不算数**：悬浮窗画在自己的坐标系里，`getLocationOnScreen` 给的是 (0,0)，
   等布局回调来改记录，自检那一次已经写完了——所以位置由 gravity 算，回调只用来确认量到过尺寸。

反证三条各自红（`--only=COMMIT-01`）：贴到最底下 → 落点进字幕带；不看权限 → 只靠系统挡着；
壳层自己加一句 → 交出去的话与内核不同。

## F31 计次那一条先有可复核的一支，再谈采样（SENSE-01、F13）

F13 的规矩是「先有可复核的计次算法，再拿人工计数来对照」——那一支以前不在任何一处，
所以采样一直动不了。现在它在规范模型里只有一处：`Core::Sense.count`（`model/sense.rb`），
数字全在契约：节律窗口与最小幅度用 `sense.rhythm` 那几个数，每个项目另补一条「幅度不够清楚」的线
（`sense.counting.byKind`：开合跳 4 / 深蹲 5 / 坐姿操 3），去重是「离上一次算过的太近就不算」
（`refractoryDivisor`）。三档判定与 `SENSE-01` 的措辞一对一：

| 判定 | 条件 | 后果 |
|---|---|---|
| counted | 周期在窗口内且幅度 ≥ 最小幅度 | 数进去 |
| ambiguous | 周期在窗口内、幅度在清楚线与最小幅度之间 | 不数，但给一次手动确认（`COMMIT-03`） |
| rejected | 周期越界，或幅度低于清楚线 | 不数也不提示 |

这一支**不写账**：传感器计次不兑换时长，入账仍走本人确认那一条（D24、AUTO-14）。
反证三条各自红：抬某个项目的清楚线 → ambiguous 那条红；`refractoryDivisor` 调大（等于不去重）→
「一次动作被切成两段」那条红；把节律窗口放到很宽 → 越界那条红。

踩到的新坑：**断言键没人接的时候，别在求值处补一个常量**。这次四条断言报「未支持：断言键 countedReps」，
缺的不是规则而是求值链末尾没有通用比较——现在键若在模型答出的 `derived` 里就走 `cmp`，
模型答不出来仍然报未支持（D41/D42 那条不变）。

## F32 按默认那一步得写明去哪儿改；首启那一套以前只有一边有

两件事一起补的：

1. **「按默认」不能只写「按默认」**。契约那一步多了 `where`（第 1 步：手机或另一台设备上的「这一档」那一页；
   第 4 步：手机上的「时段」那一页），屏上那句由 `agreement.ui.defaultsWhere` 拼（`{where}` 一处填充）。
   模型答 `whereStated` 这个布尔，夹具两条各答一面：第 4 步 `true`、要选的那一步 `false`
   （要选的步骤给的是现值，不问去哪儿改）。把契约里那个 `where` 删掉，`AGREE-05.1` 立刻红。
2. **首启那一套以前只有 Kotlin 一份**（`Kernel.setup/setupScreen/cycle`），Ruby 规范模型里没有——
   这正是 D42 要防的那种「规范只在一边」。现在 Ruby 有了 `model/agreement.rb`，
   `tools/align-core.rb` 除了 267 个 case × 13 个字段，还把六步摊出来的**每一屏**两边各算一次逐字比
   （两种方案：空方案与换成大人那一档）。反证：Ruby 这一边少拼那句「按默认 · 要改去…」→ 4 处不一致；
   Ruby 自己多加一句「顺手提醒一句：记得签」→ 16 处不一致。设备那一边也有对应一条：
   自检 `setup` 在走那六步时收每一屏的字，屏上必须出现 `ui.defaultsWhere` 那句，不然就红。

顺带把抬头改准了：那六步摊出来是 8 屏（一步一项），以前写着「第 3/8 步」是把屏数当步数（契约 `agreement.ui.header` 一处改）。

## F33 那一屏只读的条目在设备上有了；一条「绿着但没在看」的断言现形

`AGREE-14` 那屏（这一档现在按哪几项跑 + 这一份是谁什么时候签的）以前只在文档里。现在：

- 契约 `agreement.panel` 一处给全部字（标题、签过/没签那两句、行模板、`timeFields`/`units`/
  `trueWord`/`falseWord`、以及 `never` 那批不许出现的词）；Ruby `Core::Agreement.panel` 与
  Kotlin `Kernel.panel` 各实现一次，`tools/align-core.rb` 逐字比（签过的与还没签的两种账）；
  设备上一按 SETTINGS 键出那一屏，`tools/panel-from-events.rb` 是 Mac 那边的基准。
- 设备自检第 10 道 `panel` 一次问四件事：那一屏与规范模型**逐字相同**；屏上看得见的字里
  `never` 那批词一个都没出现；**开这一屏账里一个字没多**；界面上真正摆出来的码位里也没有那批词。
- 反证：契约「签过」那句里塞一个「催签」→ 红在「那一屏上出现了不许有的词」；
  壳层在那一屏末尾自己加一句「这一屏的完成度在别处看」→ 红在「界面上自己加了不许有的词」。

三条踩到的坑，都会伪装成「这条在看着」：

1. **`value: { branchInForbiddenSites: 0 }` 是一条绿着但没在看的断言**：`value:` 读的是方案里那个
   键（压根不存在，恒为 `nil → 0`），扫描抓到东西也不会红。改成顶层断言键之后，
   新加的一处未标记受众分支立刻让它红了。这类比红着的贵——它是绿清单里看着绿的一行。
2. **`dumpCodepoints` 只 dump 头 24 个码位**：那一屏有几行，壳层加在末尾的那句落在第 24 个之后，
   「界面上的字」那条扫描等于没扫。放到 512 之后反证才咬住。
3. **默认表与字段默认的顺序两边不一样**：Kotlin 的 `defaultPlan` 补了 `inSlot=true`，Ruby 那份没有——
   那一屏比出「当前是否在时段内」这一行一边有一边没有。把这条默认收进契约 `agreement.fields.inSlot.default`，
   两边都改成「先并字段默认，再盖那张按受众的表」，一位点一顺序（D45）。
4. 扫描的往回窗口原来是三行，函数里多写两行说明就把自己钉的位点洗没了（今天撞上了）；
   放到五行——「换个函数就藏不住」这条约束还在，排版不再能洗白。

## F34 动议那一路的历史挂在那一屏下面；两个只在真机上才露面的坑

`AUTO-03` 那句「两侧账本都留行、受理只发生在被请求方那一面」现在在设备上有对应的一屏：
它挂在「这一档现在按哪几项跑」那一屏的下半段（不另开一屏、不带按钮）✓ 种类的名字只在
契约 `motion.kinds` 那一处，四行句式在 `motion.history`（提出来 / 接受了 / 婉拒了 / 没人受理）✓
Ruby `Core::Agreement.history_lines` 与 Kotlin `Kernel.panel` 同源，`tools/align-core.rb` 逐字比 ✓
设备自检 `panel` 现在一次问五件：逐字相同、`never` 那批词不出现（屏上 + 界面上的码位）、
**开这一屏账里一个字没多**、四种结果各出现一次 ✓

两个坑都伪装成别的东西：

1. **`SETTINGS`(176) 在这两台设备上都不进 `onKeyDown`**——被系统吃掉了 ✓ 表现是「按键没人接」，
   和以前那几次「内核没反应」长得一模一样 ✓ 把没人认领的按键也记一笔试了一圈：
   182 / 174 / 175 / 123 能到 `onKeyDown` ✓ 176 / 134 / 166 到不了 ✓ 现在用 BOOKMARK(174) ✓
2. **`StateReceiver` 里手拼 JSON 多了一个引号**：`"profile":"member:kid""actor":"…","fields":{…}` ✓
   账里每一行都解析不过去 ✓ 屏幕上只剩「内核没跑起来：JSON 第 60 个字符应为逗号或右括号」✓
   而 `key`、`state` 那两道自检照旧绿——它们比的双方都是同一份解析失败后的产物 ✓
   教训：**拼字符串写账的地方要有自己的反证**；把 actor 那一段改成先拼 head 再并 fields ✓
   顺带一条：婉拒与接受是同一条 `MOTION_SETTLED` 靠 `accepted` 分 ✓ 「没受理」是另一条事件 ✓
   两边都要认 `false` 和 `0` 两种写法（设备曾把布尔按数字存过）✓

## F35 「划出范围」那一刀得跟着定义面走；`absent` 以前只收值不收键名

共看、在场提示、家人原话这三样划出范围（`D79`）的时候，端点、动议种类、枚举取值表、面板页表、
能力登记表都改了，文档也一并改了 ✓ 但 `enums.motionKind.quotaPerMemberPerDay` 里那一行
`"coWatch": null` **留着**——它既不在 `kinds` 里，也不在任何取值表里，grep 文档一个字都看不出来 ✓
契约里于是出现「一种不存在的动议，额度不限」✓

顺着这条去查执行器，挖出第二个坑，而且它更贵：

- **`absent?` 扫的是「定义面」文本，而定义面以前只收哈希的值、不收键名** ✓
  于是「`presence` 这个枚举不存在」这类断言**永远绿**：把那一档整块加回契约，键名仍然不在文本里，
  断言照旧判通过 ✓ 这条断言写了就没人看过它一眼——它当时正是 D79 四条里的一条 ✓
- 修法：定义面把**非登记处的键名**也算进文本（`x-note` / `note` / `spec` / `retired` / `forbiddenFields`
  那些仍然排除，否则退役登记自己会把断言顶红）✓ 改完**当场**抓到上面那条额度残留 ✓

教训两条：

1. 划出范围不是改文档：把名字在**定义面**里清干净，才有「它不存在」这种断言可言 ✓
2. 一条断言如果只查「文本里有没有这个串」，就要问一句**这个串本来会出现在文本的哪一侧** ✓
   键名那一侧以前是空的 ✓ 与 F33 那条「绿着但没在看」同一类：断言在，看守的位置不在 ✓

## F36 被桌面拉起来之后要把前台交回去：量的两个数是 190ms 与 287ms

电视端要做成开机启动的那一个 app（别的法子被固件锁死，用户实测），于是「打开就占全屏」这件事从
礼貌问题变成了**计时问题**：前台计时看的是「现在前面是什么」（`AUTO-11`），本应用自己占着全屏，
那条计时就一路看见自己（`LAYER-14`、D81）。

做法与量到的数（`probes` 里第 11 道 `startup`）：

| 设备 | 起来到交回前台 | 交给谁（包名由本机答） |
|---|---|---|
| Smartisan OD103 | **190ms** | `com.smartisanos.launcher` |
| Konka 55A60（`192.168.1.44:5555`） | **287ms** | `com.konka.livelauncher` |

依据用**窗口管理器那一格**（`mCurrentFocus` / `mFocusedApp` 里没有本应用），不用应用自己报的那句——
F30 那条教训在这里同样成立：那台机器上「写了显示记录」和「真画出来了」是两件事 ✓ 这一道里
`youban-startup.json` 只是**自证的一份**，红了不够，还要焦点那一格也红了才算。

三个只在真机上才露面的坑：

1. **`monkey -p … -c LAUNCHER` 第二次进来走的是 `onNewIntent`，不是 `onCreate`**（`launchMode=singleTask`）✓
   只在 `onCreate` 里设那个「从桌面来」的标记，第一次缩、第二次就赖着不走——现象是「有时缩有时不缩」✓
2. **`cmd package resolve-activity -c android.intent.category.HOME` 在两台设备上都回 `No activity found`** ✓
   命令行答不出桌面包名，于是这一条改由**设备自己答**（`@home` → 壳层 `resolveActivity`），
   测试里不写死任何一家的桌面包名 ✓
3. **`getLaunchIntentForPackage(桌面包名)` 返回 `null`**：桌面带的是 `CATEGORY_HOME` 那一项，不是 `LAUNCHER` ✓
   拉起的第二步改走 `queryIntentActivities(MAIN + HOME)` ✓ 只写第一步的话，指到桌面就是「这台设备没拉起」。

还有一条不是坑，是范围：开机启动这一条由**电视设置里的开机启动项**指过来——本应用**不声明
`RECEIVE_BOOT_COMPLETED`、不起 `<service>`**（`tools/check-manifest.rb` 那两条门守着，F3 那条重探规矩不变）。
被系统作为开机启动项拉起是合法形态；自己找路常驻不是。

## F37 角上那一块的帧与功耗：不画 0 tick / 2s，画着 5 tick / 2s

`spec/PET.md#PET-07` 那条要求先量后开。量法不是百分比：这台电视上老那版 `top` 没有 `-b`、各家列位不同，
`dumpsys cpuinfo` 在闲置时根本不列我们这一行——所以读硬事实：`/proc/<pid>/stat` 的 `utime+stime` 在 2 秒墙钟里
涨了几 tick（HZ 在这两台设备上没测，**不换算成百分数**；按常见的 100 tick/秒 看是「不到 3%」，那只是读法不是结论）。

| 设备（`Build.MODEL`，就是名单里的键） | 那一块不画 | 那一块画着（帧循环在走） |
|---|---|---|
| OD103（Android 7） | 0 / 2s | 4–5 / 2s |
| Konka Android TV 9652 | 0 / 2s | 4–5 / 2s |

两台都是**画着比不画多 4–5 tick / 2s**（跑两次取的两次读数，没写成单一个数）：两帧之间隔 1s，一次呼吸的位移只有 2px，没有入场动画（`PET-05` 那批不许有的东西）。
这条量完才把这两个机型放进 `contract.pet.appearance.measuredOn`——**名单里没有的机型仍然不画**，
新设备要先跑一次 `tools/tv-pet-probe.rb` 那条自检、把数记进本节，再进名单。

路上三个真 bug，都是这条自检抓的：

1. `OverlayCard.show()` 把 `petShown = petName` 写在 `hide()` **之前**，`hide()` 又清空那三个字段——
   画面上有那只，记录里说没画。**记录比画面先说谎**，比没记录更坏（`refuse` 那一条的同一家族，F30）。
2. 那条记录是拼字符串拼出来的，参数排错过一位：`petRect` 落进了 `petWhy`。改成那三项由持有它们的
   `OverlayCard.petRecord()` 自己拼，调用处不再排参数。
3. `petWhy` 里带着一行栈的换行进 JSON 字符串，读回来是 `null`——自检于是报「没读到记录」，把病因遮掉了。
   `quote()` 现在管控制字符。

## F38 这三块全屏屏原来是一条 FrameLayout 叠放，窄屏上会盖住——bounds 量得出来

**设备的回答（不看像素、不看肉眼）**：`dumpsys activity top` 里那四块 view 的边界。
改之前，在 1080×1920 的手机上（serial `bc33c626`）：

```
badge    192,192 - 888,430
sentence 192,192 - 888,1506      ← 顶和 badge 同一格
foot     192,806 - 888,1010      ← 落在 sentence 里面
panels   192,1246- 888,1454      ← 落在 sentence 里面
```

**为什么**：`res/layout/status.xml` 是一个 FrameLayout，四块各自 `layout_gravity`；正文那一块
`width=match_parent height=wrap_content gravity=center_vertical`——**内容一长就把另外三块盖住**。
内核那句话在 44sp 下排 12 行时就是这么长（旧截图实测 12 行）。
所有门当时都是绿的：设备自检比的是**文本**，不是这几块的边界。

**改法**：一条竖链（badge → 正文 → panels → foot，正文装在可滚的容器里），字号按屏分两档
（`values/dimens.xml` 小屏、`values-sw600dp/dimens.xml` 大屏），读不完时在 foot 补一句
（话在契约 `deviceScreen.overflowNote`，不在 Java 里编）。第 13 道自检量两屏的边界两两不叠，
并读应用回写的 `youban-screen.json`：能滚就要有那半句，不能滚就不许有。

**现值**（两台，2026-11-11）：`{"scrollable":false,"noteShown":false}` ——**两块屏都装得下**，那半句一次没出现过；
它是窄屏的兜底，不是这两台的现值。反证：把那条链改回叠放，自检红在
「只读那一屏：sentence 与 panels 在竖直方向叠了 76px；sentence 与 foot 叠了 4px」。

## F39 手机上这一屏的中文全是同一个缺字字形——F17 那条「我读截屏读错了」不成立

**设备（Smartisan OD103，serial `bc33c626`）的回答**：把截屏存到设备里再拉回本地、按**原分辨率**读
（不缩放），这一屏每个汉字都画成**同一个缺字字形**，拉丁字母与数字正常（`7:26 PM`、`L1.5`、`NotoSansCJK-Reg`、`.ttc` 都读得出来）。

**同一时刻三条内部证据都是绿的**：

| 证据 | 现值 |
|---|---|
| 到达 TextView 的码位（`youban-diag.json`） | `8d85 起 51fa 来 7ea6 约 5b9a 定 65f6 时 95f4 间 3002 。…` ——**真汉字**，不是乱码 |
| 离屏小图（`youban-glyphs.json`） | `{"distinct":14,"blank":""}` ——14 种不同字形、没有空白 |
| 把离屏的画笔换成屏上那块 TextView 的画笔（`paint.set(getPaint())`） | 15 种，答案没变 |

**为什么这不是「截图读错」**：码位是真汉字、字距按内容宽度量得出、同一份字符串**离屏画得出而屏上画不出**——
差别在渲染通路，不在文本。把整屏缩到 760px 再读会把小字读成一排方块，那是**另一种**错（F17 那次就是这么错的）；
原分辨率下这两件事现在分得开。

**这条现在是红的**，而且**没有一道自检能证「屏上是真字形」**：`glyphs` 量的是应用自己画的小图（那条通路有中文回退），
`layout` 量的是边界与行数。已知没用的两条：随包带单字面 TTF（F17）与 `android:fontFamily="sans-serif"`
（2026-11-11 实测，屏上照旧）。**没有猜的第三条**——下一步要先把「屏上那条通路」变成可测的东西，再谈修。

## F40 这一台的观看时长：这台自己算得出的事实只有一条——前台交接那一段

1.0 的第四条口径是「设备内记事件流」，但这条一直是半条：`WATCHED` 只能从调试口的广播打进来
（`StateReceiver`），设备自己不动就谈不上拿回家能用。这台设备上到底有几条路能自己算出「看了多久」，
是拿两条探针量的，不是坐在那里想的。

**① 前台交接那一段——算得出（`probes` 里第 10 道 `watchsettle`）**

| 这一段怎么走的 | 账上 |
|---|---|
| 从这一屏打开那一个 app，在那边待一段，再回到这一屏 | **一条 `WATCHED`**，`actor` = `device:handoff`，`ms` 由单调钟量出（本次 6893ms） |
| 不按这一路走：直接按 `HOME` 走开，再回这一屏 | **一个字也没多**（前后事件条数相同） |

口径因此是「**从这一屏打开的那一个 app 那一段**」，不是「电视开着多久」。这条口径要说白：
不经过这一屏的那一段，账上就是没有——写在 `contract.deviceWatch` 一处，两个内核与只读那一屏都从这一处取（`DAY-11`、D89）。

**② 音轨那两条读数——这台量不出来，所以不作判据**

两边对采（应用侧 `AudioManager.isMusicActive()` 每秒一行，adb 侧 `dumpsys audio` 里带 `USAGE_MEDIA` 的轨在不在
started/running），同一台同一时刻：

```
ruby tools/tv-watch-probe.rb --serial=192.168.1.44:5555 --seconds=24 --phase=tone
阶段 tone · 采 24 秒
  应用侧 25 次里 1 次在放 · adb 侧 24 次里 0 次在放
```

自己放一段音都读不到，放片子更读不到。**这条如果拿来当「在看」的判据就是猜**——所以那一段用 ①，
这条只当眼睛留着（`tools/tv-watch-probe.rb`）。这一条与 F12 是同一规矩：量到了才改默认。

**③ 结算用的那个钟含不含深睡——这两台量不出来，记待实测**

`/sys/power/suspend_stats/total_sleep_time` 在这两台上不存在；`/proc/uptime` 的首字段就是墙钟起算
（`6374.98` ↔ `up 1:46`，第二个数才是 idle），所以拿它对不出深睡那一段。1.0 那句因此只写
「从这一屏打开的那一段」，**不写「醒着的那一段」**——量不到的东西不许写成已经算了。

**路上那个红，根因是「回来就是一次新的 `onCreate`」**：交出去那一步（`maybeHandBack`）最后 `finish()` 了
上一个实例，所以从那一台应用回到这一屏走的是一次全新的 `onCreate`；而 `onCreate` 里有一句
「新一次起来，上一段那一份不算」（`clearHandoff()`），把还没结算的那一份擦掉了——`onResume` 里的
`settleHandoff()` 后面读到的是空。两台设备同一道同一句报错（`那份读不出：cat: …/youban-watch-settle.json`），
而这不是环境问题：**反证**是把那一句放回 `onCreate`，`watchsettle` 立刻红；拿掉就绿。改法是结算只在一处
（`onResume`，先于任何新的交出），`onCreate`/`onNewIntent` 那两处只留说明不清。

另一条只在真机上才露面的：**那一份要落在文件里，不能落字段**——在那一边待着的时候本应用可能被收回，
回来时是新一个实例，字段就是空的，那一段就悄悄没了。不用前台服务、不后台轮询（`D25`、F25）。

**两条跑法上的账，得说清**：

1. **跑一轮自检会给这台的账添上几段**。`startup` 那一道也会交出去一次（那就是它的验收），那一段在
   下一次回到这一屏时结算进账——口径上它确实是「从这一屏打开的那一段」，但看「今天看了多久」那行时
   会把自检的时间算进去。验收前先清账（`rm` 那个事件账），或者把这几段算进预期。
2. **量具自己也会错认一次**（在手机上）：那一道原先拿 `tail -3` 里**第一条**交接那一种与结算那一份比，
   而上一道自检留下的旧一段刚好坐在末尾三行里——ms 5162 对 7017，红了的是量具不是设备
   （电视上一切正常，又是「一台绿一台红」那种分布）。改成比**最后**一条，两台各跑各绿。
   这一条与 F30 同一个教训：读回来比的那一个要拿准是哪一条。

复核（两台各跑一次，先 `keyevent 224` 唤醒）：

```sh
sh device/android/build-apk.sh && adb -s <序列号> install -r device/android/out/youban-tv.apk
ruby tools/tv-at.rb --serial=<序列号> --only=LAYER-07   # 看 watchsettle 那一道
adb -s <序列号> shell cat /sdcard/Android/data/com.youban.tv/files/youban-watch-settle.json
adb -s <序列号> shell tail -3 /sdcard/Android/data/com.youban.tv/files/youban-events.jsonl
```
