local EventLog = require('src.analytics.event_log')

local SessionReplay = {}

local function ensure_summary(summary)
  if summary.battle == nil then
    summary.battle = {
      command_count = 0,
      encounter_id = nil,
      enemy = {
        hp = nil,
        name = nil,
      },
      grade_counts = {
        fail = 0,
        good = 0,
        perfect = 0,
      },
      outcome = nil,
      player = {
        hp = nil,
      },
      prompt_count = 0,
      prompt_ids = {},
      turns = 0,
    }
  end

  if summary.calibration == nil then
    summary.calibration = {
      completed = false,
      failed = false,
      restarted = 0,
      steps_captured = 0,
      profile = nil,
    }
  end

  return summary
end

function SessionReplay.new_summary(session_id)
  return ensure_summary({
    event_count = 0,
    scenes = {},
    session_id = session_id,
    summary_presented = false,
  })
end

function SessionReplay.apply_event(summary, event)
  ensure_summary(summary)

  summary.event_count = summary.event_count + 1

  if event.type == 'shell.scene_entered' then
    summary.scenes[#summary.scenes + 1] = event.payload.scene
    return summary
  end

  if event.type == 'calibration.step_captured' then
    summary.calibration.steps_captured = summary.calibration.steps_captured + 1
    return summary
  end

  if event.type == 'calibration.restarted' then
    summary.calibration.restarted = summary.calibration.restarted + 1
    return summary
  end

  if event.type == 'calibration.failed' then
    summary.calibration.failed = true
    return summary
  end

  if event.type == 'calibration.completed' then
    summary.calibration.completed = true
    summary.calibration.profile = {
      compress = event.payload.compress,
      expand = event.payload.expand,
      hold_tolerance = event.payload.hold_tolerance,
      neutral = event.payload.neutral,
    }
    return summary
  end

  if event.type == 'battle.started' then
    summary.battle.encounter_id = event.payload.encounter_id
    summary.battle.enemy.name = event.payload.enemy
    summary.battle.enemy.hp = event.payload.enemy_hp
    summary.battle.player.hp = event.payload.player_hp
    return summary
  end

  if event.type == 'command.selected' then
    summary.battle.command_count = summary.battle.command_count + 1
    if event.payload.prompt_id ~= nil then
      summary.battle.prompt_ids[#summary.battle.prompt_ids + 1] = event.payload.prompt_id
    end
    return summary
  end

  if event.type == 'prompt.resolved' then
    summary.battle.prompt_count = summary.battle.prompt_count + 1
    summary.battle.turns = math.max(summary.battle.turns, event.payload.turn or 0)
    summary.battle.enemy.hp = event.payload.enemy_hp
    summary.battle.player.hp = event.payload.player_hp
    if event.payload.prompt_id ~= nil then
      summary.battle.prompt_ids[#summary.battle.prompt_ids + 1] = event.payload.prompt_id
    end

    local grade = event.payload.grade
    if summary.battle.grade_counts[grade] ~= nil then
      summary.battle.grade_counts[grade] = summary.battle.grade_counts[grade] + 1
    end
    return summary
  end

  if event.type == 'battle.finished' then
    summary.battle.outcome = event.payload.outcome
    summary.battle.turns = event.payload.turn or summary.battle.turns
    summary.battle.enemy.hp = event.payload.enemy_hp
    summary.battle.enemy.name = event.payload.enemy_name or summary.battle.enemy.name
    summary.battle.player.hp = event.payload.player_hp
    return summary
  end

  if event.type == 'summary.presented' then
    summary.summary_presented = true
  end

  return summary
end

function SessionReplay.replay_log(log)
  local summary = SessionReplay.new_summary(log.session_id)

  for _, event in ipairs(log.events) do
    SessionReplay.apply_event(summary, event)
  end

  return summary
end

function SessionReplay.replay_jsonl(source)
  return SessionReplay.replay_log(EventLog.from_jsonl(source))
end

function SessionReplay.recommended_next_step(summary)
  ensure_summary(summary)

  if summary.calibration.completed ~= true then
    return 'Calibration needs another pass before the next encounter.'
  end

  if summary.battle.outcome == 'victory' then
    return 'Return to title or restart the slice for another clean run.'
  end

  if summary.battle.outcome == 'defeat' then
    return 'Restart the slice and try the encounter again.'
  end

  return 'Review the run, then return to title or restart the session.'
end

return SessionReplay
