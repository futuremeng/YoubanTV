# 角上那一块的自检（spec/PET.md#PET-07、D83）——单独一个文件：这条要自己摆输入、自己离开前台，
# 交给上一条自检的收尾去量会量到进程被回收之后（这台设备真的会回收本进程，见 facts/DEVICES.md#F37）。
#
# 判定只有一句：**名单说了算**。这台设备的机型在 contract.pet.appearance.measuredOn 里，
# 那一块就必须画出来且不压字幕；不在里面就必须连那张图都不解——「默认关」说的就是这一条。
# 依赖 tv-at.rb 里已经定义好的 shell / broadcast / overlay_record / APK_* 那几个（require 的位置在那之后）。

# 这一条量**应用内那一角**（spec/PET.md#PET-09、D94）：1.0 那一角不靠那一层、不靠那条授权，
# 就画在这一屏里。以前的自检读 youban-overlay.json——那条路在 1.0 的现值下本就不该出现（LAYER-15），
# 于是那条自检只能一直红着说「那一张没出来」。现在读你画在哪儿，就读那份现值。
def probe_pet(args)
  return [false, "没装 #{APK_PACKAGE}：先 sh device/android/build-apk.sh && adb install -r"] if
    shell(args, "pm list packages #{APK_PACKAGE}").strip.empty?

  model = shell(args, 'getprop ro.product.model').gsub(/\r/, '').strip
  return [false, '读不到这台设备的机型'] if model.empty?
  conf = JSON.parse(File.read(File.join(__dir__, '..', 'contract', 'contract.json')))['pet']
  listed = Array(conf['appearance']['measuredOn']).map(&:to_s).any? { |m| model.include?(m) || m.include?(model) }
  in_place = conf['inPlace'] || {}
  return [false, '契约里没有 pet.inPlace 那一格'] if in_place.empty?

  shell(args, "am force-stop #{APK_PACKAGE}")
  shell(args, "rm -f #{APK_FILES}/#{EVENTS_FILE} #{APK_FILES}/youban-petcorner.json")
  shell(args, 'input keyevent 224')
  shell(args, "am start -n #{APK_PACKAGE}/.MainActivity")
  sleep 4

  rec = JSON.parse(shell(args, "cat #{APK_FILES}/youban-petcorner.json").gsub(/\r\n?/, '')[/\{.*\}/])
  height = screen_height(args)

  unless listed
    return [false, "机型 #{model.inspect} 不在实测名单里却画了：#{rec['drawn'].inspect}"] unless rec['drawn'].nil?
    return [true, format('机型 %s 在名单外 · 那一角不存在 · 屏上其余一个字没动', model)]
  end

  return [false, "名单里有这台却没画：drawn=#{rec['drawn'].inspect} 为什么=#{rec['why'].inspect}"] if rec['drawn'].nil?
  return [false, "画的那一只不在内核那份名单答里：#{rec['drawn'].inspect}"] if rec['drawn'].to_s.empty?

  box = rec['rect']
  return [false, '画了却没有矩形（没量到还是没上屏？）'] unless box.is_a?(Array) && box.size == 4
  if box[0].negative? || box[1].negative? || box[2] > 3840 || box[3] > height
    return [false, "那一角跑到屏外了：#{box.inspect}（屏高 #{height}）"]
  end
  band = rec['subtitleBandTop'].to_i
  return [false, "那一角压进字幕带了：下边缘 #{box[3]} > #{band}"] if box[3].to_i > band

  # 不阻断那两条，各自量一处：焦点不许在它身上；帧循环要真的在走。
  return [false, '那一角吃焦点：focusable=true'] if rec['focusable']
  return [false, '那一角此刻握着焦点：hasFocus=true'] if rec['hasFocus']
  ticks = rec['ticks'].to_i
  return [false, '帧循环一次没走：ticks=0'] if ticks.zero?
  sleep (2 * (conf['appearance']['frameIntervalMs'].to_i.nonzero? || 1000)) / 1000.0 + 0.6
  later = JSON.parse(shell(args, "cat #{APK_FILES}/youban-petcorner.json").gsub(/\r\n?/, '')[/\{.*\}/])
  if later['ticks'].to_i <= ticks
    return [false, "帧循环停着：ticks #{ticks} → #{later['ticks'].inspect}（契约 #{conf['appearance']['frameIntervalMs']}ms 一帧）"]
  end
  if in_place['overlapSubtitleBand'] != false || in_place['focusable'] != false || in_place['surface'] != 'self'
    return [false, "契约 pet.inPlace 那几条不阻断的口径变了：#{in_place.select { |k, _| %w[overlapSubtitleBand focusable surface].include?(k) }.inspect}"]
  end
  unless rec['surface'] == 'self'
    return [false, "那一角报自己不在这一屏里：surface=#{rec['surface'].inspect}（应是 self——它不走那一层）"]
  end

  [true, format('机型 %s 在名单里 · 画了 %s · 落在角上 %s（字幕带上沿 %d）· 不吃焦点 · 帧走了 %d→%d 步',
                model, rec['drawn'].inspect, box.inspect, band, ticks, later['ticks'])]
end

# 本进程用了多少：这台电视上老那版 top 没有 -b、列位各家不同，dumpsys cpuinfo 闲置时根本不列这一行，
# 于是量硬事实——/proc/<pid>/stat 的 utime+stime 在一段墙钟里涨了几 tick。
# HZ 在这两台设备上没测，所以不换算成百分数：走与不走两个数一比就够（F37 要的就是这两个数）。
def jiffie_delta(args, seconds = 2)
  raw = shell(args, "pidof #{APK_PACKAGE}").gsub(/\r/, '')
  pid = raw.split.first
  return 'unknown(no-pid)' if pid.nil?

  first = proc_jiffies(args, pid)
  sleep seconds
  second = proc_jiffies(args, pid)
  return 'unknown(no-stat)' if first.nil? || second.nil?

  "#{second - first}/#{seconds}s"
end

# stat 第二个字段是进程名，里面可以带空格——从最后一个右括号之后切，不然整行的列位全偏（F20 那一类）。
def proc_jiffies(args, pid)
  raw = shell(args, "cat /proc/#{pid}/stat").gsub(/\r/, '')
  tail = raw[/\) (.*)\z/m, 1]
  return nil if tail.nil?

  cells = tail.split(/\s+/)
  cells.size < 13 ? nil : cells[11].to_i + cells[12].to_i
end

def screen_height(args)
  shell(args, 'wm size').gsub(/\r/, '')[/\d+x(\d+)/, 1].to_i
end
