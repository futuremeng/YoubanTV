# 这一台设备的观看时长这一条（D89、D92）：口径、来源与措辞只在契约 deviceWatch 那一处。
# 为什么要单独立一处：这台设备记账的口径是「从这一屏打开那一个 app 那一段」，而这一段的账有两种现值
# （按使用情况访问补算 / 按前台交接结算）。这两句话要是写在 Java 里，面板、夹具、屏上就各有一份，
# 改一处漏两处。
require 'json'

module Core
  module Watch
    ROOT = File.expand_path('..', __dir__)
    CONTRACT = JSON.parse(File.read(File.join(ROOT, 'contract/contract.json')))
    CONF = CONTRACT.fetch('deviceWatch') {}
    SOURCES = CONF['timeSources'].to_a

    # 这台这一台的账按哪一种来源计：按 timeSourceOrder 那一张表找第一条能用的。
    # 表里没有来源、或来源要的能力不认识，一律报错——不许在模型里补一条口径（D45）。
    def self.time_source(usage_access: false)
      id = CONF['timeSourceOrder'].to_a.find do |i|
        row = SOURCES.find { |r| r['id'].to_s == i.to_s }
        raise "deviceWatch.timeSourceOrder 里的 #{i.inspect} 在 timeSources 里没有定义" if row.nil?

        case row['requires'].to_s
        when '' then true
        when 'usageAccess' then !!usage_access
        else raise "deviceWatch.timeSources 要的是不认识的能力 #{row['requires'].inspect}"
        end
      end
      raise 'deviceWatch.timeSourceOrder 里没有一条现在能用的来源' if id.nil?

      SOURCES.find { |r| r['id'].to_s == id }
    end

    # 只读那一屏那一行：两个内核都从这一处拼，屏上那行数字的现值因此不会两边各说一句。
    def self.line(usage_access: false)
      time_source(usage_access: usage_access)['line'].to_s
    end

    # 这台现在按哪一种来源计（夹具用它，不拿整句比）。
    def self.time_source_id(usage_access: false)
      time_source(usage_access: usage_access)['id'].to_s
    end

    # 这一台设备一天只由一种来源记账——换权限不许在同一天里把两种来源相加（D92）。
    def self.one_source_per_day?
      CONF['oneSourcePerDay'] ? true : false
    end

    # 这条记的是哪一种（夹具用它，不拿整句比）。
    def self.how
      CONF['how'].to_s
    end

    # 交接那一段用哪个钟量的：写在 handoff 那一行里（DAY-07 那一家）。
    def self.handoff_clock
      row = SOURCES.find { |r| r['id'].to_s == 'handoff' }
      raise 'deviceWatch.timeSources 里没有 handoff 那一行：交接那一段的钟没处写了' if row.nil?

      row['clock'].to_s
    end

    # 这一段的账算不算：只由 contract.deviceWatch.via 那一张表答。
    # 表里没有这个来路直接报错——不许在模型里补一条口径（D45：一类规则只留一处）。
    # 如实一句：这道守卫没有对应的夹具场景（下面的反证只照得到「恒真/恒假」两条），
    # 要让它活着的办法是在契约里塞一条假来路跑一把，那得先有「这条要红」那种断言。
    def self.counted?(via)
      row = CONF['via'].to_a.find { |r| r['id'].to_s == via.to_s }
      raise "contract.deviceWatch.via 里没有 #{via.inspect}：这一段的口径得先写进契约，不在这里补" if row.nil?

      row['counted'] ? true : false
    end

    # 算的那一段由哪一种事实带来；不算的就是没有这条来源。
    def self.source(via)
      counted?(via) ? how : 'none'
    end

    # 不算的那几条有几条（夹具用它，免得「不算」那半边只写在人读的那句里）。
    def self.never_counted
      CONF['via'].to_a.count { |r| !r['counted'] }
    end
  end
end
