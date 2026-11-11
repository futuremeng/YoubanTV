# 这一台设备的观看时长这一条（D89）：口径、措辞只在契约 deviceWatch 那一处。
# 为什么要单独立一处：这台设备记账的口径是「从这一屏打开那一个 app 那一段」，
# 这句话要是写在 Java 里，面板、夹具、屏上就各有一份，改一处漏两处。
require 'json'

module Core
  module Watch
    ROOT = File.expand_path('..', __dir__)
    CONTRACT = JSON.parse(File.read(File.join(ROOT, 'contract/contract.json')))
    CONF = CONTRACT.fetch('deviceWatch') {}

    # 只读那一屏那一行：两个内核都从这一处拼。
    def self.line
      CONF['line'].to_s
    end

    # 这条记的是哪一种（夹具用它，不拿整句比）。
    def self.how
      CONF['how'].to_s
    end

    # 那一段用哪个钟量的：只有一个答案，写在契约 clock 那一处（DAY-07 那一家）。
    def self.clock
      CONF['clock'].to_s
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
