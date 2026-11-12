# SPEC: COMMIT-01, COMMIT-02, COMMIT-03, COMMIT-04, COMMIT-05, COMMIT-09, COMMIT-11, LAYER-02, LAYER-07, PROFILE-10
# 约定引擎：status / due / 落层的单点实现。界面与设备端只读这里的结论（COMMIT-09）。
require 'json'

require_relative 'day'
require_relative 'capability'

module Core
  module Commit
    TIER_ORDER = %w[L0 L1 L1.5 L2 L3 L5].freeze
    # 形态首选层只由 due 的形状定，这张表就是那一处（契约 commitState.tierFor、ARCHITECTURE §9）：
    # focused 要请求播放器暂停，故不低于 L2；ambient 与「free / 动议」这类状态类结论落 L1.5；
    # 没有到期项时是 L1 角标，持续状态（overdue、已受理的暂停、未选身份）落 L1.5（LAYER-02、LAYER-09）。
    CONTRACT_COMMIT_STATE = JSON.parse(File.read(File.expand_path('../contract/contract.json', __dir__)))
                               .fetch('commitState')
    # 契约那张表按 id 取用：行序与措辞留在契约里，这里只拿层，不再抄一遍档位。
    TIER_ROW = CONTRACT_COMMIT_STATE.fetch('tierFor').to_h { |r| [r.fetch('id'), r.fetch('tier')] }.freeze
    FORM_TIER = { 'focused' => TIER_ROW.fetch('focused'), 'ambient' => TIER_ROW.fetch('ambient') }.freeze
    STRENGTH_DEFAULT_TIER = CONTRACT_COMMIT_STATE.fetch('strengthDefaultTier').freeze
    STATE_FIELDS = CONTRACT_COMMIT_STATE.fetch('fields').freeze
    # 那一层从哪一档起才允许出现，与开发调试态那一条：两张表都在契约 layering 那一处（D94）。
    LAYERING = JSON.parse(File.read(File.expand_path('../contract/contract.json', __dir__))).fetch('layering')
    OVERLAY_FROM_TIER = LAYERING.fetch('overlay').fetch('fromTier').freeze
    DEBUG_QUIET = LAYERING.fetch('debug')
    DEBUG_PAUSE = LAYERING.fetch('pauseRequest')

    module_function

    # 形态首选层：一个函数答完契约那张表的五行，别处不再各写一份 tier（D45）。
    def tier_for(due: nil, next_action: nil, persistent: false)
      return TIER_ROW.fetch('persistent') if due.nil? && persistent
      return TIER_ROW.fetch('noDue') if due.nil?
      return TIER_ROW.fetch('freeOrMotion') if due['kind'].to_s == 'free' || next_action.to_s == 'motion'

      TIER_ROW.fetch(due['mode'].to_s, TIER_ROW.fetch('persistent'))
    end

    # 内核输出的形状：字段名就是契约 commitState.fields 那一行，电视端读的是这一份（M1.4）。
    def state(profile:, plan:, q:, strength: 'negotiated', mode: nil, motion_state: {}, capability: {},
              probe: nil, requested: false, signed: true, pending: nil, carried: true,
              no_disturb: false, hour: nil)
      v = decide(profile: profile, plan: plan, q: q, strength: strength, mode: mode,
                 motion_state: motion_state, capability: capability, probe: probe, requested: requested,
                 carried: carried, no_disturb: no_disturb, hour: hour)
      quiet = no_disturb_active?(no_disturb, hour)
      tier = quiet ? tier_min(v[:tier].to_s, DEBUG_QUIET.fetch('ceiling').to_s) : v[:tier]
      {
        'status' => v[:status],
        'activeProfile' => profile.to_s == 'none' ? nil : profile.to_s,
        'planVersion' => plan.fetch('planVersion', 1),
        'due' => due_shape(v, q, plan),
        'tier' => v[:tier],
        'tierCeiling' => v[:tierCeiling],
        # 一份签过的约定都没有：下一步就是去把它立起来（AGREE-01、AGREE-04）。
        # 这一条不抬档位——界面上仍是 L1 那一行提示加常驻的一栏（AGREE-04）。
        'nextAction' => (signed || v[:due] ? v[:next_action] : 'agreement'),
        'wording' => v[:wording],
        'surface' => v[:surface],
        'fallbackReason' => v[:fallbackReason],
        'text' => text_of(v, q, plan),
        'panels' => panels_of(v, q, plan) + (signed ? [] : [PANELS.fetch('约定未立')]),
        'pendingMotion' => pending
      }
    end

    # 那句措辞的唯一拼法：句子与填空的小表都在契约里（commitState.sentences / .fill），
    # 界面那边不许再拼一遍——Java 里那份四条 if 的复制品就是从这个坑里长出来的（D47）。
    COMMIT_STATE = JSON.parse(File.read(File.expand_path('../contract/contract.json', __dir__)))
                         .fetch('commitState')
    SENTENCES = COMMIT_STATE.fetch('sentences')
    FILL = COMMIT_STATE.fetch('fill')
    PANELS = COMMIT_STATE.fetch('panels')

    # 常驻提示条与角标上那些小条：名字在 shown 里，句子在这张表里，数量从事件账的量来填。
    # 常驻栏只装契约里有句子模板的那几条（commitState.panels）。
    # 卡在 L2 那张卡上的段落（约定 / 该做的事 / 窗口期，LAYER-02）不是常驻栏，别把它们印成裸名字。
    def panels_of(v, q, plan)
      value = v[:value] || {}
      Array(v[:shown]).select { |name| PANELS.key?(name) }.map do |name|
        case name
        when '角标剩余' then PANELS.fetch(name).sub('{minutes}', ((value['remainingMs'].to_i / 60_000.0).ceil).to_s)
        when '超出约定分钟数' then PANELS.fetch(name).sub('{minutes}', ((value['overMs'].to_i / 60_000.0).ceil).to_s)
        when '进度'
          PANELS.fetch(name).sub('{done}', q['answeredInTask'].to_i.to_s)
                       .sub('{target}', (Day.effective_groups(plan) * plan.fetch('groupsPerTask', 1).to_i).to_s)
        else PANELS.fetch(name)
        end
      end
    end

    def text_of(v, q, plan)
      key = v[:sentence] || (v[:status] == 'overdue' ? 'overdue' : 'honored')
      text = SENTENCES.fetch(key)
      deficit = due_shape(v, q, plan)&.fetch('deficit') || {}
      unit = FILL.fetch('unit').fetch(deficit['unit'].to_s, '')
      kind = FILL.fetch('kind').fetch(v.dig(:due, 'kind').to_s, '')
      text.sub('{amount}', deficit.fetch('amount', 0).to_s).sub('{unit}', unit).sub('{kind}', kind)
    end

    # due 的形状照契约 dueFields；绝对时刻由设备端时钟填，模型只给相对量与当下窗口。
    def due_shape(v, q, plan)
      return nil unless v[:due]

      kind = v[:due]['kind']
      # 答不了题的那一台不给这个数（D90）：那一个「还差几题」一旦进了 due 的形状，
      # 壳层怎么显示都会漏出来——把数按「没有」给，界面上就没有可摆的题数。
      # 这一条跟着 due_of 那一步的结论走（同一个判定，不在这里看第二处的开关）。
      deficit = if kind == 'quiz' && v[:answerable] == false
                  { 'kind' => 'none', 'unit' => 'none', 'amount' => 0 }
                elsif kind == 'quiz'
                  { 'kind' => 'questions', 'unit' => 'questions',
                    'amount' => [plan.fetch('roundTarget', 5).to_i - q['answeredInTask'].to_i, 0].max }
                elsif kind == 'exercise'
                  { 'kind' => 'reps', 'unit' => 'reps',
                    'amount' => [plan.fetch('exerciseRounds', 1).to_i - q['roundsDone'].to_i, 0].max }
                else
                  { 'kind' => 'none', 'unit' => 'none', 'amount' => 0 }
                end
      {
        'kind' => kind,
        'mode' => v[:due]['mode'],
        'deficit' => deficit,
        'window' => { 'earliest' => v[:due]['window'], 'latest' => v[:due]['window'] },
        # 请求暂停那一条由**落层**说，不只由形态说（LAYER-16、D96）：浮动层那一路才发得出去，
        # 角标与这一屏那一路永远是 badgeOnly。形态说了不算——形态与落层不一致时以落层为准。
        'howToAsk' => v[:due]['mode'] == 'focused' && pause_ask_ok?(v[:tier]) ? 'requestPauseThenAnswer'
                                                                             : 'badgeOnly',
        'ruleId' => v[:value]['ruleId'] || 'present',
        'nextAction' => v[:next_action]
      }
    end

    # 那一层从哪一档起才允许出现（契约 layering.overlay.fromTier 那一处）。
    # 暂停请求那一条读同一张表的 onlyFromTiers（LAYER-16）：浮动层那一路才发，别处不发。
    def pause_ask_ok?(tier)
      Array(DEBUG_PAUSE.fetch('onlyFromTiers')).any? { |t| TIER_ORDER.index(tier.to_s).to_i >= TIER_ORDER.index(t.to_s).to_i }
    end

    # 那一层从哪一档起才允许出现（契约 layering.overlay.fromTier 那一处）。
    def overlay_ok?(tier)
      TIER_ORDER.index(tier.to_s).to_i >= TIER_ORDER.index(OVERLAY_FROM_TIER.to_s).to_i
    end

    # 开发调试态这一晚生效没有：开关是这台自己的那一个文件，窗口只由契约 quietFromHour 那一格说。
    # hour 没给（这台说不上钟点，或调试要全天生效）就当在窗口里——不许因为读不到钟就当不在窗口而弹出那一层。
    def no_disturb_active?(flag, hour)
      return false unless flag

      hour.nil? || hour.to_i >= DEBUG_QUIET.fetch('quietFromHour').to_i
    end

    def tier_min(a, b)
      TIER_ORDER[[TIER_ORDER.index(a).to_i, TIER_ORDER.index(b).to_i].min]
    end

    # 单一入口：给当日方案 + 四量 + 强度与形态，产出判定与要写的事件。
    # 两条落层规则在**这一处**收（不在 state 那一步补——那里补的是结论的形状，这两条改的是结论本身）：
    #   一、开发调试态那一晚这台压到 debug.ceiling（LAYER-15、D94）——它就走原有的天花板那条路，
    #       于是 focused 站不站得住、shown 那一组、落层，全按同一条天花板来，不在别处再夹一层。
    #   二、那一层该不该出现写进 surface：落层到了 overlay.fromTier 才有 overlay 这一项（壳层看这一项，不自己判）。
    def decide(profile:, plan:, q:, strength: 'negotiated', mode: nil, motion_state: {}, capability: {},
               probe: nil, requested: false, carried: true, no_disturb: false, hour: nil)
      ceiling = Day.tier_ceiling(strength)
      quiet = no_disturb_active?(no_disturb, hour)
      # 调试态那一条走的是**同一条降档路径**（LAYER-08：天花板低了形态就站不住，落点回到 ambient 并写明原因），
      # 这里不新写第二条规则；ceilingFor 把它递给判定那一步，形态那一判读的是同一个天花板。
      ceiling = tier_min(ceiling, DEBUG_QUIET.fetch('ceiling').to_s) if quiet
      v = decide_at(profile: profile, plan: plan, q: q, strength: strength, mode: mode,
                    motion_state: motion_state, capability: capability, probe: probe, requested: requested,
                    carried: carried, ceiling: ceiling)
      v.merge(surface: Array(v[:surface]) + (overlay_ok?(v[:tier]) ? %w[overlay] : []))
    end

    def decide_at(profile:, plan:, q:, strength: 'negotiated', mode: nil, motion_state: {}, capability: {},
                  probe: nil, requested: false, carried: true, ceiling: 'L3')
      watched = q['watchedMs'].to_i
      # 天花板由强度定，与身份无关（LAYER-07）；结论里一并给出，界面只读这一个值。
      out = base.merge(tierCeiling: ceiling)
      return unselected(out) if profile.to_s == 'none'

      if motion_state['pause']
        # 已受理的暂停：冻结倒数，pauseMs 单列，状态层 L1.5（COMMIT-07）
        return out.merge(status: 'honored', due: nil, tier: tier_for(persistent: true),
                         wording: 'statusSentence', shown: %w[恢复时刻], events: [],
                         sentence: 'paused',
                         value: { 'pauseMs' => motion_state['pauseMs'].to_i })
      end

      # 免题段覆盖全天（老人那一行）：这句说明放常驻位置，不是不给理由（DAY-03、LAYERING §4）。
      quiet_note = plan['quiet'].to_s == 'allDay' ? %w[免题段说明] : []
      unless Day.in_slot?(plan)
        shown = Day.slot_mode(plan) == 'onlyWithinSlots' ? %w[下一个可用时刻] : []
        return out.merge(status: 'honored', due: nil, tier: tier_for, shown: shown,
                         sentence: 'outOfSlot',
                         value: { 'watchedMs' => watched })
      end

      grace = plan['graceMs'].to_i
      allowance = plan['allowanceMs'].to_i

      if watched >= allowance
        # COMMIT-04：条件是 ≥ allowance；零量不写 OVER（写了只是噪声）
        over = [watched - allowance, 0].max
        out.merge(status: 'overdue', due: nil, tier: tier_for(persistent: true), wording: 'statusSentence',
                  sentence: 'overdue',
                  events: over.positive? ? %w[OVER] : [], shown: %w[超出约定分钟数],
                  value: { 'overMs' => over, 'watchedMs' => watched })
      elsif watched < grace
        # 有当日任务额度时，常驻呈现要带今天的次数进度（DAY-05、LAYERING §4）。
        shown = %w[角标剩余] + quiet_note
        shown += %w[进度] if plan['groupsPerTask']
        out = out.merge(sentence: 'honored')
        out.merge(status: 'honored', due: nil, tier: tier_for, shown: shown,
                  value: { 'remainingMs' => grace - watched, 'watchedMs' => watched })
      else
        due_of(out, plan, q, strength, mode, watched, capability, probe, requested,
                 carried: carried, ceiling: ceiling)
      end
    end

    def base
      { status: 'honored', due: nil, tier: 'L1', next_action: nil, wording: nil,
        surface: %w[self], events: [], shown: [], value: {}, blocked: false,
        tierCeiling: 'L2', fallbackReason: nil }
    end

    # 未选身份：只落账不判定，也不发任何邀请（COMMIT-11）。
    def unselected(out)
      out.merge(status: 'honored', due: nil, tier: tier_for(persistent: true), sentence: 'unselected',
                shown: %w[选择身份的提示],
                value: { 'eventProfile' => 'none', 'quizIssued' => false,
                         'exerciseInvite' => false, 'coWatchInvite' => false })
    end

    # focused 站不站得住，判据只有这三条，别处不要再各写一遍（D42、D45、LAYER-07、LAYER-08）：
    # 一、强度的天花板低于 focused 的下限 L2；二、实测样本没过 95% 这条线（D36）；
    # 三、走的是默认档、而本机有权能拿不到——显式请求时不看第三条，
    # 因为那时该由使用者负责，而不是让一条无关的能力把他的选择抹掉。
    def focused_holds?(form:, capability:, probe: nil, requested: false, strength: 'negotiated', ceiling: nil)
      return false unless form.to_s == 'focused'

      # 天花板是传进来的那一个：调试态压过之后的天花板也算天花板（LAYER-15）——站不站得住由同一处判，
      # 不许这里再读一次强度的那张表，否则会出现「落点 L1.5、形态 focused」那种自己打自己脸的结论。
      ceiling ||= STRENGTH_DEFAULT_TIER.fetch(strength.to_s, 'L2')
      return false if TIER_ORDER.index(ceiling) < TIER_ORDER.index('L2')
      return false if probe && !Capability.focused_default_ok?(probe)
      form_caps = Capability.enforcement_only(capability)
      return false unless Capability.missing_for(FORM_TIER['focused'], form_caps).empty?
      return true if requested

      !form_caps.values.any? { |v| Capability.fallback_for(v) == :fallback }
    end

    def due_of(out, plan, q, strength, mode, watched, capability = {}, probe = nil, requested = false,
               carried: true, ceiling: nil)
      round_target = plan.fetch('roundTarget', 5).to_i
      move_from = plan['moveFromMs'].to_i
      # 这一档的约定项有哪几类，只由默认值挑选那一处给（PROFILE-11、D76）：清单里没有的种类不出到期项。
      # 大人与老人的约定项**不含题目**——屏上就不会出现「还差 N 题」那种兑现不了的承诺（内容不是本产品的前提）。
      # 存过的方案没这一项时按两类都开来算（老账原样跑，不因为这条改动而换结论）。
      kinds = plan.fetch('dueKinds', %w[quiz exercise])
      quiz_open = watched < move_from && q['answeredInTask'].to_i < round_target && kinds.include?('quiz')
      exercise_open = watched >= move_from && q['roundsDone'].to_i < plan.fetch('exerciseRounds', 1).to_i &&
                      kinds.include?('exercise')
      return honored_after_done(out, watched) unless quiz_open || exercise_open

      # 表的字面：COMMIT-02 是 grace ≤ watched < moveFrom；COMMIT-03 是 watched ≥ moveFrom。
      kind = watched >= move_from && exercise_open ? 'exercise' : 'quiz'
      want = (mode || plan['form'] || 'ambient').to_s
      ceiling ||= STRENGTH_DEFAULT_TIER.fetch(strength.to_s, 'L2')
      # 这一台答不答得了题（D90）：唯一开关是内容包那一条声明 `contentPack.onDevice.carried`，
      # 由调用方递进来（电视端读契约里那一格，与「题库：这台设备没带题库」那一行同一个开关），
      # 这里不开第二处判定、也不看本机 packs/ 里有没有东西（F37 那条不一致不在这一条里修）。
      # 带不了题库就不把题目摆成这台答得了的到期项：那句「还差 N 题」与角标上那个剩余题数，
      # 都是这一台兑现不了的承诺——改说题在另一台上做，这一屏只记时长与结论。约定本身一个字不改。
      here = carried || kind != 'quiz'
      want = 'ambient' unless here && focused_holds?(form: want, capability: capability, probe: probe,
                                                     requested: requested, strength: strength, ceiling: ceiling)
      tier = tier_min(tier_for(due: { 'kind' => kind, 'mode' => want }, next_action: kind), ceiling)
      # 回退规则只有一条：该层必需的能力拿不到，就落到最保守的可用档并在画面里写明原因（LAYER-08）。
      missing = Capability.missing_for(tier, capability)
      fallback = nil
      unless missing.empty?
        want = 'ambient'
        tier = tier_min(tier_for(due: { 'kind' => kind, 'mode' => want }), ceiling)
        fallback = '当前模式与原因'
      end
      extra = { 'playerPaused' => missing.empty?, 'resumedAfterAnswer' => missing.empty?, 'retried' => false }
      extra['tierCeilingLifted'] = false if want == 'ambient' && ceiling == 'L3'
      # 答不了题那一台也不把角标上那个剩余题数摆上去：那是同一句兑现不了的承诺换了个位置。
      shown = if !here
                %w[当前模式与原因]
              elsif want == 'focused'
                %w[约定 该做的事 窗口期]
              else
                %w[角标剩余 当前模式与原因]
              end
      out.merge(status: 'due', answerable: here,
                sentence: here ? (want == 'focused' ? 'dueFocused' : 'dueAmbient') : 'dueNoPack',
                tier: tier, mode: want, next_action: kind, tierCeiling: ceiling,
                wording: want == 'focused' ? 'nextStep' : 'statusSentence',
                due: { 'kind' => kind, 'mode' => want,
                       'deficit' => (here && kind == 'quiz' ? 'questions' : nil) ||
                                    (kind == 'exercise' ? 'reps' : 'none'),
                       'window' => 'present' },
                events: [], shown: shown, fallbackReason: fallback,
                value: { 'ruleId' => 'present', 'watchedMs' => watched }.merge(extra))
    end

    def honored_after_done(out, watched)
      out.merge(status: 'honored', due: nil, tier: tier_for, sentence: 'honored', events: %w[DONE],
                value: { 'watchedMs' => watched })
    end

    # 受理后的加时：约定线后移，不算收紧（D37、COMMIT-04）。
    def apply_extend(plan, minutes)
      offset = minutes.to_i * 60_000
      [plan.merge('allowanceMs' => plan['allowanceMs'].to_i + offset), offset]
    end
  end
end
