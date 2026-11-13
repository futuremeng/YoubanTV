#!/usr/bin/env ruby
# 文档新鲜度门：文档不许比仓里的事实旧。
#
# 为什么要有这一道：README 那份文档表同时写着「D1–D39」「805 通过」「19 个场景」「14 道设备自检」
# 「326 个 case」，而真实数字早已是 D99 / 839 / 20 行 / 15 道 / 341 个。数字漂了没有门会响，
# 于是每一处引用它的地方都跟着一起旧。这一道就是把那几处钉在真的数字上（同 D93 的理由：
# 文档一直指着一个不存在的入口，那就补上入口或删掉引用）。
#
# 三件事，一件都不静默跳过：
#   1. 文档里的相对链接、以及反引号写出的仓内路径必须存在；
#   2. README 那句「现在的数字」必须等于真跑出来的数字——跑不出来的一律记「未核」，未核即红；
#   3. 契约的单一来源不许有第二份入库副本（assets 那一份由 build-apk.sh 每次打包重拷）。
#
# 用法：
#   make check                                   # 正常走法：那两份输出在 tmp/gate-*.txt 里
#   FIXTURES_OUT=<run-fixtures 的输出> ruby tools/check-docs.rb
# 数字来源缺失时这一道**红**并说明怎么让它绿——「跳过」不等于「通过」。

require 'json'
require 'open3'

ROOT = File.expand_path('..', __dir__)
FAILS = []
LINES = []

def note(msg)
  LINES << msg
end

def fail!(msg)
  FAILS << msg
end

def read(rel)
  File.read(File.join(ROOT, rel))
end

def tracked_files
  # 以前直接 backtick 拿结果、不看退出码：git 不在、或不在工作树里跑的时候拿到空表，
  # 下面链接与路径那两件就变成「0 处都指得到」而绿。checks.yml 每条带的那个 require_hits
  # 守卫，这一道原先没有。
  out = `git -C #{ROOT} ls-files 2>/dev/null`
  return [] unless $?.success?

  @tracked_files ||= out.split("\n")
end

def tracked?(rel)
  tracked_files.include?(rel)
end

# ── 1. 链接与路径 ────────────────────────────────────────────────────────────

# 规划中、还没落地成目录的路径——ARCHITECTURE §1 那张树与 §2 那份模块表声明过的模块名。
# 它们不是假路径，是还没开工的模块；哪一天真有了这个目录，就从这里划掉。
PLANNED = %w[
  panel/ sensor/ packs/starter-cc0/
  core/ledger core/day core/commit core/context core/session core/task core/ask core/srs
  core/profile core/plan core/enforcement core/capability core/store core/net core/log core/ui
  device/sense device/src/main/java/com/youban/device
].freeze

# 上游仓里的文件（docs/PROVENANCE.md §8 引的就是那一份），本仓不该有。
UPSTREAM = {
  'docs/PROVENANCE.md' => %r{\A(docs|packs)/},
  'THIRD_PARTY_NOTICES.md' => %r{\Apacks/}
}.freeze

def declared?(file, path)
  return true if PLANNED.any? { |p| path == p || path.start_with?(p) }

  re = UPSTREAM[file]
  !re.nil? && !path.match(re).nil?
end

def check_links
  n = 0
  bad = []
  tracked_files.grep(/\.md\z/).each do |f|
    File.readlines(File.join(ROOT, f)).each_with_index do |line, i|
      line.scan(%r{\]\(([^)\s]+)\)}) do |(target)|
        next if target.match?(%r{\A(https?:|#|mailto:)})
        path = target.split('#').first
        next if path.nil? || path.empty?

        n += 1
        full = File.expand_path(path, File.join(ROOT, File.dirname(f)))
        bad << "#{f}:#{i + 1} 这条链接指不到文件：#{target}" unless File.exist?(full)
      end
    end
  end
  bad.each { |b| fail!(b) }
  note "相对链接：#{n} 条都指得到文件" if bad.empty?
end

def check_paths
  checked = 0
  bad = []
  tracked_files.grep(/\.md\z/).each do |f|
    next if f == 'docs/ARCHITECTURE.md' # 那张树本身就是登记规划的地方

    File.readlines(File.join(ROOT, f)).each_with_index do |line, i|
      line.scan(/`((?:docs|spec|fixtures|tools|model|contract|core|device|panel|sensor|packs)\/[\w{\/}.,-]*\w\/?)`/) do |(raw)|
        raw.split('`,`').each do |p|
          p = p.sub(%r{\A\./}, '')
          next if p.include?('{') # fixtures/{day,sense}.yaml 那种展开写法

          path = p.split('#').first.sub(%r{/+\z}, '')
          next if path.empty? || declared?(f, path)

          checked += 1
          full = File.join(ROOT, path)
          ok = File.exist?(full) || Dir.exist?(full) || File.exist?(File.join(ROOT, path.sub(/\.(md|ya?ml|json|rb|sh|kt|java)\z/, '')))
          bad << "#{f}:#{i + 1} 这个仓内路径不存在：#{path}" unless ok
        end
      end
    end
  end
  bad.each { |b| fail!(b) }
  note "仓内路径引用：#{checked} 处都落在真实文件上（§1 树里声明的规划模块不计）" if bad.empty?
end

# ── 2. 数字：文档说的必须等于跑出来的 ────────────────────────────────────────

def gate_line(var, fallback, pattern)
  path = File.expand_path(ENV.fetch(var, File.join(ROOT, fallback)))
  return nil unless File.exist?(path)

  File.read(path).lines.grep(pattern).first.to_s
end

def tv_list_summary
  out, = Open3.capture2('ruby', File.join(ROOT, 'tools', 'check-tv-list.rb'), chdir: ROOT)
  [out[/(\d+)\s*步判定/, 1]&.to_i, out[/(\d+)\s*步设备自检/, 1]&.to_i, out.strip]
end

def check_numbers
  readme = read('README.md')
  skipped = []

  # 2a. 决策页最大的 D 号
  max_d = read('docs/DECISIONS.md').scan(/^\|\s*D(\d+)\s*\|/).flatten.map(&:to_i).max
  claim = readme[/D1[–-]D?(\d+) 决策/, 1]
  if claim.nil?
    fail! 'README 里找不到那句「D1–DN 决策」，这条没法核'
  elsif claim.to_i != max_d
    fail! "README 说 D1–#{claim}，docs/DECISIONS.md 里最大的号已是 D#{max_d}"
  else
    note "决策页：README 写的 D1–#{max_d} 与 DECISIONS 最大的号一致"
  end

  # 2b. 分层策略的场景行数
  rows = read('docs/LAYERING.md').lines.count { |l| l.match?(/^\|\s*\d+\s*\|/) }
  claim = readme[/(\d+) 个场景/, 1]
  if claim.nil?
    fail! 'README 里找不到那句「N 个场景」，这条没法核'
  elsif claim.to_i != rows
    fail! "README 说 #{claim} 个场景，docs/LAYERING.md 现数 #{rows} 行"
  else
    note "分层策略：#{rows} 个场景行，README 一致"
  end

  # 2c. 设备清单的步数
  steps, probes, raw = tv_list_summary
  m = readme.match(/(\d+)\s*步判定\s*\+\s*(\d+)\s*道设备自检/)
  if steps.nil? || probes.nil?
    fail! "读不出设备清单的步数：#{raw}"
  elsif m.nil?
    fail! 'README 里找不到那句「N 步判定 + M 道设备自检」，这条没法核'
  elsif m[1].to_i != steps || m[2].to_i != probes
    fail! "README 说 #{m[1]} 步判定 + #{m[2]} 道设备自检，`ruby tools/check-tv-list.rb` 现数是 #{steps} + #{probes}"
  else
    note "设备清单：#{steps} 步判定 + #{probes} 道自检，README 一致"
  end

  # 2d. 夹具断言条数（要 make check 刚跑过那一次的结果）
  total = (gate_line('FIXTURES_OUT', 'tmp/gate-fixtures.txt', /合计/) || '')[/通过\s*(\d+)/, 1]&.to_i
  claim = readme[/跑出的数是\s*(\d+)\s*通过/, 1]&.to_i
  if total.nil?
    skipped << '夹具条数：没拿到本次 run-fixtures 的输出——经 make check 跑，' \
               '或 FIXTURES_OUT=<那份输出> 再跑这一道'
  elsif claim.nil?
    fail! 'README 里找不到那句「跑出的数是 N 通过」，这条没法核'
  elsif claim != total
    fail! "README 说 #{claim} 通过，夹具这次跑出 #{total} 通过"
  else
    note "夹具：#{total} 条通过、0 失败、0 未支持，README 一致"
  end

  # 2e. 两个内核对齐的 case × 字段
  line = gate_line('ALIGN_OUT', 'tmp/gate-align.txt', /内核对齐/)
  cases = line ? line[/(\d+)\s*个 case/, 1]&.to_i : nil
  fields = line ? line[/(\d+)\s*个字段/, 1]&.to_i : nil
  m = readme.match(/(\d+)\s*个 case\s*×\s*(\d+)\s*个字段/)
  if cases.nil?
    skipped << '对齐的 case × 字段：没拿到 align-core 的输出——经 make check 跑，' \
               '或 ALIGN_OUT=<那份输出> 再跑这一道'
  elsif m.nil?
    fail! 'README 里找不到那句「N 个 case × M 个字段」，这条没法核'
  elsif m[1].to_i != cases || m[2].to_i != fields
    fail! "README 说 #{m[1]} 个 case × #{m[2]} 个字段，align-core 现数是 #{cases} × #{fields}"
  else
    note "两个内核对齐：#{cases} 个 case × #{fields} 个字段，README 一致"
  end

  # 2f. 面板页数
  pages = JSON.parse(read('contract/contract.json')).dig('panel', 'pages').size
  claims = readme.scan(/面板\s*(\d+)\s*页/).flatten.uniq
  bad = claims.reject { |n| n.to_i == pages }
  if bad.empty? && !claims.empty?
    note "面板页数：#{pages}，README 那 #{claims.size} 处引用一致"
  elsif !bad.empty?
    fail! "README 有 #{bad.size} 处说面板 #{bad.join('/')} 页，契约 `panel.pages` 是 #{pages} 页"
  else
    fail! 'README 里找不到「面板 N 页」这句，这条没法核'
  end

  # 2g. 夹具种类：README 那一行列出的必须就是 fixtures/ 里的那几份
  families = Dir.children(File.join(ROOT, 'fixtures')).grep(/\.yaml\z/)
                .reject { |f| f == 'vocab.yaml' }.map { |f| File.basename(f, '.yaml').upcase }.sort
  row = readme.lines.find { |l| l.include?('决策表与行为夹具') }
  if row.nil?
    fail! 'README 里找不到「决策表与行为夹具」那一行，这条没法核'
  else
    listed = row.scan(/`([A-Z]+)`/).flatten.sort
    missing = families - listed
    extra = listed - families
    if missing.any? || extra.any?
      fail! "夹具种类对不上：仓里有但 README 没列 #{missing.join('/')}；" \
            "README 列了但仓里没有 #{extra.join('/')}"
    else
      note "夹具种类：#{families.size} 份 yaml，README 列的就是这些"
    end
  end

  skipped.each { |s| fail! "未核（跳过 ≠ 通过）：#{s}" }
end

# ── 3. 单一来源不许有第二份入库副本 ─────────────────────────────────────────

def check_no_duplicate_copies
  copy = 'device/android/app/src/main/assets/contract.json'
  if tracked?(copy)
    fail! "#{copy} 入库了——它是 device/android/build-apk.sh 每次打包从 contract/contract.json " \
          '重拷出来的；入库就会漂（HEAD 上那一份已经和源头不一致过一次）。' \
          'git rm --cached 它并加进 .gitignore。'
  else
    note '契约只有一份入库副本：contract/contract.json（assets 那份由打包重拷，不入库）'
  end
end

# 扫不到文件就是这一道在空转，不许绿（同一个规矩已在 CI：每条带「扫到 0 个文件就红」的守卫）。
if tracked_files.empty?
  puts '文档新鲜度门：红'
  puts '  ✗ `git ls-files` 一个文件也没列出来——这一道在空转（不在 git 工作树里跑？git 不可用？）'
  exit 1
end

check_links
check_paths
check_numbers
check_no_duplicate_copies

LINES.each { |l| puts "  #{l}" }
if FAILS.empty?
  puts '文档新鲜度门：通过'
else
  puts '文档新鲜度门：红'
  FAILS.each { |f| puts "  ✗ #{f}" }
  exit 1
end
