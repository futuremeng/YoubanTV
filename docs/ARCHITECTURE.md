# 架构与选型

## 0. 结构原则

结论与呈现分离：纯 Kotlin 内核产出 `CommitState`；`enforcement` 按层呈现；界面只读能力登记表；
面板与设备端共享契约，各自实现。

## 1. 仓库布局

这份树同时登记**现实与规划**：标 `✓` 的是现在翻得到的目录，标 `→ 规划` 的还没开工。以前两种混在
一起写，于是 CI 去扫 `panel/` 与 `sensor/` 这两个不存在的目录而“绿着”，现在分开标；引用规划模块时
的豁免名单写在 `tools/check-docs.rb` 里，真有了一个目录就从那里划掉。

```
YoubanTV/
├── spec/                     # 行为规格，一条一个 id；代码里的 `SPEC:` 标签指向这里
├── contract/                 # 契约单一来源：端点 + schema + 枚举 + protocolVersion（已入库：contract.json v1）
├── fixtures/                 # ✓ 决策表与行为夹具（12 份 yaml：commit、day、profile、ask、pack、onboard、layer、sense、agree、panel、pet、report + vocab 断言词汇）
├── model/                    # 决策表的可执行规范模型（Ruby，零依赖）：夹具执行器跑它；core 的 Kotlin 实现须与之逐条对齐
│   # ledger（账本与四量）/ day（当日方案与四量默认值）/ commit（判定与 due）/ enforcement（层→呈现）
│   # capability（能力登记表：层与场景行的唯一来源）/ checklist（待确认清单：算出来的视图，不建表）
│   # sense（计次信号源）/ task（成组与作答）/ pick（取材顺序与题面门禁）/ kp（知识点状态与补一补池）
│   # ——一处规则只写一次，见 D42、D45、D46
├── core/                     # ✓ 纯 Kotlin JVM，零 android 依赖——现在就一份：src/main/kotlin/com/youban/core/
│                             #   Commit.kt Day.kt Kernel.kt Ledger.kt Json.kt Main.kt（§2 那张表是它们的职责划分）
├── device/                   # ✓ Android 应用（现在只有 tv 装配）：android/app/src/main/java/com/youban/tv/
│   └── …/{enforcement,capability,ui,store,net,pack,grade,sense,log}/  # → 规划：这批子包还没建（现在是 MainActivity 那一平层）
├── panel/                    # → 规划：家庭面板（M4，按 D80 推到 2.0）——现在仓里没这个目录
├── sensor/                   # → 规划：传感器端（手机端那一片）——现在仓里没这个目录
├── packs/                    # ✓ 本地导出产物，不入库（PACK-09）；种子题库的编写源在旧仓，见 PROVENANCE
├── tools/                    # ✓ 下面只列那几道门；装机与真机探针那一批在 README 的命令表里
│   ├── check-contract-refs.sh # 数据侧引用门：规格 id / 锚点 / 禁止字段 / 事件枚举 / audience-site 位点
│   ├── run-fixtures.rb        # 夹具执行器：跑 model/，逐条判真假；不认识的键记「未支持」
│   ├── check-fixtures.sh      # 词汇与结构门 + 两个内核逐位相同（内含 align-core.rb）
│   ├── check-manifest.rb      # 装包清单门：声明的每条权限都在契约里有交代
│   ├── check-packs.rb         # 内容包门：许可、验包、悬空引用、绑定年级、署名落点（packs/ 空即以红收）
│   ├── probe-gate.sh          # 实测数据一致性门：样本 ↔ 门槛 ↔ facts 措辞（D43）
│   ├── check-tv-list.rb       # 设备测试清单的结构门：步数与夹具引用，引用里不许自己写期望
│   ├── check-docs.rb          # 文档新鲜度门：链接 / 仓内路径 / README 那句「现在的数字」（本轮新加）
│   ├── tv-status.rb           # 把一轮 given/when 跑成内核的 CommitState：电视端读的就是这一份
│   ├── tv-at.rb               # 电视端设备测试：每步「内核侧 + 设备侧」两道，缺一道就 FAIL；--facts 读一手事实（`facts/DEVICES.md#F16`）
│   ├── tv-present.rb          # 呈现通路演练（不是界面）：前台窗口 + 像素比对自证（`#F14`、`#F15`）
│   ├── probe-record.rb        # 实测样本录入器：只登记事实并当场算出结论，不做推断
│   └── setup-toolchain.sh     # 编译器就位：kotlin-compiler 装进 ~/.cache/youban-kotlin（`make setup`，D100）
├── docs/                     # 用户与运维文档 + 实机事实
└── Makefile                  # ✓ make check = 契约引用 + 夹具 + 词汇与两个内核对齐 + 装包清单 + 内容包
                               #   + 探针门槛 + 设备清单结构 + 文档新鲜度（就是现在真的在跑的这八道；
                               #   纯文本与纯 Ruby 那六道先跑，编译与对齐最后——缺编译器只挡它自己那一道；
                               #   编译器就位走 `make setup`）
                               #   真机那一道走 `sh tools/tv-install-1.0.sh --serial=…`）
```

`SPEC:` 标签在 model/ 与 tools/ 的 Ruby 源码头上；core/ 的 `.kt` 与 device/ 的 `.java` 还没带。
份数不在这里写（写死就会漂），`checks.yml` 那一步打印真实比值并列出没带标签的文件名。
CI 今天真的在跑的静态检查五项：上游标识只出现在 `PROVENANCE.md` / `NOTICE` / `NAMING.md §3` 登记的位置；
`SPEC:` 引用的条目存在；新增出网地址先登记；core/ 不依赖 `android.*` 与 `androidx.*`；阻断观看的路径与
读画面/声音的那批 API 不存在。不在 CI 里重复写的三条：按身份分支（由 `tools/check-contract-refs.sh`
扫 `audience-site` 位点守，D67）、界面上的词表（由契约 `agreement.panel.never` 与 PANEL-01 守）、
内容许可（`packs/` 不入库，CI 里那个目录是空的）。本地这一堆门的入口是 `make check`：契约与夹具的
引用完整性由 `tools/check-contract-refs.sh` 守（契约、夹具与 `model/`、`tools/` 里引用的每个条目都必须
存在，锚点也要真的存在，契约不得出现禁止字段与退役取值，事件枚举与 `PRODUCT.md §3` 一致）；夹具的断言
词汇由 `tools/check-fixtures.sh` 守（键必须在 `fixtures/vocab.yaml` 登记，枚举取值必须落在契约里，
格式见 [`../fixtures/FORMAT.md`](../fixtures/FORMAT.md)）。
**还差一道未实现**：契约级条目至少被一处实现与一处测试引用（需代码，M1 落地）。

## 2. 内核（core）

```
ledger/    事件定义、追加、按天投影、重放
day/       DayPlan、状态计算、生效组数
commit/    约定引擎 → CommitState { status, due{kind, mode, deficit, window, howToAsk}, ruleId }
context/   伴看上下文的取值边界：前台标题一次一条、内存内、按开关取值（CONTEXT-01/02）
session/   计时会话：接受单调时钟差值，产出 WATCHED
task/      任务快照、三种目标类型 × 两种参与形式、通过判定、收紧规则自下一任务生效
ask/       选题管线、知识点状态机、难度阶梯、取材顺序、去重
srs/       SM-2 简化式
profile/   身份 = 内容绑定 + 默认值 + 呈现令牌（PROFILE-01）
plan/      家庭协议与动议（MOTION / MOTION_SETTLED / MOTION_UNANSWERED / PLAN_SIGNED / PLAN_CHANGE / PROFILE_SWITCH / ROLE_CHANGE）
onboard/   设备待确认清单的派生：从事件 + 能力登记表 + roles 现值算出条目与状态，自身不落账
content/   qpack 解析、许可清单校验、题源标记
verify/    求值：白名单语法 + 求值超时 + 回落文本比对
grade/     自评与查阅修订：本人对照评分标准自评 → 星与掌握进度先入账 →（可选）AI 批 → 修订重算；按 opId 幂等
```

- 依赖约束：`core` 只依赖 Kotlin 标准库，`import android.*` / `androidx.*` 由 CI grep 门拦截。
- 时间经 `MonotonicClock` 注入，测试使用假时钟；诊断以结构返回。
- 内核的取值域是约定状态与到期项，界面与面板据此决定呈现；层的选择发生在 `enforcement`。
- `audience` 在内核中只出现在两处：内容绑定解析、默认值挑选。其余模块的条件表达式按 `PROFILE-02` 校验。

## 3. 设备端（device）

> **当前状态**：`device/android/` 有 M3 的壳层代码（主界面 + 状态入口 + 免 Gradle 的 `build-apk.sh`），
> **已写、未编译、未安装**。它只呈现与收集输入，判定一律来自内核的 `CommitState`（D47）；
> 它存在的理由是遥控器按键——免安装的通路上没有任何组件接按键（`facts/DEVICES.md#F16`）。

| 模块 | 职责 | 关键点 |
|---|---|---|
| `capability/` | 能力登记表：当前层、状态、证据、探测时间、TTL、升层与回退方法 | 探针在后台线程；取不到报 `unknown`；文案只读它 |
| `enforcement/` | 呈现执行器：`Observer` / `Nudge` / `StatusBar` / `InAppAsk` / `OverlayAsk` / `External` | 统一接口 `present(due, tier) -> shown`；接口面只有呈现（`COMMIT-10`）；对他人状态的变更只能经已受理的动议（`AUTO-16`）；层可回退且保留数据；L5 开关留审计事件 |
| `ui/` | 身份选择器、学习页、题目浮层、状态条、引导页、清单页、规则编辑验证、更新页 | 文案按层取（`LAYERING.md §4`）；当前身份常驻可见；「大字」是令牌切换；规则编辑验证只守约定字段的写入，不挡自管字段、查阅修订、计次与安装（`AUTO-14`、`AUTO-15`） |
| `store/` | SQLite：`profiles` + `ledger_events`（含 `profile` 列）+ 按身份投影表 + `questions` + `outline_*` + `reviews` + `requests` + `kv` + `schema_meta` | WAL；建表语句单一来源、列名由 Row 的 `cells()` 提供；schema 变更走老库升级演练（F8） |
| `net/` | 极简 HTTP/1.1 + 由契约生成的路由 + 配对与 scopes + 限流 | 主体 `member:<id>` + `roles`（`AUTO-10`）；`/api/me`、`/api/myPlan`、`/api/me/purge`、`/api/motions` 对所有成员同一语义 |
| `pack/` | 内容包安装 / 卸载 / 统计、后台分批导入 | 逐行分批、每批一事务、重启不重导 |
| `grade/` | 待查阅队列、OpenAI 兼容与 Ollama provider、超时与重试预算、数据披露记录 | 自评与 AI 批先入账（`gradedBy=self|ai`，`AUTO-15`）；修订写 `REVISION` 附理由并重算；密钥只在设备，配置读取只返回「是否已配置」 |
| `sense/` | 节律计次、标定与自检、误计率区间 | 三条信号源归一为节律输入；姿态关键点只在内存（`SENSE-01/02`） |
| `log/` | 本机环形日志、开机时间线、脱敏导出 | 字段经脱敏；崩溃由本机 handler 记录 |

进程模型：一个前台服务承载判定循环与计时；Activity 画结论；跨进程状态经存储共享。

### 3.1 装配矩阵

| 装配 | 学习面 | 身体面 | 共在面 | 管理面 |
|---|---|---|---|---|
| `tv` | ✓ | 作为被控设备入账 | ✓（提示与角标） | — |
| `mobile` | ✓ | ✓（本机计次 + 可作为传感器端） | ✓ | 面板的响应式视图 |
| `sensor` | — | 计次并上报 | — | — |

三种装配共享 `core`，装配差异只出现在 `device/*/build` 与 `capability` 的取值上。

## 4. 技术栈（🔴 D9）

| 路线 | 内容 | 门槛 |
|---|---|---|
| **A（默认）** | 框架 Views + 自研轻量 UI kit（字号阶梯、令牌主题、焦点装饰、遥控器键位）；依赖只有 Kotlin / JUnit；SQLite 用框架 API + 手写 DAO；HTTP 自行实现 | 正式包 ≤5MB；在役最弱电视盒子答题页无可感知卡顿 |
| B（M6 后再议） | AndroidX + Room + Compose（含 `androidx.tv`） | A 路线给出包体 / 冷启动 / 帧时间基线，且 B 的 spike 劣化 <15% 才切 |

依据：目标设备含 Android 5 的电视盒子与 Android 7.1 的手机（实测：MediaPipe 的 `.so` 在 API 25 `dlopen` 失败）；3 米字号、遥控器焦点、减弱动画在 Views 路线上已有实机验证。
公式渲染用离屏 WebView 栅格化 KaTeX（MIT，取上游发行物）为位图并缓存；渲染失败时显示原文并标注来源。

## 5. 契约与协议

- 端点、schema、枚举单一来源在 `contract/`；面板客户端与设备端 DTO 由它生成。
- 主体与角色：`principal = member:<id>`（全体成员同一主体，D33）+ `roles: [ruleEditor, keyHolder]`；角色的
  交接是**本机当前激活模式内的两次确认**（`AUTO-09`、`PROFILE-10`），不是跨设备的并发会话。
- scopes：`read`（账本与规则视图）/ `rules`（约定字段编辑权）/ `content`（题库与内容包）/
  `grade`（查阅与修订，不含「先批完才入账」这类开关）/ `diagnostics`（日志）；`egress`（出网开关与
  数据保留天数，只有 `keyHolder`）。发起动议不需要 scope（人人可发）；**受理不是一种权限**——它只发生在
  被请求方自己的界面。`control` 已退役（单用户场景下没有「远端控制」这件事，`GATE.md` 别名表）。
  功能集合与成员身份无关（`PROFILE-01`）；对他人状态的变更只能经已受理的动议（`AUTO-16`）；
  自管字段（组数、每组题量、每次题目数上限、补一补是否先补完）只能由本人写入，面板无写入口（`AUTO-14`）。
- 单用户场景（`PROFILE-10`）：任何写入口的 `profile` 参数只能取**当前激活身份或 `none`**；「以他人身份写入」
  的路径在 `core` 与 `device` 中不存在（CI 门）。
- 契约字段取值：`Profile{id, label, audience, content{packs[], outlineScope, exerciseTasks[]},
  defaults{mode, schedulePrefs, presentation}}`；范围外的字段（额度上限、按身份的功能开关）在 schema 里无定义；
  时长兑换类字段（如按组 / 按次发放分钟）同样无定义——完成只写事件（`COMMITMENTS.md §2`）。
  自管字段四项经 `PUT /api/myPlan` 由本人写入（`AUTO-14`），`rules` scope 对它们只读。
  事件带 `device` 字段，用来标明**这是哪一台设备的账**——不用于合并：一台设备一本账，
  模型里没有把两台的段相加这个入口（`DAY-10`、D77）；面板要列两行就走 `by_device`。
- 配对密钥绑定**设备 / 面板凭据**（只授予访问），不随角色轮值转移；出网开关绑定 `keyHolder` 角色（`AUTO-10`）。
  密钥 → 短时令牌（scope + TTL）；长令牌**绑定设备 / 面板凭据**，角色从 `roles` 读而不从令牌推导；
  变更出网开关需当场再认证（D38）。改密码或重启令全部令牌失效，配对后密码只用于签发。
- 免验证端点只有 `/api/hello`，字段：型号、协议版本、是否已配对、能力摘要。
- **端点的实现状态写在契约那一条上**（`answeredBy`，`D86`）：1.0 里没有服务端进程——不托管服务（`D76`），
  所以这些名字此刻都是**规范模型在同一台机器上答的那一处**的名字，不是网络调用。这样写是因为
  「有一条端点却没人答」和「有一条端点由另一处代答」在屏上看不出区别，只能在契约里写明谁答。
  `GET /api/topics` 已写明由 `model/pack.rb` 的 `outline` 答；其余各条尚未标，等各自的实现落地再补。
- 共在面**没有端点**：共看、在场提示、原话送达这三样不做（`AUTO-17`、D79）；`/api/cowatch` 与 `/api/messages` 登记在 `retired.endpoints`。
  跨城信令由家庭自架的可选端点转发密文与时间戳，本项目不提供托管服务。
- 写端点幂等（`opId`）；自评、AI 批与修订按 `opId` 去重。`protocolVersion` 覆盖主体与端点变更。

## 6. 设计系统

8 档字号阶梯（75 寸 / 3 米定标：正文 ≥20f、说明 ≥18f、任何文字 ≥16f；手机端逐点钉住）。
`presentation: 标准 | 大字` 的取值是字号档整体上移、对比度提高、遥控键位收敛（D22）。
颜色走角色 + 亮度档命名的令牌；动效在一处判定 `prefers-reduced-motion`；状态同时用形状与文字表达。
两道门禁：设计 lint 棘轮（FAIL 只准降）、字号逐点比对（基线 = 本仓库首个提交）。

## 7. 分发与可复现（现阶段私域）

分发范围限于自家设备（D29）：tag 在私有仓库，APK 经家庭内分发安装；公开 Releases 与镜像在 D30
触发后启用。清单带 sha256 / size / notes / protocolVersion / dbSchema；
依赖锁定 + 构建时间固定化 → 两次独立构建逐字节一致；CI 出 SBOM 与许可报告，白名单 Apache-2.0 / MIT / BSD /
 CC0 / CC-BY（与 `THIRD_PARTY_NOTICES.md` 同一张表），GPL / AGPL / SSPL 与专有二进制进不了依赖树；发版前工作区干净。

## 8. 质量门槛（只准升不准降）

决策表分支覆盖 100%；契约测试；老库升级演练（F8）；内容包装卸演练；`make check` 的六项门禁
（契约 / 决策表 / 设计棘轮 / 字号 / 包校验 / 血统扫描，见 §1）；可复现构建；真机验收含重启、改表、
断网各一次；提交钩子登记新增的 `@SuppressLint` / `@Suppress` / `eslint-disable` / 跳过的测试 / 门禁数字变更。

## 9. 分层执行器 `enforcement/`

内核产出的结论结构（**M1.4 已定稿**：字段名与 `tierFor(due)` 那张表的定义在
`contract/contract.json` 的 `commitState`，`tools/check-contract-refs.sh` 每次跑都比对
契约 ↔ 本文件 ↔ `model/commit.rb` 三处，夹具侧由 `LAYER-13` 守）：

```
CommitState { status: honored|due|overdue, activeProfile, planVersion,
              due: { kind: quiz|exercise|free, mode: focused|ambient,
                     deficit: {kind, amount, unit}, window: {earliest, latest},
                     howToAsk, ruleId, nextAction }? }
```

层在一处推导，可单测「每条结论落在哪一层」。**形态层**由 `due` 的形状给出：

```
tierFor(due)                                  # 形态首选层
  = due == null                                 → L1 角标（含待受理动议的一条提示）；持续状态（overdue / 已受理的暂停）→ L1.5
  = kind == free 或 nextAction == motion        → L1.5 状态提示
  = mode == ambient                             → L1.5 应用内浮层
  = mode == focused                             → L2 请求播放器暂停 + 浮层
```

**落层 = min(形态首选层, 该身份协商强度的默认档)**（天花板与默认档见 `LAYER-07`）。三点说明：

- 陪伴式的默认档是 L3：高于形态首选层时**不再往上抬**，而是额外默认开启 **L3 的应用外呈现通道**——
  悬浮窗可用时同一结论离开本应用仍可见（浮层在内容角落，避让字幕区）；暂停请求本身仍是 L2 动作。
- 自管式的默认档是 L1，低于 `focused` 的 L2 下限（请求暂停就不得低于 L2）：此时题目按 `ambient` 呈现
  并写明原因，该身份知情升档后才请求暂停（`LAYER-07`、F12）。
- 手机端不取 L3，落层上限就是 L2（`LAYERING.md §1` 规矩 4）。

- L1.5 承载**已受理动议**的状态（暂停、临时加时、停止提示）与其他状态类信息：常驻提示条 + 顶栏角标 +
  一次通知。答题与运动的呈现时机走 L2 / L3。
- 动议本身只用 L1 一条提示（可忽略）；未受理不生效，写 `MOTION_UNANSWERED`（`AUTO-16`）；自己发起的
  停止提示与自管强度下的加时→ L1，只留痕。
- 暂停语义：暂停时长以 `pauseMs` 单列，计入账本，与 `watchedMs` 分列；恢复后从冻结值继续（`COMMIT-07`）。
- 生命周期与清理走 `onStop` + 前台服务 + 开机重探。
- 无障碍作为 L3 的判定加速器，接口面只返回判定结果（`LAYER-06`）。
