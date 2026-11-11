#!/usr/bin/env ruby
# 这条探针只回答一个问题：「这台设备自己能不能知道现在有没有在放声音」。
# 为什么要它：电视端的 WATCHED 今天只能从 adb 的广播进来（StateReceiver），设备自己不动，
# 就谈不上「拿回家就能玩」。而要不要用某条读数当「在看」的判据，不能由我猜——
# 先两边对采拿真实样本（F12 那条规矩：量到了才改默认）。
#
# 广播一律点名发（-n）：隐式那条在 8.0 之后叫不醒后台的应用（实测 logcat：Background execution not allowed）。：
#   应用侧  AudioManager.isMusicActive()，每秒一行写 youban-watch.jsonl（单调钟 + 布尔）
#   adb 侧  dumpsys audio 里带 USAGE_MEDIA 的 AudioTrack 有没有在 started/running
# 两边对不上就是量具或判据有问题，不许挑一边信。
#
# 用法：
#   ruby tools/tv-watch-probe.rb --serial=… --seconds=40 --phase=idle   # 什么都不放：误计率
#   ruby tools/tv-watch-probe.rb --serial=… --seconds=30 --phase=tone   # 自己放音：仪器通不通
#   ruby tools/tv-watch-probe.rb --serial=… --seconds=60 --phase=play   # 你手动放片：真实场景
$LOAD_PATH.unshift File.expand_path('../model', __dir__)
require 'json'

pick = ->(k, d) { (ARGV.find { |a| a.start_with?("--#{k}=") } || "--#{k}=#{d}").split('=', 2)[1] }
serial = pick['serial', '']
sec = pick['seconds', '40'].to_i
phase = pick['phase', 'idle']
sec = 60 if phase == 'play' && sec < 60

def adb(serial, *args)
  out = `adb -s #{serial} #{args.join(' ')} 2>/dev/null`
  [out, $?.exitstatus]
end

# adb 侧那条读数：有 USAGE_MEDIA 的轨在 started/running 就算「在放」
def adb_active(serial)
  out, _ = adb(serial, 'shell', 'dumpsys', 'audio')
  out.each_line.any? { |l| l.include?('USAGE_MEDIA') && l =~ /state:(started|running|paused\s*\()/ && !l.include?('state:idle') }
end

def adb_focus(serial)
  out, _ = adb(serial, 'shell', 'dumpsys', 'window')
  (out[/mCurrentFocus=.*?\s([A-Za-z0-9._]+\/[A-Za-z0-9._]+)/, 1] || '?')
end

puts "阶段 #{phase} · 采 #{sec} 秒 · 设备 #{serial}"
stop = -> { adb serial, 'shell', 'am', 'broadcast', '-n', 'com.youban.tv/.StateReceiver',
             '--es', 'debug', 'watch', '--es', 'on', 'off' }
focus = adb_focus(serial)
if focus =~ /screensaver|keyguard/i
  abort "屏现在是 #{focus}——设备在休眠/屏保，这一段采了不算数；先唤醒（input keyevent 224）再跑"
end
stop.call # 先停再开：应用进程活着时重复 on 会被「已经在采」挡回去，那样读到的是上一轮的旧样本
case phase
when 'tone'
  adb serial, 'shell', 'am', 'broadcast', '-n', 'com.youban.tv/.StateReceiver', '--es', 'debug', 'tone'
when 'play'
  puts '  现在请在电视上开始播放一段带声音的内容（这一段我只采，不动设备）'
end
adb serial, 'shell', 'am', 'broadcast', '-n', 'com.youban.tv/.StateReceiver', '--es', 'debug', 'watch', '--es', 'on', 'on'

series = []
t0 = Time.now
while Time.now - t0 < sec
  active = adb_active(serial)
  series << { t: (Time.now - t0).round(1), adb: active, focus: adb_focus(serial) }
  sleep [1.0 - ((Time.now - t0) % 1.0), 0.05].max
end
stop.call

out, st = adb serial, 'shell', 'cat',
            '/storage/emulated/0/Android/data/com.youban.tv/files/youban-watch.jsonl'
abort "读不到应用侧那份（exit=#{st}）：设备上的量具没跑起来" if st != 0
mine = out.each_line.map { |l| JSON.parse(l) rescue nil }.compact
abort '应用侧一份是空的：这条读数一次都没被读到' if mine.empty?

mine_on = mine.count { |s| s['active'] }
adb_on = series.count { |s| s[:adb] }
puts "  应用侧 #{mine.size} 次里 #{mine_on} 次在放 · adb 侧 #{series.size} 次里 #{adb_on} 次在放"
puts "  前台：#{series.map { |s| s[:focus] }.group_by { |f| f }.map { |f, a| [f, a.size] }.sort_by { |_, n| -n }.first(3).map { |f, n| "#{f}×#{n}" }.join(' · ')}"
puts '  两边次数不一致：要么量具两边读的不是同一件事，要么采样窗口错位——不许挑一边信' if mine_on != adb_on
