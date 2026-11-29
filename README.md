<!-- repo-class:start -->
> Repo class: B (public snapshot, read-only for outsiders). Measured 2026-11-29: public face is 15 commit(s) behind HEAD (last commit 2026-11-11). Nothing published shows current behaviour until the next push; do not judge behaviour from any published HEAD.
> Faces: https://github.com/futuremeng/YoubanTV
> Policy: jiulu-knowledge / Strategy / repo-split-convention.md
<!-- repo-class:end -->

<div align="center">

# 有伴 · YoubanTV

### 一台电视，三代人各有时段

**时间由设备数，约定由全家定。** · Android 电视 / 平板 / 手机，不需要自建服务器

</div>

---

## 这是什么

一家人共用一台电视或平板。有伴把它变成一条写得清楚的约定：**每个人每天看多久、什么时段看、
该做的事是什么**，这些都显示在界面上。

- 每个身份有自己的题库、知识大纲、运动项目和约定线；切换身份就换内容。
- **一台设备只记自己的账**：当日时长只算本设备上的事件，不把电视和手机的时段相加（`DAY-10`）。
- 约定由三部分构成：按约定无需做题的时段、做题时段、运动时段。时段规则按身份生效。
- 做题有两种形式：`focused`（暂停当前内容，答完恢复）和 `ambient`（边看边做，题目出在角落浮层）。
- 手机端是完整的陪伴端：看自己那份约定、接收动一动的邀请（[`docs/MOBILE.md`](docs/MOBILE.md)）。
  共看安排、在场提示、家人原话送达这三样**不做**（`AUTO-17`）。
- 对别人状态的改变一律是**动议**：提一条，对方在自己的界面里受理一次才生效；没受理就不生效（`AUTO-16`）。
- 题库、时长账本、答题记录都存在被控设备本机。联网只发生在持监护人凭据（`keyHolder`）显式开启的四条路上
  （[`docs/PRIVACY.md`](docs/PRIVACY.md)）。
- 现阶段**私域**：不分发、没有公开下载与托管服务、没有第三方统计。是否公开是独立决策（D29、D30）。

界面现在真的有的：**开机后的只读状态屏**（列出本设备的约定与状态，打开它不写账，`AGREE-14`）。面板的 12 页
编辑界面推到 2.0（D80）。

## 四条产品约定

1. **结论可解释**：每次显示都给「哪一条约定 + 差多少 + 下一步」；全家人看同一份账本；收紧的改动在下一次
   签署前不生效。
2. **执行方式是可替换的适配器**：内核输出 `CommitState`（守约 / 该做了 / 超时），`enforcement` 按层显示。
   没达成约定的结果是记录与补做；做题和运动的完成不兑换时长，只入账。
3. **默认停在最软的够用层**：没有到期项时只显示状态（常驻提示条 + 角标，L1.5）；有到期项时显示档随强度档取
   默认值（陪伴式 L3 / 协商式 L2 / 自管式 L1）。层号是 `L0 / L1 / L1.5 / L2 / L3 / L5`，只描述侵入度和
   显示时机（[`docs/LAYERING.md`](docs/LAYERING.md)）。需要物理停止观看时，用家庭自己配置的插座 / 切换信号源 /
   路由器时段（L5）。应用可以随时卸载，关于页写明这一点。
4. **伴 = 同伴**：默认只取「当前内容是否受控」这个布尔值和时长。开启伴看上下文（默认关）后额外取一条前台
   窗口标题，只在内存里用于出题。

## 现在的真实数字

<!-- 门禁数字：这一行是给 tools/check-docs.rb 读的，上面的表是给人读的；改数字两处一起改 -->
数字：夹具 838 通过 0 失败 0 未支持；对齐 341 case × 13 字段；场景 18；设备测试 8 步判定 + 15 道自检；面板 12 页；夹具种类 AGREE ASK COMMIT DAY LAYER ONBOARD PACK PANEL PET PROFILE REPORT SENSE；单测 6 个；决策 D1–D101

这一段的每个数都由 `ruby tools/check-docs.rb` 和真跑的结果核对，对不上就红。

| 项 | 数 | 怎么跑出来 |
|---|---|---|
| 行为夹具断言 | 838 通过、0 失败、未支持 0 | `ruby tools/run-fixtures.rb`（88 秒） |
| 两个内核逐位相同 | 341 个 case × 13 个字段 | `sh tools/build-core.sh && ruby tools/align-core.rb`（62 秒） |
| 分层策略的场景 | 18 个场景各在哪层 | `docs/LAYERING.md §2` 的表；编号 1–20，18 和 19 已删除、编号保留不复用（D79） |
| 电视端设备测试 | 8 步判定 + 15 道设备自检 | `ruby tools/tv-at.rb --serial=…`（要连真机） |
| 面板页数 | 12 页 | `contract/contract.json` 的 `panel.pages` |
| 决策记录 | D1–D101 | `docs/DECISIONS.md` |
| 内核纯逻辑单测 | 6 个，跑在 JVM 上 | `make test`（Gradle 目标 `:core:test`，不装 Android） |

`make check` 把上面这些加另外几道门一次跑完，约 3 分钟。跑法：

```sh
make setup      # 一次：把 Kotlin 编译器装到 ~/.cache/youban-kotlin
make test       # 内核纯逻辑单测（JVM，Gradle）
make check      # 本地全部门禁
make prose      # 文风违规数（规矩见 docs/WRITING.md）
```

## 文档

| 文件 | 内容 |
|---|---|
| [`docs/STATUS.md`](docs/STATUS.md) | **先看这页**：现在跑出来的数、每道门实测耗时、还欠什么 |
| [`docs/WRITING.md`](docs/WRITING.md) | 写作规矩，由 `tools/check-prose.rb` 核 |
| [`docs/PRODUCT.md`](docs/PRODUCT.md) | 产品定义、范围、核心模型、规则模型、强度档 |
| [`docs/COMMITMENTS.md`](docs/COMMITMENTS.md) | 约定与守约：结论结构、两种做题形式、没达成的后果、生效条件 |
| [`docs/LAYERING.md`](docs/LAYERING.md) | 分层策略：每个层号的含义、18 个场景各在哪层、升层与回退、措辞规则 |
| [`docs/PROFILES.md`](docs/PROFILES.md) | 身份模型：内容绑定与默认值、按身份分账、切换留痕、显示参数 |
| [`docs/ONBOARDING.md`](docs/ONBOARDING.md) | 待确认清单：一台设备的固定项与自动追加项 |
| [`docs/AGREEMENT.md`](docs/AGREEMENT.md) | 建立约定的流程与取舍 |
| [`docs/MOBILE.md`](docs/MOBILE.md) | 手机端（陪伴端）的范围与不做的事 |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | 模块划分、技术选型、契约、质量门槛 |
| [`docs/PRIVACY.md`](docs/PRIVACY.md) | 每项数据存在哪、会走哪些网络、系统能力取什么值 |
| [`docs/NAMING.md`](docs/NAMING.md) | 定名与标识表、界面用词表 |
| [`docs/DECISIONS.md`](docs/DECISIONS.md) | D1–D101 每条决策一句结论，明细在提交记录里 |
| [`docs/facts/DEVICES.md`](docs/facts/DEVICES.md) | 实机事实：现象 + 复核命令 + 结论 |
| [`docs/facts/PROBES.md`](docs/facts/PROBES.md) | F12 / F13 的实测协议与跑法 |
| [`docs/ROADMAP.md`](docs/ROADMAP.md) | 实现切片 M1–M8：交付项、验收、依赖顺序 |
| [`docs/install.md`](docs/install.md) | 装机的四条走法 |
| [`docs/PROVENANCE.md`](docs/PROVENANCE.md) | 血统与出处、启发来源与致谢 |
| [`docs/research/`](docs/research/) | 心理学与 HCI 证据的整理，以及证据薄弱清单 |
| [`spec/`](spec/README.md) | 行为规格条目。源码里的 `SPEC:` 标签指向这里（现在只有 `model/` 和 `tools/` 的 Ruby 带标签） |
| [`contract/contract.json`](contract/contract.json) | 契约单一来源：主体与角色、scopes、端点、枚举、禁止字段 |
| [`fixtures/`](fixtures/) | 行为夹具：`AGREE` `ASK` `COMMIT` `DAY` `LAYER` `ONBOARD` `PACK` `PANEL` `PET` `PROFILE` `REPORT` `SENSE`，每条至少一条断言。格式见 [`fixtures/FORMAT.md`](fixtures/FORMAT.md) |
| [`model/`](model/) | 决策表的可执行规范模型（Ruby）。生产的 Kotlin 内核与它逐条对齐 |
| [`tools/`](tools/) | 门禁脚本与装机脚本，逐个说明在 README 上面的表和 `docs/ARCHITECTURE.md §1` |

## 命令

| 命令 | 做什么 |
|---|---|
| `make check` | 本地全部门禁：契约引用、夹具、词汇与两个内核对齐、装包清单、内容包、探针门槛、设备清单结构、内核单测、文档新鲜度、文风棘轮 |
| `make test` | 内核的纯逻辑单测：Gradle 跑 `:core:test`，喂事件流与方案给 `Kernel.state`，不起 Android |
| `sh tools/tv-install-1.0.sh --serial=…` | 装机（adb 走法）：连通性 → 打包 → 安装 → 两项授权 → 起界面 → 跑设备测试，最后一步不绿就不算装好 |
| `ruby tools/tv-at.rb --serial=…` | 电视端设备测试：每步两道，内核侧跑对应夹具用例，设备侧在真机上显示并自证 |
| `ruby tools/tv-status.rb fixtures/commit.yaml COMMIT-04` | 把一轮 `given`/`when` 跑成内核的 `CommitState` JSON |
| `ruby tools/tv-present.rb fixtures/commit.yaml COMMIT-04 --serial=…` | 把这条结论推到真机上显示并自证（通路演练，不是产品界面） |

## 许可与切片

代码 Apache-2.0（见 `LICENSE`），第三方与内容许可见 `THIRD_PARTY_NOTICES.md`；许可选择和是否公开无关。
实现切片见 [`docs/ROADMAP.md`](docs/ROADMAP.md)。
