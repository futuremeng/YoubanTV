<div align="center">

# 有伴 · YoubanTV

### 一台电视，三代人各有时段

**一套功能，全家共用**：换个身份就是换题库、换知识大纲、换运动项目。
电视端数时间，手机端做陪伴。

**时间由设备数，约定由全家定。** · Android 电视 / 平板 / 手机，无需自建服务器

</div>

---

## 这是什么

一家人共用一台电视或平板。有伴把它变成一条写得清楚的约定：**每人每天看多久、什么时段看、
该做的事是什么**，全部在界面上可见。

- 每个身份有自己的题库、知识大纲、运动项目与约定线；切换身份即切换内容；**一台设备一本账**——
  当日时长只算这台设备上的事件，不把两台的段相加（`DAY-10`、D77）。
- 手机端是完整的陪伴端：自己那份约定、动一动的邀请（[`docs/MOBILE.md`](docs/MOBILE.md)）。
  共看安排、在场提示、家人原话的送达这三样**不做**（`AUTO-17`、D79）。
- 约定由三方要素构成：免题段（按约定无需做题的时段）、做题段、运动段；时段规则按身份生效。
- 学习参数自己定：组数、每组题量、每次题目数与补一补节奏由每个人自己设定，面板只显示不代设
  （[`spec/AUTONOMY.md`](spec/AUTONOMY.md) 的 `AUTO-14`、D31）。
- 题目有两种参与形式：`focused` 停下来做（请求内容暂停，答完恢复）与 `ambient` 边看边做（角落浮层）。
- 白天的老人时段配置为安静运行：约定线宽、免题段覆盖全天、提示收敛。
- 任一成员在手机浏览器里查看同一份账（同一局域网，扫码即开）；约定字段的编辑权由家庭协议授予、可轮值（D33）。
- 每个成员有自己的账本视图与动议入口；受理、婉拒与改判都附理由并留档。
- 主观题先由本人对照评分标准自评入账，其他人的动作是**查阅与修订**；更新由当前使用者查阅说明后安装
  （`AUTO-15`、D32）。
- 对别人状态的改变一律是**动议**：提一条，对方在自己的界面里一次受理才生效；没受理就不生效（D34、`AUTO-16`）。
- 一台设备**一次只有一个人**用：电视端靠模式切换区分人，手机端各用各的（D35、`PROFILE-10`）。所以上一条
  天然是异步的——对方下次打开自己的界面时再受理；角色的交接也是本机里的这样两次确认。
- 一台设备**一份待确认清单**：电视与手机各有固定项，新成员、新设备、角色交接、重启后自动多出几条；
  没确认只把该项能力降到保守档，不阻断也不打分（[`docs/ONBOARDING.md`](docs/ONBOARDING.md)、`ONBOARD-05/06`）。

题库、时长账本、答题记录都存在被控设备本机；联网只发生在监护人凭据（`keyHolder`）显式开启的四条路上
（[`docs/PRIVACY.md`](docs/PRIVACY.md)）。

## 四条产品约定

1. **结论可解释**：每次呈现都给出「哪条约定 + 差多少 + 下一步」；所有人看的是同一份账本；
   收紧的改动在下一次签署前不生效。
2. **执行方式是可替换的适配器**：内核产出 `CommitState`（守约 / 该做了 / 超时），`enforcement` 按层呈现。
   未达成约定的结果是记录与补做；做题与运动的完成不兑换时长，只入账。
3. **默认停在最软的够用层**：无到期项时只有状态提示——常驻提示条 + 角标（L1.5），持续给出当前状态与
   恢复时刻；有到期项时的呈现档随协商强度取默认档（陪伴式 L3 / 协商式 L2 / 自管式 L1）。层的取值是
   `L0 / L1 / L1.5 / L2 / L3 / L5`，只描述侵入度与呈现时机（[`docs/LAYERING.md`](docs/LAYERING.md)）。
4. **伴 = 同伴**：默认只取「当前内容是否受控」的布尔与时长；开启伴看上下文（默认关）后额外取一条前台
   窗口标题，只在内存中用于出题。

需要物理停止观看时，用的是家庭自己配置的插座 / 切源 / 路由时段（L5）。应用可被随时卸载，关于页写明这一点。

## 文档

| 文件 | 内容 |
|---|---|
| [`docs/STATUS.md`](docs/STATUS.md) | **现在跑出来的数与跑法**：各道门实测耗时、夹具与对齐的真实比、这一台工具链在哪、还欠什么。接手先看这一页 |
| [`docs/COMMITMENTS.md`](docs/COMMITMENTS.md) | 约定与守约：结论结构、两种参与形式、未达成约定的后果、生效条件 |
| [`docs/LAYERING.md`](docs/LAYERING.md) | 分层策略：层的定义、18 个场景各在哪层（编号 1–20：18、19 已随 D79 删除、保留不复用）、升层与回退、措辞规则 |
| [`docs/PROFILES.md`](docs/PROFILES.md) | 身份模型：内容绑定与默认值、按身份分账、切换留痕、呈现令牌 |
| [`docs/PRODUCT.md`](docs/PRODUCT.md) | 产品定义、范围、核心模型、规则模型、协商强度 |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | 模块划分、技术选型、契约、质量门槛 |
| [`docs/PRIVACY.md`](docs/PRIVACY.md) | 每项数据的存放与去向、出网清单、系统能力与取值范围 |
| [`docs/NAMING.md`](docs/NAMING.md) | 定名与标识表、界面用词表、待核事项 |
| [`docs/DECISIONS.md`](docs/DECISIONS.md) | D1–D100 决策与状态、实测与探测项 |
| [`docs/facts/DEVICES.md`](docs/facts/DEVICES.md) | 实机事实（现象 + 复核命令 + 结论） |
| [`docs/PROVENANCE.md`](docs/PROVENANCE.md) | 血统与出处：与上游项目的关系、启发来源与致谢 |
| [`docs/MOBILE.md`](docs/MOBILE.md) | 手机端（陪伴端）：学习面与身体面、共在面这三样不做、一台设备一本账、范围之外 |
| [`docs/research/EVIDENCE.md`](docs/research/EVIDENCE.md) | 心理学与 HCI 证据：结论 → 设计条目的映射、证据薄弱清单 |
| [`docs/research/MOBILE-COMPANION.md`](docs/research/MOBILE-COMPANION.md) | 手机端与陪伴端的证据整理：提示时机、促成人际接触、体感与姿态的边界 |
| [`docs/ROADMAP.md`](docs/ROADMAP.md) | 实现切片 M1–M8：交付项、验收与依赖顺序 |
| [`spec/`](spec/README.md) | 行为规格条目（源码里的 `SPEC:` 标签指向这里——现在在 model/ 与 tools/ 的 Ruby 上，core/ 与 device/ 还没带；份数由 CI 打印，不写在这里） |
| [`contract/contract.json`](contract/contract.json) | 契约单一来源：主体与角色、scopes、端点、枚举、禁止字段与退役取值 |
| [`fixtures/`](fixtures/) | 决策表与行为夹具：`COMMIT` / `DAY` / `PROFILE` / `ASK` / `PACK` / `ONBOARD` / `LAYER` / `SENSE` / `AGREE` / `PANEL` / `PET` / `REPORT` 每条至少一条断言（跑出的数是 838 通过、0 失败、**未支持 0**：每条断言都在真的跑；这条数字由 `tools/check-docs.rb` 与真跑的结果核对。上一版是 839，少那一条是 LAYER-12 拿字面量钉住了场景行数——数只留 `docs/LAYERING.md §2` 一处，D100） |
| [`tools/check-contract-refs.sh`](tools/check-contract-refs.sh) | 契约与夹具的引用完整性门：规格 id、锚点、禁止字段、事件枚举（数据侧） |
| [`docs/facts/PROBES.md`](docs/facts/PROBES.md) | F12 / F13 的实测协议与跑法：一条命令跑 20 次并落样本；判据是画面不是状态字段（D44）；仿真与估计值不得抬默认档（D43）。F12 已在 2026-11-09 于一台 Android 9 电视与一台 Android 7.1.1 手机上跑通，四行样本均 0/20 |
| [`tools/probe-gate.sh`](tools/probe-gate.sh) | 实测数据一致性门：样本 ↔ 门槛常量 ↔ `DEVICES.md` 措辞，三者不一致即红 |
| [`tools/check-packs.rb`](tools/check-packs.rb) | 内容包的门：许可（含那条私域条件条目）、校验和、签名、悬空引用、绑定年级、署名落点；**`packs/` 为空报「本地未导出」并以红收**（`PACK-09`） |
| [`tools/check-fixtures.sh`](tools/check-fixtures.sh) | 夹具词汇与结构门：断言键必须登记、取值必须落在契约枚举（数据侧） |
| [`tools/check-docs.rb`](tools/check-docs.rb) | 文档新鲜度门：文档里的相对链接与仓内路径要存在；README 那句「现在的数字」必须与真跑出来的一致（夹具条数、对齐 case×字段、设备清单步数、最大 D 号、场景行数）——文档里的数字跟不上下游的变动，拦的就是这一道 |
| [`model/`](model/) | 决策表的可执行规范模型（账本、当日方案、约定引擎、执行面、能力登记表、待确认清单、信号源与成组）——生产内核 Kotlin 与之逐条对齐 |
| [`tools/run-fixtures.rb`](tools/run-fixtures.rb) | 夹具执行器：把 `given`/`when` 喂给模型再判 `expect`；不认识的键一律记「未支持」，不静默跳过 |
| `ruby tools/tv-status.rb fixtures/commit.yaml COMMIT-04` | 把一轮 `given`/`when` 跑成内核的 `CommitState` JSON —— 电视端将来读的就是这一份（M1.4） |
| `make setup` | 把 Kotlin 编译器放到 `~/.cache/youban-kotlin`（`tools/setup-toolchain.sh`）。以前只认 `/tmp/kotlinc`——重启就没了，而它排在 `make check` 最前，一缺则夹具那 838 条一条也跑不到（D100） |
| `make check` | 收口那八道门（契约引用、夹具、词汇 + 两个内核对齐、装包清单、内容包、探针门槛、设备清单结构、文档新鲜度）。文档一直在指它，Makefile 是 2026-11-11 才补上的——之前跑出来是 `No rule to make target`（D93）。**现在约 3 分钟跑得完**（夹具那一段 2026-11-13 之前要 15 分钟，没人跑到尾，于是红着的断言交进了仓，D100）；顺序是纯文本与纯 Ruby 那六道先跑、编译与对齐最后 |
| `sh tools/tv-install-1.0.sh --serial=…` | **装机那一条命令**（adb 那一条走法）：通不通 → 打包 → 装 → 那两格授权 → 起界面 → 跑设备测试，最后这一步不算绿就不算装好。四条走法与「哪一格是脚本给的」写在 [`docs/install.md`](docs/install.md) |
| `ruby tools/tv-at.rb --serial=…` | **电视端设备测试**：跑 `tools/tv-device.yaml` 那份清单，每步两道——内核侧跑那一条夹具（0 失败、0 未支持），设备侧在真机上显示并自证；`--facts` 只读设备一手事实，输入通路按这台装没装 APK 答（`facts/DEVICES.md#F16`、`#F17`） |
| `ruby tools/tv-present.rb <夹具> <ID> --serial=…` | 把这份结论推到真机上看一眼：**呈现通路演练**，不是设备端界面；通路按「谁认领这类内容」自动选，并用前台窗口 + 像素比对自证，对不上就报错（`facts/DEVICES.md#F14`、`#F15`） |
| [`fixtures/FORMAT.md`](fixtures/FORMAT.md) | 夹具格式与断言词汇：一条断言只回答一个问题，词汇单一来源 [`fixtures/vocab.yaml`](fixtures/vocab.yaml) |

## 状态

**电视端 1.0：能验的四条都绿了**（设备内算结论、设备内记事件流、措辞由内核与契约给、设备测试自动跑，D80）：
契约与夹具已入库，`core/` 的 Kotlin 内核与 `device/android/` 的原生壳层已装到两台真机上跑
（8 步判定 + 15 道设备自检，两台全绿），**但界面那一面只有那一屏只读的**，面板 12 页的界面按 D80 推到 2.0。
现阶段**私域**：不分发、没有公开下载与托管服务、没有第三方统计。将来是否公开是独立决策，条件见
[`docs/DECISIONS.md`](docs/DECISIONS.md) 的 D29 / D30。

装机真实形状（国内）：**四条走法**（电视上的包工具 / U 盘 / 手机传包 / adb），adb 是最后那一条，
只有禁装第三方包的固件才必经它；国内很多电视/盒子要先在设置里打开调试口才装得上（D91 更正、
[`docs/install.md`](docs/install.md)）——**装机是文档活，不是里程碑**。

代码采用 Apache-2.0（见 `LICENSE`），第三方与内容许可见 `THIRD_PARTY_NOTICES.md`；许可选择与是否
公开无关。实现切片见 [`docs/ROADMAP.md`](docs/ROADMAP.md)。

> Kotlin 内核对齐：`sh tools/build-core.sh && ruby tools/align-core.rb`——**已归零**（341 个 case × 13 个字段
> 逐位相同、首启每一屏逐字相同），并已进 `tools/check-fixtures.sh` 当常设门（M2 已过，反证过）。
