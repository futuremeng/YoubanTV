# 决策记录

每条一句结论，加状态与依据。**过程不在这里**：反证怎么做的、踩了哪些坑、量到哪些数，在提交记录、
[`facts/DEVICES.md`](facts/DEVICES.md) 与各主题文档里。规则本身在 `spec/`，取值在
`contract/contract.json`。这一页只回答「当时定了什么」。

状态图例：✅ 已定 · 🚧 已定待落地 · 🗑 退役 · ⏳ 待拍板

| # | 决策 | 结论 | 依据 |
|---|---|---|---|
| D1 | 定名与标识 | ✅ 有伴 / YoubanTV，包名 `com.youban.*`，证书 `CN=YoubanTV` | `NAMING.md` |
| D2 | 代码许可 | ✅ Apache-2.0（含专利授权）；内容许可与代码许可分开 | `PROVENANCE.md` |
| D3 | 旧包迁移 | ✅ 走旧版面板的导出格式，导入前列出字段与来源，失败不删旧数据 | 接口层对接 |
| D4 | 摄像头运动计次的启用节奏 | ✅ 首发只用加速度计节律 + 手动确认；摄像头通道默认关，按 D36 的探测门槛逐机型开 | `SENSE-01/04` |
| D5 | 第三方能否自制并签名内容包 | ✅ 允许；首发只认自家 key，第三方包需显式导入与许可声明 | `PACK-01` |
| D6 | 分发通道 | 🚧 现阶段私域：仓库私有，产物只装在自己家设备上；转公开是独立决策 | D29 |
| D7 | 面板是否出独立 App | ✅ 只做网页，管控面留在面板 | 保持零服务端 |
| D8 | 带 SVG 图的题（约 431 道） | ✅ 首发栅格化，位置在题干上方，产物缓存并跟随主题 | 选项排版稳定 |
| D9 | 设备端 UI 技术栈 | ✅ 无 AndroidX 的框架 Views；M6 后用包体/冷启动/帧时间基线重评 AndroidX + Compose（劣化 <15% 才切） | 目标设备含 Android 5 盒子 |
| D10 | 面板前端栈 | ✅ Vite + TS + Preact + 手写令牌 CSS | 少 5–6 个依赖 |
| D11 | 面板 https | ✅ 自签 TLS + 指纹钉定，默认关；明文与 TLS 在界面上显式区分 | 配对与 scopes 收口 |
| D12 | 协商强度默认档位 | ✅ 默认协商式；档位由身份自己选 | `PROFILE-03`、`AUTO-07` |
| D13 | L4 与自管强度互斥 | 🗑 随 D23 退役 | `COMMIT-10` |
| D14 | 每个身份的自助权限边界 | ✅ 六项：读自己账本、发动议、清除自己的记录、自管强度下改自己的计划、改自己的自管字段、对自己的主观题自评入账；清除留审计事件 | `AUTO-06/10/14/15`、D21、D31 |
| D15 | 执行层默认值 | ✅ 分两线：无到期项时的状态层 L1 / L1.5；有 `due` 时的呈现档随强度取默认（陪伴 L3 / 协商 L2 / 自管 L1）；L5 需配对 | `LAYERING.md §1 §3` |
| D16 | 无障碍服务的定位 | ✅ 作为 L3 的可选判定加速器，界面按实测能力描述 | F10：部分固件绑不上 |
| D17 | 更新策略 | ✅ 无强制更新；`force` 只用于安全修复并写明修复内容；安装由激活身份查阅说明后触发 | `AUTO-15` |
| D18 | 内核与执行的关系 | 🚧 内核产出 `CommitState`，层由 `enforcement` 单点推导 | `ARCHITECTURE.md §9` |
| D19 | 种子题库 CC0 源的编写位置 | ✅ 新建私有源仓 `youban-packs`，旧仓只作上游血统登记；生成器迁入源仓 | `PROVENANCE.md` |
| D20 | 身份模型 | ✅ 功能一套，身份只绑定内容与默认值 | `PROFILE-01/02` |
| D21 | 能力对所有身份相同 | ✅ 无额度硬顶、无年龄闸门、无按身份的功能开关；时长按激活身份分账；切换写 `PROFILE_SWITCH` | `PROFILE-03/04/05` |
| D22 | 适老化 | ✅ 作为呈现令牌：字号档整体上移、对比度、遥控键位收敛 | `PROFILE-09` |
| D23 | L4 从产品中删除 | ✅ 编号保留不复用 | `COMMIT-10`、`LAYER-06` |
| D24 | 以约定与守约取代监管闸门 | ✅ 内核输出 `CommitState`；未达成的后果限于 `MISSED` / 补一补 / 协议议题 / `overdue`；做题与运动的完成不发放也不兑换观看时长 | `COMMIT-01..06`、`COMMITMENTS.md §2` |
| D25 | 伴看上下文 | ✅ 实现，默认关；取值取前台窗口标题，仅内存；启用 AI 出题时随提示词出网 | `CONTEXT-01..03` |
| D26 | 手机端角色 | ✅ 从配套管控端改为独立陪伴端（学习面 + 身体面 + 共在面），管控面只在面板 | `MOBILE.md` |
| D27 | 同一身份跨设备计时 | ✅ 合并为事件并集（重叠区间去重）；跨城共看信令走家庭自有节点，缺失时显示为不可用 | `MOBILE.md §5`、`PROFILE-04` |
| D28 | 姿态与计次的用途边界 | ✅ 只用于约定入账，不作健康、姿态或康复结论；老人平衡项目带必填安全字段 | `SENSE-03/05` |
| D29 | 现阶段一切对外通道保持私域 | ✅ 仓库私有、不分发、无第三方托管；跨城信令只在家庭自有节点 | 公开化需单独拍板 |
| D30 | 转为公开的触发条件 | 🚧 触发式（不是待决项）：家庭之外有第二家要用、要接受外部贡献、要做商店、要正式核查定名与商标，任一成立即重开 | P1–P5 |
| D31 | 学习参数归本人 | ✅ 自管字段四项（组数、每组题量、每次任务题目数上限、补一补是否先补完）由该身份自己设，与强度档与 `audience` 无关；其他人只显示与回看；运动计次的手动确认同样由本人做 | `AUTO-14`、`DAY-05`、`COMMIT-03` |
| D32 | 批改与确认弱化为查阅与修订 | ✅ 主观题由本人自评（或 AI 批）先入账，其他人只查阅，有异议时改判并写 `REVISION`；不存在「先批完才入账」的开关 | `AUTO-15`、D17、D31 |
| D33 | 契约层无特权身份 | ✅ `principal = member:<id>` 全体同一主体；权力是可授予与收回的角色 `roles: [ruleEditor, keyHolder]`；协商三档重定义为委托程度 | `AUTO-07/09/10`、`ARCHITECTURE.md §5` |
| D34 | 即时控制改为动议式协商 | ✅ 暂停 / 解除暂停 / 临时加时 / 时段微调统一走 `POST /api/motions`，必须对方一次受理才生效；未受理即不生效并写 `MOTION_UNANSWERED`；对他人设备的单方面控制 API 不存在 | `AUTO-03/16`、`COMMIT-07/10` |
| D35 | 单用户场景原则 | ✅ 电视端与手机端都是一次一个人；角色交接是本机激活身份内的两次确认；写入口的 `profile` 只取当前激活身份或 `none` | `PROFILE-10`、`AUTO-09/16` |
| D36 | 机型未知量用探测门槛取代待实测 | ✅ `focused` 只在暂停响应率 ≥95% 的机型作默认档；摄像头通道只在连续 20 次误计率 ≤5% 才开；F12 / F13 只是待实测事实记录，不再是决策前置 | `LAYER-07`、`SENSE-02` |
| D37 | 收紧规则的生效边界 | ✅ 收紧在跨零点前 5 分钟内产生时顺延至次日零点后；放宽不受限；已受理的 `extend` 不算收紧 | `AUTO-04`、`DAY-03/07` |
| D38 | 令牌形态 | ✅ 长期令牌绑定设备或面板凭据（携 scope + TTL）；角色从 `roles` 读，不从令牌推导；改出网开关要当场再认证 | `ARCHITECTURE.md §5`、`PRIVACY.md §6` |
| D39 | 自管强度下 `dayPlan` 的可写范围 | ✅ 约定字段（`allowance` / `grace` / `moveFrom`）归该身份写；`slots` 与家庭协议字段仍属双方；自管四项始终可写 | `AUTO-07/14`、`PROFILE-08` |
| D40 | 设备待确认清单 | ✅ 一台一份，从事件 + 能力登记表 + `roles` 现值派生，不落第二本账；未完成只把该能力降到最保守可用档，不阻断、不打分、不进「这段时间的账」 | `ONBOARD-01..10` |
| D41 | 夹具断言词汇是规格与内核之间的接口 | ✅ 一条断言只答一个问题；键必须在 `fixtures/vocab.yaml` 登记，取值域取自契约枚举；原 249 个自由键收敛到 46 个谓词 | `fixtures/FORMAT.md` |
| D42 | 内核先以可执行规范模型落地 | ✅ `model/`（Ruby，零依赖）由夹具执行器直接跑，Kotlin 内核由同一批夹具对齐；执行器对不认识的键一律记「未支持」即红，不许静默跳过 | `ARCHITECTURE.md §1` |
| D43 | 机型事实只能实测 | ✅ 样本登记在 `docs/facts/probes/`，来源必须是 `adb` 或 `manual`；仿真与估计值不得用来抬默认档；`probe-gate.sh` 校验样本、门槛、DEVICES 措辞三者一致 | `facts/PROBES.md` |
| D44 | F12 的判据是画面而不是状态字段 | ✅ `dumpsys media_session` 的 `state=2` 而画面时间码照走过，所以必须带两道画面控制与每轮恢复控制，任一不过就不写样本；首实测两机×两通路均 0/20，故这两台停 ambient | `facts/DEVICES.md#F12` |
| D45 | 同一类规则在 `model/` 里只留一处 | ✅ 准入 `gate` 只有一个含义；待确认清单是算出来的视图，不建清单表；形态回退只三处入口；`given` 是本轮之前的事实，`when` 是本轮动作，「这笔没落」用 `delta` | `LAYERING.md §5`、D41 |
| D46 | ASK 与 PACK 的取材与题面按 D45 收敛 | ✅ 取材顺序（内容包 → 成员自编 → 实时智能体 → 大纲随机）只在 `model/pick.rb`；知识点状态迁移与星级只在 `model/kp.rb`；补一补池容量读同一个 `backlogSize`；答错后确认题答对落 `shaky` | `ASK.md`、`PACK.md`、D45 |
| D47 | 内核输出形状定稿 | ✅ `CommitState` 字段表与 `tierFor(due)` 那张表只定义在契约 `commitState`；产出点只有 `core/commit`；四处一致由 `check-contract-refs.sh` 比真产出，不比对注释 | `contract.json#commitState` |
| D48 | 判定链在真机上跑通，但那条通路只是演练 | ✅ `tv-present.rb` 推结论到设备并自查画面（白页直接报错）；F14：自带浏览器画不出网页中文，所以界面必须是原生 UI；当时 `core/` 还没编译没对齐 | `facts/DEVICES.md#F14` |
| D49 | 补齐五处判定缺口 | ✅ 暂停冻结与续算、改表生效路径、墙钟跳动佐证、会话可重构与每身份一行、免题段与 quiet；「模型还没算这个」从 82 条降到 59 条 | `spec/COMMIT.md`、`spec/DAY.md` |
| D50 | 电视端可用分两条通路记账 | ✅ adb 承担调试与设备测试（每步内核侧 + 设备侧两道都过才 PASS）；当时输入通路是空的，所以界面必须是 `device/` 的原生 APK | `tools/tv-device.yaml` |
| D51 | 免 Gradle 打出第一个原生壳层 APK | ✅ 0.06 MB，遥控器按键落到设备；根因两条记在 F17（缺 `javac -encoding UTF-8`；TextView 只给 `textSize` 不接中文回退）；「本机装不动 Android SDK」是找错目录的错判 | `facts/DEVICES.md#F17` |
| D52 | 电视端 1.0 的边界 | ✅ adb 侧全绿，缺的是设备上自己跑内核；kotlinc 1.9.24 编通后 align 报 221 case × 10 字段里 13 处不一致，集中在 DAY-07 的墙钟跳变佐证 | `tools/tv-device.yaml` |
| D53 | M2 验收过了 | ✅ 两端逐位相同（221 case × 10 字段归零），且这道门是活的（改坏 Kotlin 的 `watched < grace` → 681 处不一致）；40 处里有 27 处是比对器没把输入喂成同一份 | `tools/align-core.rb` |
| D54 | 措辞也归内核 | ✅ 句子只在契约 `commitState.sentences` 与 `.fill`，两侧只填数量；Java 里四条拼句子的 if 删了；设备把自己算的结论写回文件由设备清单逐字段比 | `contract.json#commitState` |
| D55 | 设备测试走装了 APK 的那条 | ✅ 八步的设备侧改为「事实进账 → 设备上的内核算 → 读回逐字段比 → 屏上自证」；真机才遇到的五个坑记在 F20（含「延一延」当暂停会让 COMMIT-04 从 due 掉回 honored） | `facts/DEVICES.md#F20` |
| D56 | 常驻那几条也归内核 | ✅ `CommitState` 多一个 `panels`；句子只在契约 `commitState.panels`，界面只串分隔符；加字段当场抓到 Kotlin 少实现两条 | `contract.json#commitState.panels` |
| D57 | 初始化就是建立约定 | ✅ 每一步都能「先用默认」，默认条目标「未签·默认」，不弹催签、不打分、不把没签记成任何人的违规；默认值表收成一处 | `spec/AGREE.md`、`docs/AGREEMENT.md` |
| D58 | 没有签过的约定是内核输出的一个 nextAction | ✅ 契约 nextAction 多一个取值 `agreement`；有到期项时下一步仍是那件事；设备从账里的 `PLAN_SIGNED` 自己判 | `contract.json#nextAction` |
| D59 | 遥控器按键唯一生效路径是受理一条挂着的动议 | ✅ 确认键非空才写 `MOTION_SETTLED` 并原样带上动议的时间量；空的时候一个字都不写；受理来源写明「用遥控器」；婉拒与未受理在账上同一件事 | `contract.json#pendingMotion` |
| D60 | 首启六步由内核在设备上问 | ✅ 契约 `agreement` 给出每步字段、可选值与屏上模板；内核出五个入口，壳层只串字；中途退出等于「按这些还没签的值跑」；挖出四个「契约改了只有一边跟」的 bug | `facts/DEVICES.md#F23` |
| D61 | 切换身份是一条 `PROFILE_SWITCH` 加一组约定的加载 | ✅ 名单从设备事件账里读，名字不在设备上编；另一档没签过就回到立约定；签没签按身份判；顺带修三处「只在一边」 | `facts/DEVICES.md#F24` |
| D62 | 装包清单与实现逐条对齐 | ✅ 三条没人用的权限不再声明；每条权限的用途/声明/实现/依据挪到契约 `devicePermissions`；开机重探改成「下一次到前台」，不用开机广播 | `tools/check-manifest.rb` |
| D63 | 写入口规则收进 `model/write.rb` 一处 | ✅ 路径存在性、跨身份、令牌范围、面板侧、当前操作者、生效时间只由这一处判；`writable` 定死为「当场生效」；两条常量当结论的断言修成规则 | `facts/DEVICES.md#F26` |
| D64 | 邀请频率数字进契约，判定只由 `Core::Sense.invite` 答 | ✅ `sense.invite`：quiet 不邀请、light 30–50min、engaged 20–30min、单日 6、拒绝只在本档内；执行器那三处常量改成开关而不是答案 | `facts/DEVICES.md#F26` |
| D65 | 老人动作项目的安全上限进契约 `sense.exerciseSafety` | ✅ safety 必填、单次 5 分钟、当日 15 分钟、提示一次、轮数上限复用 `sense.invite.dailyCap`；判定在 `Core::Sense.project` 一处 | `facts/DEVICES.md#F27` |
| D66 | 「实际应用了几个能力上限」由契约 `kinds.ceiling` 点名 | ✅ 执行面数一次；表空着直接 raise，不退成 0；同时修好两条自相矛盾的用例期望（按 DAY-02 摆正） | `facts/DEVICES.md#F28` |
| D67 | 夹具「未支持」清到 0 | ✅ 每条未答的题都找到了唯一答题人；清掉常量当结论四处（`writable` / `httpStatus` / `notify` / `stars`）；通过 640→706，未支持 30→0 | `facts/DEVICES.md#F29` |
| D68 | 应用外浮层落成真代码 | ✅ 装完默认不开（`attempted` 与 `shown` 分开记）、不进字幕带（越过 `overlay.subtitleBandPct` 就宁可没有）、话由内核给（`TextView.getText()` 逐字比） | `facts/DEVICES.md#F30` |
| D69 | 计次落进规范模型 `Core::Sense.count` | ✅ 三档判定：窗口内且幅度够 = counted；幅度在清楚线与最小幅度之间 = ambiguous（不数，给一次手动确认）；周期越界或低于清楚线 = rejected；传感器计次不兑换时长 | `facts/DEVICES.md#F31` |
| D70 | 按默认那一步必须写明去哪儿改 | ✅ 契约 `agreement.firstRun` 多 `where`；首启每屏的文本两侧同源，align 除 case×字段外还逐屏逐字比；「步」改准成「屏」（六步摊出 8 屏） | `facts/DEVICES.md#F32` |
| D71 | 浮层画没画由窗口管理器答 | ✅ 用 activity context 在 `onStop` 加窗会让 `mHasSurface=false`，改用 application context；可见性不能拿字符串前缀比（`0x8` 会被 `=0` 误判）；「screencap 拍不到悬浮窗层」收回 | `facts/DEVICES.md#F30` |
| D72 | 只读状态屏的条目落到设备上 | ✅ AGREE-14：查阅面不带任何推力；契约 `agreement.panel` 给文本与 `never` 词表；设备自检一次问四件；顺带修四处「只有一边跟」 | `facts/DEVICES.md#F33` |
| D73 | 动议历史挂在只读状态屏下面 | ✅ 种类名在契约 `motion.kinds`，四种结果的句式在 `motion.history`，两侧同源逐字比；`SETTINGS`(176) 被系统吃掉，改用 `BOOKMARK`(174) | `facts/DEVICES.md#F34` |
| D74 | 面板页名收成一张表 | ✅ `contract.panel.pages` 是页名与「这页回答哪个问题」的唯一来源；此前 31 处引用、13 个名字里有两处一物两名；扫描正则用 `\W` 挡不住 CJK，改成 `\p{L}\p{N}` 才真的在看 | `spec/PANEL.md`、`NAMING.md` |
| D75 | 采纳外部产品设计判据 | ✅ `mblode/agent-skills` 的 `product-design`（MIT）只作开发期判据，不进 APK 不进仓库；其余同类技能是增长漏斗模板，撞 `never` 清单，不采纳 | `docs/PROVENANCE.md` |
| D76 | 大人与老人两档的约定项不含题目 | ✅ 该档的约定项种类写在 `agreement.defaults` 的 `dueKinds`，内核出到期项前先读它；孩子两类都要，大人只要运动，老人只留时长；题仍是可选内容 | `spec/PROFILE.md#PROFILE-11` |
| D77 | 计时不跨设备合并 | ✅ 一台设备一本账，过滤只在 `core/ledger` 的 `for_profile`；面板要分行走 `by_device`；手机与电视的直连只承载体感与视觉两类，画面与关键点不出手机 | `spec/DAY.md#DAY-10`、`SENSE-06` |
| D78 | 不做周报 | ✅ 没有定时推送、没有区间对比；只有面板上一页「这段时间的账」，默认七天窗口，每行必须指明来自哪一种事件，只给本人看；`never` 词表用 `neverFrom` 指向 `agreement.panel.never`，不抄第二份 | `spec/REPORT.md` |
| D79 | 共看、在场提示、家人原话不做 | ✅ 走退役而不是重写：`/api/cowatch`、`/api/messages` 进 `retired.endpoints`，`coWatch` 与 `presence` 进 `retired`；面板 12 页；对偶量 `withMs` 失去来源，一起看了多久不再显示 | `contract.json#retired` |
| D80 | 面板 12 页界面、L3 授权入口、他人身份录入推到 2.0 / 3.0 | ✅ 1.0 的验收口径是四条（设备内算结论、设备内记事件流、措辞由内核与契约给、设备测试自动跑），这三项是界面里程；首启那句指向不存在的页，用 `panel.availability` 写明「这条路径要到 2.0」 | `contract.json#panel.availability` |
| D81 | 电视端做成开机启动的那个 app，并可指定自动打开某个应用 | ✅ 开机启动由电视设置里的启动项指过来，本应用不自启；不占全屏（前台计时看的是现在前面是什么）；例外只有首启六步与只读状态屏；实测交回前台 190ms / 287ms | `spec/LAYER.md#LAYER-14`、`facts/DEVICES.md#F36` |
| D82 | K12 题库与知识大纲以第三方内容包装进来 | ✅ 源 `cn-math-taxonomy`（CC BY-NC 4.0）走 `license.conditional`：只在 `distribution: private` 下发；只绑义务教育段；预设「手上有那一本教材」的题在导出时滤掉；358 道语文题的引用未滤，写在 PROVENANCE | `contract.json#contentPack` |
| D83 | 角落宠物是读数的一种形状 | ✅ 借 playpets 的形状语言与帧循环节省法，不搬养成件；`pet.noProgressFields` 与 `pet.neverState` 钉死不许有 bond/mood/hunger/level 与饿困失望想你那批状态；换一只的成本是 0；默认关，只在实测名单里的机型画 | `contract.json#pet`、`facts/DEVICES.md#F37` |
| D84 | 包里的题真的被取出来 | ✅ 取题与验包同一个 `model/pack.rb`；顺序确定（按 id 排）；答没答过靠 `ANSWER.questionId` 判，不另存表；池空就落空到下一层；导出时滤掉 `verify` 为空的 567 道题（10129 → 9562）；开包时建一次知识点索引 | `spec/PACK.md#PACK-06` |
| D85 | 只读状态屏加一行「这台设备带没带题库」 | ✅ 那是声明不是推断：`contentPack.onDevice.carried`（现 false），措辞由 `model/content.rb` 一处拼，两个内核同源；`carried` 改 true 时这道门去 APK assets 验包真在 | `contract.json#contentPack.onDevice` |
| D86 | `GET /api/topics` 有答处了 | ✅ 大纲只从包里的两张表答（`model/pack.rb` 的 `outline`），绑定表外的年级答契约里那条拒绝；1.0 没有服务端进程，端点名就是同机那处查询的名字；大纲不另存一份 | `contract.json#endpoints`、`PACK-05` |
| D87 | 三块全屏屏改成一条竖链 | ✅ 顺序 badge → 正文 → panels → foot，字号按屏分两档，读不完时在脚注补一句（话在 `deviceScreen.overflowNote`）；第 13 道自检测四块边界两两不叠；`build-apk.sh` 编译前先删上一轮 APK | `facts/DEVICES.md#F22` |
| D88 | 更正 F17：这一屏的字形通路现在红 | ✅ 手机上状态屏每个汉字画成同一个缺字字形，这条现在红，且没有一道自检验证屏上的字形通路（`glyphs` 量的是离屏小图）；随包 TTF 与 `fontFamily="sans-serif"` 两条已试无效 | `facts/DEVICES.md#F23`、`#F17` |
| D89 | 观看时长由这台自己结算 | ✅ 口径是「从这一屏打开那个应用的那一段」，不是「电视开着多久」；HOME 走开那一段不算；结算只在回到状态屏那一刻；音轨两条读数在这台量不出来，只当旁证 | `contract.deviceWatch`、`facts/DEVICES.md#F40` |
| D90 | 1.0 不写这台答不了的到期项 | ✅ 开关是 `contentPack.onDevice.carried`；带不了题库就不把 `quiz` 摆成答得了的到期项，`deficit` 按「没有」给，句子换 `commitState.sentences.dueNoPack`，`focused` 一律不站，`panels` 去掉角标剩余 | `spec/COMMIT.md#COMMIT-12` |
| D91 | 国内装电视的装机走四条走法，adb 排最后 | ✅ 常规是包工具 / U 盘 / 手机传包 / adb，只有禁装第三方包的固件才只剩 adb；按机型写的指引推到手机端；装机是文档活，不是里程碑 | `docs/install.md §1`、`PROVENANCE.md §8` |
| D92 | 计时两条来源：使用情况访问优先，交接口兜底 | ✅ 给了使用情况访问 → 回到本屏时一次「补算」今天那个应用的前台累计；没给 → 用 D89 的前台交接；「按亮屏时间计」从兜底里撤掉（它量的是屏亮着，且亮屏时长本身也要使用情况访问）；一天只由一种来源记账 | `contract.deviceWatch.timeSources`、`DAY-12` |
| D93 | 1.0 的装机就一份装机单加一条命令 | ✅ 产物是文档 + `sh tools/tv-install-1.0.sh --serial=…`（通不通 → 打包 → 装 → 授权 → 起界面 → 跑设备测试，最后这步不算绿就不算装好）；不做成产品功能；补上仓库里一直没写过的 `Makefile` | `docs/install.md §2` |
| D94 | 1.0 的角落那块做在应用内常驻 | ✅ 前台就在角上，不阻断、不因到期项出现或消失、不靠权限；屏外的悬浮窗留着不追（要画就得挑一条重权限，见 D98）；画哪只由内核的实测名单答 | `spec/PET.md#PET-09`、`facts/DEVICES.md#F43` |
| D95 | 开发调试态是一个设备本地文件 | ✅ 文件名从契约读；写了就在 `quietFromHour`（18:00）起把本设备的呈现上限压到 `ceiling`（L1.5）；只归 tv 装配，不改判定；产品里没有「勿扰模式」这一项 | `spec/LAYER.md#LAYER-15` |
| D96 | 暂停请求只在浮动层那一路发 | ✅ 发不发由落层说（≥ `overlay.fromTier`），不由形态说；角标与状态屏那一路永远 `badgeOnly`；电视端反复按 `MEDIA_PAUSE` 的调试停了（F12 两台各 0/20） | `spec/LAYER.md#LAYER-16` |
| D97 | 读同类开源项目 StudyOnTV 之后的四条采纳 | ✅ 通路失效要画在屏上（已在 `DAY-12`）；补算必须写进同一份事件流；真做暂停是音频焦点 + 可恢复静音；家长面板可以是受控设备自己起的局域网 HTTP 页面（备选）；不跟常驻轮询与姿态换时长 | `PROVENANCE.md §8` |
| D98 | 悬浮窗有两条通路，1.0 不索取无障碍 | ✅ `TYPE_APPLICATION_OVERLAY` 要那条授权（约 4 秒时限、覆盖安装会清）；无障碍那一路的 `TYPE_ACCESSIBILITY_OVERLAY` 不要授权（F43 实测）。1.0 不弹这层的唯一理由是落层没到 L2，不是画不出来 | `facts/DEVICES.md#F43`、`#F30` |
| D99 | 验证浮层通路就点名一次，不自改产品规则 | ✅ 调试文件写 `overlay` 是开发者点名的一次测量，自证同时带 `forced:true` 与 `productSurface`；量到的是 F44：这台电视画得出来；同时修 D95 的一处错（写 `off` 也曾算调试态开着） | `contract.json#layering.debug.values` |
| D100 | 门禁修回「跑得完、红得了」 | ✅ 已定并落：门序重排（纯文本与纯 Ruby 先跑）、编译器从 `/tmp` 搜到 `~/.cache/youban-kotlin`、夹具慢的地方改成每 World 一次派生（15 分钟 → 88 秒）、管道退出码不再吃掉失败、一个数只钉一处（场景行号只在 `LAYERING.md §2`）、`Dir.mktmpdir` 用完即删、文档门扫不到文件即红 | `docs/STATUS.md` |
| D101 | 构建与测试走 Gradle，写作规矩进棘轮门 | 🚧 开始落：`:core`（Kotlin JVM，字节码仍 1.8）进了 Gradle，6 个 JUnit 直接跑 `Kernel.state`；Gradle 的输出改到 `core/build/gradle/`，`build-apk.sh` 守卫「同一个目录不许有两份字节码」（两份都递 d8，到真机装机那步才碎，本地十道门当时全绿）；写作规矩进 `make check`（违规数只准降），`docs/DECISIONS.md` 每条压成一句结论 | `docs/CLEANUP.md`、`docs/WRITING.md`、`core/build.gradle.kts` |

## 待实测的机型量与暂定阈值

这些不是决策，是**还没量到的数**。门槛只写在 `facts/probes/` 里，`tools/probe-gate.sh` 校验样本、
门槛与 `facts/DEVICES.md` 措辞三者一致。

| # | 待测项 | 阈值与跑法 | 影响 |
|---|---|---|---|
| F12 | 各机型「请求播放器暂停」的响应率 | 后台探针逐机型统计，≥95% 才算可用；每台样本 ≥20 次（暂定值） | `focused` 只在达标机型作默认档，否则 ambient 并写明原因（D36） |
| F13 | 手机端姿态计次的误计率 | 首次标定连续 20 次自测，≤5% | 摄像头通道默认关；未达标停在加速度计节律 + 手动确认（D36、D4） |
| E1 | 事件账的读放大 | 硬顶 = 不掉帧（单帧 16ms）；软顶 = 状态端点 P95 ≤ 60ms；超线即改为按天物化投影 | 投影表在同一事务内维护（`DAY-06`） |
| E2 | 契约生成的构建耦合 | 一条 `make contract` 产出；CI 校验生成物时效与 `protocolVersion` 一致 | 随 `tools/` 在 M1 实现（`ARCHITECTURE.md §1`） |
| E3 | 一天几千条事件时的首页耗时 | 并入 E1 的基线实测 | 不阻塞：先按事件流直算，超线才物化 |
