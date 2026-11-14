# 现状（2026-11-13）

这一页只写**现在跑出来的数**和**跑法**。清理方向看 [`CLEANUP.md`](CLEANUP.md)，决策看
[`DECISIONS.md`](DECISIONS.md)，写作规矩看 [`WRITING.md`](WRITING.md)。数字由 `tools/check-docs.rb`
与真跑结果核对，对不上就红。

## 跑法

```sh
make setup      # 一次：把 Kotlin 编译器放到 ~/.cache/youban-kotlin
make test       # 内核纯逻辑单测（Gradle :core:test，JVM，不起 Android）
make check      # 全部本地门禁，约 4 分钟
make prose      # 文风违规数（棘轮，见 WRITING.md）
ruby tools/check-assert-mix.rb   # 838 条断言各自在测什么
```

`make check` 各段实测（本机 macOS，2026-11-13）：

| 段 | 命令 | 用时 |
|---|---|---|
| 契约与夹具引用 | `sh tools/check-contract-refs.sh` | 4s |
| 装包清单 / 设备清单 / 内容包 / 探针门槛 | `ruby tools/check-manifest.rb` 等 | 各 <3s |
| 夹具断言 | `ruby tools/run-fixtures.rb` | **88s** |
| 内核编译 | `sh tools/build-core.sh` | 6s |
| 两个内核逐位相同 | `ruby tools/align-core.rb` | 62s |
| 内核纯逻辑单测 | `make test`（Gradle `:core:test`） | 10s（产物未变时 UP-TO-DATE） |
| 文档新鲜度 | `ruby tools/check-docs.rb` | 4s |
| 文风棘轮 | `ruby tools/check-prose.rb` | 1s |

## 现在的数

| 项 | 数 | 怎么核 |
|---|---|---|
| 夹具断言 | 838 通过、0 失败、未支持 0 | `ruby tools/run-fixtures.rb` |
| 两个内核逐位相同 | 341 个 case × 13 个字段 | `sh tools/build-core.sh && ruby tools/align-core.rb` |
| 内核纯逻辑单测 | 6 个 `@Test`，跑 `Kernel.state` | `make test`；入口是 Gradle，不是 `tools/build-core.sh` |
| 设备测试清单 | 8 步判定 + 15 道自检 | `ruby tools/check-tv-list.rb`；跑要连真机 |
| 代码行数 | 装到设备上的 3,161 行；围着它写的 14,308 行 | `docs/CLEANUP.md` |
| 断言构成 | 981 个检查项：496 个测设备行为，470 个（48%）测我们自己的表和文档 | `ruby tools/check-assert-mix.rb` |
| 文风违规 | 2,695 处（基线，只准降） | `make prose` |
| 界面上真的有的 | 只读状态屏（`AGREE-14`）；面板 12 页推到 2.0（D80） | `contract/contract.json` |

连着的真机：电视 `192.168.1.44:5555`（Konka Android TV 9652，Android 9）、手机 `bc33c626`
（Smartisan OD103）。`make check` 不含真机，走 `sh tools/tv-install-1.0.sh --serial=…`
（[`install.md`](install.md)）。

## 2026-11-13 修掉的六件事

共同点：门禁是绿的，但它没在看要守的东西。每条都补了一个可复核的测试，写法是「把什么改成什么，哪条应该红」。

1. **`make check` 跑不完，所以红着的断言交进过仓。** 夹具那一段原本要 **15 分钟**（838 条断言平均一条
   1.1 秒），没人跑到尾，`LAYER-12.2` 就是这么带着红进来的。慢的原因：`World#lookup` 每读一个键就重建
   一次登记表读数（四百多个键，其中六七次要全量扫 9,562 道题的包），跨身份重算再把它乘五六十遍。
   改成每个 World 算一次，包那几张表（年级判定、可出题池、大纲行）按包算一次 → **88 秒**。
   测试：改前改后逐簇比对通过数，除了下面第 4 条那处差异，其余一字节不差。
2. **「两个内核逐位相同」这道门红不了。** `tools/check-fixtures.sh` 收口写成
   `ruby tools/align-core.rb | tail -1`，管道的退出码是 `tail` 的。测试：把 `core/build/classes` 整个搬走 →
   改前脚本退 0，改后退 1。D53 记的那次检查是直接跑 `align-core.rb`，所以没撞上管道这一面。
3. **编译器在 `/tmp`，重启就没**，而 `make check` 原先把编译排在最前，编译器一缺，838 条夹具一条也跑不到。
   现在按 `KOTLINC=` → PATH → `~/.cache/youban-kotlin/kotlinc` → `/tmp` 顺序找，装它一条命令 `make setup`；
   门序改成纯文本与纯 Ruby 那六道先跑，缺编译器只挡编译那一步。
4. **同一个数钉在两处，漂了没人响。** `fixtures/layer.yaml#LAYER-12` 钉着「场景表 20 行」，D79 删了
   18、19 两行之后 `docs/LAYERING.md` 是 18 行，这条断言就红了。把 20 改成 18 只是等下一次漂，所以改成：
   行号只在 `docs/LAYERING.md §2` 出现一次，准入门按行号在不在判（`Core::Capability.scene_row_numbers`），
   夹具不再抄数。同时修掉一个真错：原先判「行号 ≤ 行数」，行号不连续之后登记在第 20 行那项会被误判成没占行。
   测试：删 `docs/LAYERING.md` 的第 17 行 → LAYER-12.2 两条红；加回来 → 绿。
   这条断言以前只是抄了一个数：`gate_ok?` 看的是能力登记表而不是那张表，spec 里「场景表是准入门」这句话
   在模型里没有任何代码走。
5. **每打开一次内容包在 `$TMPDIR` 留一个 6.8MB 目录。** `Core::Pack.open` 用的 `Dir.mktmpdir` 不带块，
   没人收尾，本机积了 903 个、6.1GB。改成用完即删，那批目录已清，仓内文件一个没动。
6. **文档门自己会空转。** `tools/check-docs.rb` 拿 `git ls-files` 不看退出码，git 列不出文件时链接与路径
   那两项就是「0 处都指得到」而绿。测试：把脚本放进一个不是 git 工作树的目录跑 → 退 1。CI 每一步早就带
   「扫到 0 个文件就红」的守卫，这一道是漏下的。顺带修一个同类小坑：macOS 自带的 bash 3.2 会把紧跟中文的
   `$status）` 连第一个字节读进变量名（报 unbound variable），脚本里那几处加了花括号。

## 还欠着的（不写成已做）

- 真机测试：2026-11-13 在手机 `bc33c626` 上跑完一轮 `sh tools/tv-install-1.0.sh --serial=bc33c626`：
  14 道绿，`probe:layout` 红——角上那一块与角标左右叠在同一格里，那是 D94 写明「未落：真机自检改成量
  这一角（现红）」的那一项，不是今天改坏的（今天没动布局代码）。电视 `192.168.1.44:5555` 今天读到了一半：
  `--facts` 通（Konka Android TV 9652 / Android 9 / 1920x1080 / `inputChannel: apk`），之后的装机那一步
  网络 adb 连不上（ping 也不通，估计进屏保了），脚本按规矩停在第 0 步。
- 面板 12 页的编辑界面、L3 授权入口、其他身份的录入：推到 2.0（D80）。
- 手机端（`docs/MOBILE.md`）与 `panel/`：还没开工。CI 每一步都带「扫到 0 个文件就红」的守卫，就是为了
  不把「什么都没扫到」念成绿。
- 本机跑的是系统自带 Ruby 2.6（已 EOL）。仓里的代码按它写，没用 3.x 语法；换 Ruby 先跑 `make check`。
- 两条入口对「这台带不带题库」的默认不一样：设备入口 `Kernel.state` 读契约 `contentPack.onDevice.carried`
  （现 false），`Main.run`（夹具与对齐走的那条）默认 true。两边算的不是同一台设备。两边各自有代码注释记着
  （`core/src/main/kotlin/com/youban/core/Main.kt:111`），现在 `KernelStateTest` 把两种各钉一例；
  真正抹平是 [`CLEANUP.md`](CLEANUP.md) 第 2、3 步顺手要做的事。
- 夹具那 88 秒里还剩登记表的一次构建（约 160ms 一次，多数是 `begin/rescue` 长条目）。再快一个量级要把它
  改成按需取值，那是结构调整，属于 [`CLEANUP.md`](CLEANUP.md) 第 3、5 步的范围。
- 文字：2,695 处代称与过程独白由 `tools/check-prose.rb` 记着，只准降。最重的三个文件是
  `docs/facts/DEVICES.md`（380）、`MainActivity.java`（218）、`tools/tv-at.rb`（207）。
  `docs/DECISIONS.md` 已从 82KB 压到 26KB（每条一句结论，细节回到提交记录），305 处违规降到 26。
