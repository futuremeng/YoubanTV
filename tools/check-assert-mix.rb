#!/usr/bin/env ruby
# 这一道只回答一个问题：838 条断言各自在测什么。
#
# 为什么要数这个数：`model/` 那份 Ruby 规范模型、`tools/run-fixtures.rb` 那个 2,212 行的执行器，
# 加起来的重量取决于断言里有多少是真的在测设备行为。测的是常量表、文档表、契约形状的那部分，
# 不需要一颗第二内核来答（见 docs/CLEANUP.md）。
#
# 用法：ruby tools/check-assert-mix.rb
require 'yaml'
require 'set'

ROOT = File.expand_path('..', __dir__)
$LOAD_PATH.unshift File.join(ROOT, 'model')
require File.join(ROOT, 'tools', 'run-fixtures') # 那份文件只在直接运行时才跑用例，require 只取常量

DERIVED_KEYS = File.read(File.join(ROOT, 'tools', 'run-fixtures.rb'))
                 [/  def derived_values_now\n(.*?)\n  end\n/m, 1].to_s
                 .scan(/'([A-Za-z0-9_]+)'\s*=>/).flatten.to_set
SHARED = World::SHARED_OUTPUT_FIELDS.to_a.to_set
VERDICT = World::VERDICT_FIELDS.keys.to_set

# 判定行为类的谓词：答的是「这一轮发生了什么」，不是「表对不对」
BEHAVIOR = %w[events noEvents shown notShown allowed accepted applied effective delta status tier
              mode surface notify checklist writable kpState defaultsOnly capability value unchanged
              sameAs before due verdicts].freeze
META = %w[sameSource absent presentIn].freeze

buckets = Hash.new(0)
assertions = 0
checks = 0
Dir[File.join(ROOT, 'fixtures', '*.yaml')].sort.reject { |f| f.end_with?('vocab.yaml') }.each do |f|
  YAML.load_file(f).each_value do |entry|
    Array(entry['cases']).each do |c|
      Array(c['expect'] || {}).each do |key, val|
        assertions += 1
        names = key.to_s == 'value' && val.is_a?(Hash) ? val.keys.map(&:to_s) : [key.to_s]
        names.each do |name|
          checks += 1
          # 顺序就是优先级：先问这是不是设备行为（事件、显示、允许…），再问它是不是一个表里的数。
          # 反过来会把 events 这类行为谓词归进「表」这一类——derived_values 里几乎什么键都有。
          bucket = if SHARED.include?(name) then '内核结论 CommitState 的字段 → Kotlin 单元测试'
                   elsif VERDICT.include?(name) then '判定字段（status / tier / mode / wording）→ Kotlin 单元测试'
                   elsif BEHAVIOR.include?(name) then '设备行为（事件、显示、允许、生效）→ Kotlin 单元测试'
                   elsif META.include?(name) then '来源与禁止字段自查 → 一致性检查脚本'
                   elsif DERIVED_KEYS.include?(name) then '登记表常量、文档表、契约形状 → 一致性检查脚本'
                   else '其他'
                   end
          buckets[bucket] += 1
        end
      end
    end
  end
end

puts '--- 断言各自在测什么 ---'
buckets.sort_by { |_, x| -x }.each { |k, x| puts format('%-46s %5d  %3.0f%%', k, x, 100.0 * x / checks) }
puts "#{assertions} 条断言展开成 #{checks} 个检查项（`value:` 里每个字段算一项）"
