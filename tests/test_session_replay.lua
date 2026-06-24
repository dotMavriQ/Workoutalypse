local EventLog = require('src.analytics.event_log')
local SessionReplay = require('src.analytics.session_replay')

return function(run_case)
  run_case('session replay reconstructs calibration and battle outcomes', function()
    local log = EventLog.new('replay-demo')

    EventLog.record(log, 'shell.scene_entered', { from = nil, scene = 'title' })
    EventLog.record(log, 'shell.scene_entered', { from = 'title', scene = 'calibration' })
    EventLog.record(log, 'calibration.started', { steps = 4 })
    EventLog.record(
      log,
      'calibration.step_captured',
      { sequence = 1, step = 'neutral', tension = 0.5 }
    )
    EventLog.record(
      log,
      'calibration.step_captured',
      { sequence = 2, step = 'compress', tension = 0.18 }
    )
    EventLog.record(
      log,
      'calibration.step_captured',
      { sequence = 3, step = 'expand', tension = 0.83 }
    )
    EventLog.record(
      log,
      'calibration.step_captured',
      { sequence = 4, step = 'hold', tension = 0.52 }
    )
    EventLog.record(log, 'calibration.completed', {
      compress = 0.18,
      expand = 0.83,
      hold_tolerance = 0.04,
      neutral = 0.5,
    })
    EventLog.record(log, 'shell.scene_entered', { from = 'calibration', scene = 'battle' })
    EventLog.record(log, 'battle.started', {
      encounter_id = 'vertical-slice-encounter',
      enemy = 'Dreadmill Rat',
      enemy_hp = 10,
      player_hp = 12,
    })
    EventLog.record(log, 'command.selected', {
      command = 'attack',
      prompt_id = 'attack-basic',
      prompt_motion = 'compress',
      turn = 1,
    })
    EventLog.record(log, 'prompt.resolved', {
      command = 'attack',
      enemy_hp = 5,
      enemy_hp_delta = -5,
      grade = 'perfect',
      player_hp = 12,
      player_hp_delta = 0,
      prompt_id = 'attack-basic',
      prompt_motion = 'compress',
      turn = 2,
    })
    EventLog.record(log, 'battle.finished', {
      enemy_hp = 5,
      enemy_name = 'Dreadmill Rat',
      grade_count = 1,
      outcome = 'victory',
      player_hp = 12,
      turn = 2,
    })
    EventLog.record(log, 'summary.presented', {
      calibration_completed = true,
      event_count = #log.events,
      grade_counts = { fail = 0, good = 0, perfect = 1 },
      next_step = 'Return to title or restart the slice for another clean run.',
      outcome = 'victory',
      prompt_count = 1,
    })

    local summary = SessionReplay.replay_log(log)

    assert(summary.session_id == 'replay-demo', 'session id should be preserved')
    assert(summary.event_count == #log.events, 'event count should match input')
    assert(summary.calibration.completed == true, 'calibration completion should be reconstructed')
    assert(summary.calibration.steps_captured == 4, 'all calibration captures should be counted')
    assert(
      summary.battle.encounter_id == 'vertical-slice-encounter',
      'encounter id should be reconstructed'
    )
    assert(summary.battle.enemy.hp == 5, 'enemy hp should be reconstructed from replay events')
    assert(summary.battle.player.hp == 12, 'player hp should be reconstructed from replay events')
    assert(summary.battle.grade_counts.perfect == 1, 'grade counts should be reconstructed')
    assert(
      summary.scenes[1] == 'title' and summary.scenes[#summary.scenes] == 'battle',
      'scene order should be preserved'
    )
    assert(summary.summary_presented == true, 'summary event should survive replay')
    assert(
      SessionReplay.recommended_next_step(summary)
        == 'Return to title or restart the slice for another clean run.',
      'next-step recommendation should match the outcome'
    )
  end)

  run_case('session replay works from raw jsonl input', function()
    local source = table.concat({
      '{"index":1,"payload":{"from":null,"scene":"title"},"session_id":"jsonl-demo","type":"shell.scene_entered"}',
      '{"index":2,"payload":{"from":"title","scene":"battle"},"session_id":"jsonl-demo","type":"shell.scene_entered"}',
      '{"index":3,"payload":{"encounter_id":"vertical-slice-encounter","enemy":"Dreadmill Rat","enemy_hp":10,"player_hp":12},"session_id":"jsonl-demo","type":"battle.started"}',
      '{"index":4,"payload":{"command":"attack","prompt_id":"attack-basic","prompt_motion":"compress","turn":1},"session_id":"jsonl-demo","type":"command.selected"}',
      '{"index":5,"payload":{"command":"attack","enemy_hp":7,"enemy_hp_delta":-3,"grade":"good","player_hp":12,"player_hp_delta":0,"prompt_id":"attack-basic","prompt_motion":"compress","turn":2},"session_id":"jsonl-demo","type":"prompt.resolved"}',
    }, '\n') .. '\n'

    local summary = SessionReplay.replay_jsonl(source)

    assert(summary.session_id == 'jsonl-demo', 'session id should survive jsonl replay')
    assert(summary.battle.command_count == 1, 'command count should be reconstructed from jsonl')
    assert(summary.battle.enemy.hp == 7, 'enemy hp should be reconstructed from jsonl')
    assert(summary.battle.grade_counts.good == 1, 'grade counts should survive jsonl replay')
  end)
end
