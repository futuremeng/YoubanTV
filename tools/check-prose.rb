#!/usr/bin/env ruby
# 文风棘轮门（docs/WRITING.md）。
#
# 为什么是棘轮而不是一刀切：这个仓现在有一千多处代称与过程独白，一次判红等于把门永远关着。
# 学同类项目的 design-lint（上游是谁见 docs/PROVENANCE.md）：违规数**只准降不准升**，降了就把基线调小。
#
# 用法：
#   ruby tools/check-prose.rb              # 核：升了就红
#   ruby tools/check-prose.rb --baseline    # 把当前数写成基线（清完一批之后跑这个）
#   ruby tools/check-prose.rb --report      # 只报数，不判红
require 'set'

ROOT = File.expand_path('..', __dir__)
BASELINE = File.join(ROOT, 'tools', 'prose-baseline.txt')
EXEMPT = %w[docs/WRITING.md].to_set # 规矩本页要举反例，不扫自己

# 这些写法的共同毛病：读者必须去别处猜它指什么，或者读到的是一句过程独白而不是事实。
PATTERNS = {
  '代称：那一屏/档/台/格/处/层/路/角/块' => /那一[屏档台格处层路角块写]/,
  '代称：那条/那些/那句/那一' => /那(条|些|句|一)/,
  '代称：这台/那台/这一台/这两台' => /[这那][一两]?台/,
  '代称：这一条/这一句/这一格' => /这一[条句格些]/,
  '过程独白：反证/顺带/顺手/踩过/别再犯/白跑/白说/照着猜' => /反证|顺带|顺手|踩过|别再犯|白跑|白说|照着猜/,
}.freeze

FILES = [
  Dir['README.md'],
  Dir['docs/**/*.md'],
  Dir['spec/*.md'],
  Dir['model/*.rb'],
  Dir['tools/*.rb'],
  Dir['tools/*.sh'],
  Dir['core/src/**/*.kt'],
  Dir['device/android/app/src/main/**/*.{java,xml}'],
  Dir['contract/*.json'],
  Dir['fixtures/*.yaml']
].flatten.uniq.reject { |f| EXEMPT.include?(f.sub("#{ROOT}/", '')) }

def count(rel)
  path = File.join(ROOT, rel)
  return 0 unless File.exist?(path)

  File.readlines(path).sum do |line|
    PATTERNS.values.sum { |re| line.scan(re).size }
  end
end

def rel_files
  FILES.map { |f| f.sub("#{ROOT}/", '') }.sort
end

if ARGV.include?('--baseline')
  File.write(BASELINE, rel_files.map { |r| "#{r}\t#{count(r)}" }.join("\n") + "\n")
  puts "基线已写入 tools/prose-baseline.txt（#{rel_files.size} 个文件，共 #{rel_files.sum { |r| count(r) }} 处）"
  exit 0
end

if ARGV.include?('--report')
  rows_ = rel_files.map { |r| [r, count(r)] }.sort_by { |_, c| -c }
  rows_.first(14).each { |r, c| puts format('  %5d  %s', c, r) }
  puts "合计 #{rows_.sum { |_, c| c }} 处，扫了 #{rows_.size} 个文件"
  exit 0
end

base = File.exist?(BASELINE) ? {} : nil
if base.nil?
  puts '文风门：还没有基线。先跑 ruby tools/check-prose.rb --baseline'
  exit 1
end
File.readlines(BASELINE).each { |l| k, v = l.chomp.split("\t"); base[k] = v.to_i }

rows = rel_files.map { |r| [r, count(r)] }
worse = rows.select { |r, c| c > base.fetch(r, 0) }
better = rows.select { |r, c| c < base.fetch(r, 0) && base.key?(r) }
total = rows.sum { |_, c| c }

if worse.empty?
  puts "文风门：通过（合计 #{total} 处，与基线齐平或更低）"
  puts "比基线少了 #{better.size} 个文件，可以下调基线：ruby tools/check-prose.rb --baseline" unless better.empty?
  exit 0
end

puts '文风门：红——这些文件的违规数比基线高了（规矩见 docs/WRITING.md）'
worse.sort.each do |r, c|
  puts format('  ✗ %s：%d 处（基线 %d）', r, c, base.fetch(r, 0))
  File.readlines(File.join(ROOT, r)).each_with_index do |line, i|
    hit = PATTERNS.find { |_, re| line =~ re }
    puts "      #{r}:#{i + 1} #{hit.first}｜#{line.strip[0, 90]}" if hit
  end
end
exit 1
