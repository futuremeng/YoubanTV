# 一处入口：`make check` = 仓库里现在真的有的那几道门（ARCHITECTURE.md §1 那张图指的就是这一份）。
#
# 为什么要有它：文档里到处写「每片收口跑一次 make check」（ROADMAP.md §原则、ARCHITECTURE.md §1），
# 而这份文件一直没写——那就是文档在承诺一个不存在的入口。要么补上，要么把那些引用删掉；补上。
# 每一项都是**已在跑的**门：不在这里新开规则，也不把还没实现的说成实现了。
#   · 契约引用完整性（夹具与 spec 引的契约 id 都在）    tools/check-contract-refs.sh
#   · 夹具本身（Ruby 那份规范模型跑全部用例）            tools/run-fixtures.rb
#   · 夹具词汇与结构 + 两个内核逐位相同                  tools/check-fixtures.sh（内含 align-core）
#   · 装包清单与声明的权限一致                          tools/check-manifest.rb
#   · 内容包那道门（许可、验包、署名落点）              tools/check-packs.rb
#   · 探针门槛那一条（F12 的样本数与降档口径）          tools/probe-gate.sh
#   · 电视端设备测试清单的结构（引用不许自己写期望）    tools/check-tv-list.rb
# 顺序要记一句：`check-fixtures.sh` 只查夹具的**词汇与结构**，不跑断言。第一版只串了它，于是 805 条断言一条没跑，
# 而 `make check` 是绿的——PANEL-01 那条自己红了一次才被看见（D93）。所以这一份里先跑 `run-fixtures.rb` 再跑词汇门。
# 真机那一道不在这里——它要连着设备：`sh tools/tv-install-1.0.sh --serial=<序列号>`（docs/install.md）。

KERNEL = core/build/classes

.PHONY: check core install clean

check: core
	@printf '%s\n' '── 契约与夹具引用'
	@sh tools/check-contract-refs.sh
	@printf '%s\n' '── 夹具（Ruby 那份规范模型跑全部用例）'
	@ruby tools/run-fixtures.rb | tail -4
	@printf '%s\n' '── 夹具词汇与结构 + 两个内核对齐'
	@sh tools/check-fixtures.sh
	@printf '%s\n' '── 装包清单'
	@ruby tools/check-manifest.rb
	@printf '%s\n' '── 内容包那道门'
	@ruby tools/check-packs.rb
	@printf '%s\n' '── 探针门槛'
	@sh tools/probe-gate.sh
	@printf '%s\n' '── 电视端设备测试清单'
	@ruby tools/check-tv-list.rb
	@printf '%s\n' 'make check：以上各项都过了。真机那一道：sh tools/tv-install-1.0.sh --serial=<序列号>'

core:
	@sh tools/build-core.sh

# 装机那一条（adb 那条走法）：docs/install.md §2。
install:
	@test -n "$(SERIAL)" || { echo '要 SERIAL=<序列号>，例如 make install SERIAL=192.168.1.44:5555'; exit 2; }
	@sh tools/tv-install-1.0.sh --serial=$(SERIAL)

clean:
	@rm -rf core/build /tmp/youban-build-*
	@printf '%s\n' '删掉的是构建产物；contract/ 与夹具一份没动'
