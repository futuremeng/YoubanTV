# 清理清单（对照 StudyOnTV）

这一页只回答两个问题：哪些东西是绕弯子，删的先后顺序是什么。数字都是本机跑出来的，
命令写在每一行后面。 StudyOnTV 在本机 `~/github/futuremeng/StudyOnTV`，它的构建、测试、门禁都在本机跑通过。

## 现在每类东西多重

| 目录 | 行数 | 是什么 |
|---|---|---|
| `core/` + `device/` | 3,161 | 真正装到设备上的代码：Kotlin 内核 + Android 壳 |
| `model/` | 2,623 | 同一套判定的第二份实现（Ruby），用来当「规范」 |
| `tools/` | 5,701 | 门禁与脚本，其中 `run-fixtures.rb` 一个文件 2,212 行 |
| `fixtures/` | 2,533 | 838 条断言的数据 |
| `contract/` | 2,177 | 契约 JSON，里面还写着散文说明 |
| `spec/` + `docs/` | 4,400 | 规格条目与文档 |

一句结论：**装到设备上的代码 3 千行，围着它写的东西 14 千行。** 下面列的绕弯子全部源于这个比例。

## 838 条断言实际在测什么

```sh
ruby tools/check-assert-mix.rb
```

838 条断言展开成 981 个检查项（`value:` 里每个字段算一项）：

| 测的是什么 | 项数 | 占比 | 应该放哪 |
|---|---|---|---|
| 登记表常量、文档里的表、契约形状是否一致 | 403 | 41% | 一道「一致性检查」脚本 |
| 设备行为：事件、显示了什么、允不允许、生效与否 | 335 | 34% | Kotlin 的 JVM 单元测试 |
| 内核结论 `CommitState` 的字段 | 123 | 13% | 同上 |
| 来源是否只有一处、字段是否禁止出现 | 67 | 7% | 一致性检查脚本 |
| 判定字段（status / tier / mode / wording） | 38 | 4% | Kotlin 的 JVM 单元测试 |
| 其他 | 15 | 2% | 逐条看 |

**48% 在自查。** 一台设备的行为不需要近一半的断言在检查我们自己的表和文档对不对。

## StudyOnTV 的做法（可以直接学的五条）

| | StudyOnTV | 这个仓 |
|---|---|---|
| 构建 | Gradle 8.13 + AGP 8.13，一条 `make build` | 手搓 shell：`aapt2 compile/link` + `javac` + `d8` + `zipalign` + `apksigner`，还要手挑 kotlin-stdlib 路径 |
| 测试 | `make test` = Gradle 跑 JVM 单元测试（不起 Android） | 自建执行器：Ruby 跑规范模型，再逐个字段与 Kotlin 比（`make check` 里 88s + 62s） |
| 内核 | 一份 Kotlin | 两份：Ruby 规范模型 + Kotlin 内核，靠对齐门保证一致 |
| 门禁 | 5 道，每道一句话能说清 | 9 道（含新加的文风棘轮） |
| 文档 | 一个主题一个文件，最长 172 行；给 Agent 的操作单独一份 `LLM.md` | 文档里混着决策记录、实测记录、过程独白；`DECISIONS.md` 82KB |
| 脚本 | `scripts/` 1,074 行 | `tools/` 5,701 行 |

## 删的先后顺序

每步都要求：`make check` 绿、`git diff --stat` 只减不增（除了新写的测试），做完一步再看下一步。

1. **构建换成 Gradle**（学 StudyOnTV 的版本，缓存已有）。新增根 `settings.gradle.kts`：`:core`（Kotlin JVM）
   与 `:tv`（Android，无 AndroidX，保持 D9 的框架 Views）。删 `device/android/build-apk.sh`（约 90 行 shell）
   与 `tools/build-core.sh`。验收：`make build` 出 APK，`adb install` 装上，`ruby tools/tv-at.rb --serial=…`
   那 15 道自检全绿。
   **已做**（2026-11-13）：`:core` 已进 Gradle（`settings.gradle.kts`、`core/build.gradle.kts`、`make test`），
   字节码仍钉在 1.8（要进 d8）；契约文件声明为测试输入，改了 contract 测试不会 UP-TO-DATE。未做：`:tv`、
   `build-apk.sh`、`tools/build-core.sh` 都还在原位。
   **一个必须钉住的坑**（真机装机上量到的）：Gradle 默认写 `core/build/classes/kotlin/main`，而
   `build-apk.sh` 递归扫 `core/build/classes/**` 递给 d8 —— 同一份 `Kernel.class` 递两份，d8 只说
   「Kernel is defined multiple times」。现在 `:core` 的输出改到 `core/build/gradle/`，`build-apk.sh`
   开头加了一句守卫（扫到第二份字节码就红并说是哪一行）。本地 `make check` 当时全绿，只有走真机那一步才碎。
2. **纯逻辑测试进 `:core`**（学 `make test`）。把 161 条 `CommitState` 与判定字段断言变成 JUnit 参数化测试，
   数据仍读 `fixtures/*.yaml`。验收：同一批输入，Kotlin 侧跑出的字段与现在 Ruby 侧跑出的逐个相同。
   **已做**（2026-11-13）：`core/src/test/kotlin/com/youban/core/KernelStateTest.kt`，6 个 `@Test`。
   **一个形状上的阻碍今天才看清楚**：夹具的 `given: {watchedMs: …}` 是一套 DSL，不是内核入参；Ruby 侧把它
   翻译成事件流与方案。所以下一步不是给 Kotlin 加一个 YAML 解析器，而是先用那侧的翻译把 341 个 case
   导出成 (输入, 期望 CommitState) 的 JSONL，JUnit 重放它 —— 对齐就从单独一道门变成测试内部的一次比对。
   导出时顺便把两入口的默认对齐：`Main.run` 把 `carried` 默认成 true，设备入口 `Kernel.state` 读契约那格
   （false）——同一个 case 两边算的不是同一台设备。
3. **按簇下架 Ruby 规范模型**。每迁完一簇，`model/` 少一个文件、`run-fixtures.rb` 少一段。迁到行为断言
   （events / shown / allowed / applied）时同样进 JUnit。验收：每步 `make check` 的通过数写明「已迁 N 簇 /
   待迁 M 簇」，不许出现「两边都不跑」。
4. **对齐门删掉**（只剩一份实现，就没有可对齐的东西）。`tools/align-core.rb`、`make check` 里对齐这一步、
   README 里「341 case × 13 字段」这一行数字一起消失，换成「`:core` 单元测试 N 条通过」。kotlinc 的查找逻辑与
   `make setup` 同时删。
5. **一致性检查合成一道**：把 sameSource / absent / 常量表 / 文档表这几类（约 400 条）从夹具执行器里出来，
   变成一次脚本调用。`tools/run-fixtures.rb` 那 2,212 行了。
6. **反向依赖摆正**：现在模型去读 `docs/LAYERING.md` 的表格当准入门（`Core::Capability.scene_row_numbers`），
   代码读文档是反的。改成登记表在代码里，文档那张表由代码生成或与代码核对。
7. **`contract/contract.json` 里的散文搬走**（166 处违规都在 `x-note` 这类字段里）：契约只留数据，
   说明进 `docs/`。
8. **文档拓扑照 StudyOnTV 重排**：一个主题一个文件；`DECISIONS.md` 每条一句结论 + 指向主题文档，
   过程细节留在提交记录里；再补一份给 Agent 的 `LLM.md`（装机与授权那套命令，现在散在
   `docs/install.md` 与 `tools/tv-install-1.0.sh` 的注释里）。
   **已做一半**（2026-11-13）：`docs/DECISIONS.md` 已压成每条一句（82KB → 26KB，文风违规 305 → 26），
   细节回到提交记录与主题文档；写作规矩 `docs/WRITING.md` + 棘轮门已在 `make check` 里。未做：`LLM.md`。

第 1、2 步是加法（新构建、新测试），可以直接和现有门禁并存，做完才动第 3 步；第 3 步之后每一步都在删东西。

## 现在不能删的

- `fixtures/*.yaml` 这批数据本身：决策表是产品规则的唯一记录，删了就没人知道规则是什么。迁的是执行器，不是数据。
- `tools/probe-gate.sh` 与 `docs/facts/`：那是实测数据与门槛的一致性，真设备上的降级判定靠它。
- 真机测试：本环境有一台电视（`192.168.1.44:5555`）和一台手机（`bc33c626`），迁完之后每一步都要在真机上再跑一次。
