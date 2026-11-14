# 一处入口：`make check` = 仓库里现在真的有的那几道门（ARCHITECTURE.md §1 那张图指的就是这一份）。
#
# 为什么要有它：文档里到处写「每片收口跑一次 make check」（ROADMAP.md §原则、ARCHITECTURE.md §1），
# 而这份文件一直没写——那就是文档在承诺一个不存在的入口。要么补上，要么把那些引用删掉；补上。
# 每一项都是**已在跑的**门：不在这里新开规则，也不把还没实现的说成实现了。
#   · 契约引用完整性（夹具与 spec 引的契约 id 都在）    tools/check-contract-refs.sh
#   · 夹具本身（Ruby 那份规范模型跑全部用例）            tools/run-fixtures.rb
#   · 夹具词汇与结构 + 两个内核对齐                  tools/check-fixtures.sh（内含 align-core）
#   · 装包清单与声明的权限一致                          tools/check-manifest.rb
#   · 内容包那道门（许可、验包、署名落点）              tools/check-packs.rb
#   · 探针门槛那一条（F12 的样本数与降档口径）          tools/probe-gate.sh
#   · 电视端设备测试清单的结构（引用不许自己写期望）    tools/check-tv-list.rb
#   · 内核纯逻辑单测（JVM，Gradle）                    make test → :core:test
#   · 文风棘轮（违规数只准降）                        tools/check-prose.rb
#   · 文档新鲜度（链接、仓内路径、README 那句「现在的数字」）  tools/check-docs.rb
# 顺序要记一句：`check-fixtures.sh` 只查夹具的**词汇与结构**，不跑断言。第一版只串了它，于是 805 条断言一条没跑，
# 而 `make check` 是绿的——PANEL-01 那条自己红了一次才被看见（D93）。所以这一份里先跑 `run-fixtures.rb` 再跑词汇门。
# 同一类坑在管道上还会再犯一次：`ruby tools/run-fixtures.rb | tail -4` 的退出码是 tail 的，
# 夹具红了 make 也是绿的——现在走 bash -o pipefail，并把那两份输出落到 tmp/ 给文档门读。
# 另一面同一次修掉：check-fixtures.sh 里那句 `align-core.rb | tail -1` 让「两个内核逐位相同」这道
# 门红不了——把 core/build/classes 整个搬走它仍退 0（反证见 tools/check-fixtures.sh 那一行）。
#
# 顺序的第二条（2026-11-13 改）：原先 `check: core` 把编译器排在最前，编译器一缺，839 条夹具
# 一条也跑不到。现在纯文本与纯 Ruby 那六道先跑，**最后**才编内核跑对齐——缺编译器只挡它自己那一道。
# 编译器就位一条命令：make setup。真机那一道不在这里——它要连着设备：`sh tools/tv-install-1.0.sh --serial=<序列号>`（docs/install.md §2）。

.PHONY: check setup core test install clean prose prose-baseline

# 纯逻辑单测的运行位置（学 StudyOnTV：一个 Gradle 目标，不手搭 kotlinc）。
GRADLE ?= $(HOME)/gradle-8.13/bin/gradle

check:
	@mkdir -p tmp
	@printf '%s\n' '── 契约与夹具引用'
	@sh tools/check-contract-refs.sh
	@printf '%s\n' '── 装包清单'
	@ruby tools/check-manifest.rb
	@printf '%s\n' '── 电视端设备测试清单'
	@ruby tools/check-tv-list.rb
	@printf '%s\n' '── 内容包那道门'
	@ruby tools/check-packs.rb
	@printf '%s\n' '── 探针门槛'
	@sh tools/probe-gate.sh
	@printf '%s\n' '── 夹具（Ruby 那份规范模型跑全部用例）'
	@bash -o pipefail -c 'ruby tools/run-fixtures.rb | tee tmp/gate-fixtures.txt | tail -4'
	@printf '%s\n' '── 内核编译 + 两个内核对齐（缺编译器就红在这一道，前面的已跑完）'
	@sh tools/build-core.sh
	@bash -o pipefail -c 'sh tools/check-fixtures.sh | tee tmp/gate-align.txt'
	@printf '%s\n' '── 内核纯逻辑单测（JVM，不起 Android；Gradle 目 :core:test）'
	@$(MAKE) --no-print-directory test
	@printf '%s\n' '── 文档新鲜度'
	@ruby tools/check-docs.rb
	@printf '%s\n' '── 文风棘轮（规矩见 docs/WRITING.md）'
	@ruby tools/check-prose.rb
	@printf '%s\n' 'make check：以上各项都过了。真机那一道：sh tools/tv-install-1.0.sh --serial=<序列号>'

# 编译器就位：一条命令，不靠 /tmp 里恰好还留着那一台（tools/setup-toolchain.sh）。
setup:
	@sh tools/setup-toolchain.sh

core:
	@sh tools/build-core.sh

# 纯逻辑单测：跑在 JVM 上，不装 Android、不起模拟器。这一道用 Gradle（不是 tools/build-core.sh 那一句 kotlinc），
# 因为 Gradle 能把依赖、测试发现、报告都管起来；缺 Gradle 只挡这一道，前面的门已跑完。
# 带 tail 就要带 pipefail：管道尾的退出码是 tail 的，不带那一句红不了（D100 同一类坑）。
test:
	@test -x $(GRADLE) || { echo '找不到 Gradle：$(GRADLE)（用 make test GRADLE=… 指到真路径，不要去掉这一道）'; exit 1; }
	@bash -o pipefail -c 'JAVA_HOME=$${JAVA_HOME:-/opt/homebrew/opt/openjdk@17} $(GRADLE) --no-daemon --console=plain :core:test | tail -12'

# 装机那一条（adb 那条走法）：docs/install.md §2。
install:
	@test -n "$(SERIAL)" || { echo '要 SERIAL=<序列号>，例如 make install SERIAL=192.168.1.44:5555'; exit 2; }
	@sh tools/tv-install-1.0.sh --serial=$(SERIAL)

clean:
	@rm -rf core/build .gradle build tmp/gate-*.txt /tmp/youban-build-*
	@printf '%s\n' '删掉的是构建产物与本次门的输出；contract/ 与夹具一份没动'

# 文风棘轮：报当前违规数 / 清完一批之后下调基线（docs/WRITING.md）。
prose:
	@ruby tools/check-prose.rb --report

prose-baseline:
	@ruby tools/check-prose.rb --baseline
