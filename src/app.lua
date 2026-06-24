local BattleModel = require('src.combat.battle_model')
local EventLog = require('src.analytics.event_log')
local Encounters = require('src.content.encounters')
local Calibration = require('src.input.calibration')
local CalibrationSession = require('src.input.calibration_session')
local BridgeClient = require('src.hardware.bridge_client')
local BridgeFileSource = require('src.hardware.bridge_file_source')
local BridgeProtocol = require('src.hardware.bridge_protocol')
local SessionReplay = require('src.analytics.session_replay')
local SceneFlow = require('src.shell.scene_flow')
local Layout = require('src.ui.layout')
local Presentation = require('src.ui.presentation')

local App = {}
App.__index = App

local GRADE_KEYS = {
  ['1'] = 'fail',
  ['2'] = 'good',
  ['3'] = 'perfect',
}

local DEBUG_CONNECTION_STATES = {
  'disconnected',
  'searching',
  'ready',
}

local DEBUG_SAMPLE_TENSIONS = {
  0.5,
  0.18,
  0.83,
  0.52,
  0.66,
}

local function clone_calibration_profile()
  return {
    neutral = 0.5,
    compress = 0.2,
    expand = 0.8,
    hold_tolerance = 0.08,
  }
end

local function bridge_reason_for(state)
  if state == 'searching' then
    return 'Searching for Ring-Con.'
  end

  if state == 'ready' then
    return 'Ring-Con stream healthy.'
  end

  return 'Awaiting bridge startup.'
end

local function format_sample(summary)
  if summary.last_sample == nil then
    return 'none'
  end

  return string.format('%.2f (#%d)', summary.last_sample.tension, summary.last_sample.sequence)
end

local function format_error(summary)
  if summary.last_error == nil then
    return 'none'
  end

  return summary.last_error.code .. ': ' .. summary.last_error.message
end

local function hp_ratio(current, max_hp)
  if max_hp <= 0 then
    return 0
  end

  return math.max(0, math.min(1, current / max_hp))
end

local function format_hp_delta(delta, label)
  if delta == 0 then
    return label .. ' 0'
  end

  return string.format('%s %+d', label, delta)
end

local function outcome_lines(prompt)
  local lines = {}

  for _, grade in ipairs({ 'fail', 'good', 'perfect' }) do
    local outcome = prompt.outcomes[grade]
    local target = outcome.enemy_hp_delta and outcome.enemy_hp_delta ~= 0 and 'Enemy' or 'Player'
    local delta = outcome.enemy_hp_delta or outcome.player_hp_delta or 0
    lines[#lines + 1] =
      string.format('[%s] %s', grade:sub(1, 1):upper(), format_hp_delta(delta, target))
  end

  return lines
end

local function command_lines(state)
  local active_command = state.pending_prompt and state.pending_prompt.command or nil

  return {
    'Battle controls',
    '',
    (active_command == 'attack' and '> ' or '  ') .. '[A] Attack',
    (active_command == 'guard' and '> ' or '  ') .. '[G] Guard',
    '',
    'Prompt grades',
    '  [1] Fail',
    '  [2] Good',
    '  [3] Perfect',
  }
end

local function battle_log_lines(app)
  local bridge = BridgeClient.status_summary(app.bridge)
  local lines = {
    string.format('Turn %d  Scene %s', app.state.turn, app.flow.current),
    string.format('Bridge %s  Sample %s', bridge.connection_state, format_sample(bridge)),
    'Source ' .. app.bridge_source.status .. '  Last motion ' .. Presentation.motion_label(
      app.last_motion
    ),
  }

  if app.state.last_resolution ~= nil then
    local resolution = app.state.last_resolution
    lines[#lines + 1] = string.format(
      '%s / %s',
      resolution.prompt_id,
      format_hp_delta(resolution.enemy_hp_delta, 'Enemy')
    )
    lines[#lines + 1] = format_hp_delta(resolution.player_hp_delta, 'Player')
    lines[#lines + 1] = resolution.message
  else
    lines[#lines + 1] = 'No prompt resolved yet.'
  end

  if bridge.last_error ~= nil then
    lines[#lines + 1] = 'Bridge error: ' .. format_error(bridge)
  end

  return lines
end

local function status_lines(app)
  local bridge = BridgeClient.status_summary(app.bridge)
  local source = BridgeFileSource.status_summary(app.bridge_source)

  return {
    'Scene: ' .. app.flow.current .. '   R = reset session',
    'C cycle bridge   V sample   X error',
    string.format(
      'Bridge: %s  Samples: %d  Last: %s',
      bridge.connection_state,
      bridge.samples_received,
      format_sample(bridge)
    ),
    'Source: ' .. source.status .. '  Path: ' .. source.path,
    'Motion: ' .. Presentation.motion_label(app.last_motion) .. '  Error: ' .. format_error(bridge),
    'History length: ' .. #app.flow.history .. '  Events: ' .. #app.log.events,
  }
end

local function bridge_source_path()
  return os.getenv('WORKOUTALYPSE_BRIDGE_SOURCE')
end

function App.new()
  local self = setmetatable({}, App)

  self.debug_bridge_state_index = 1
  self.debug_sample_index = 1

  self:reset_session()

  return self
end

function App:timestamp_ms()
  return math.floor(love.timer.getTime() * 1000)
end

function App:push_bridge_line(line)
  local message = BridgeClient.push_line(self.bridge, line)

  if message.kind == 'sample' then
    self.last_motion = Calibration.classify(self.calibration, message.tension)
  end

  return message
end

function App:reset_session()
  self.log = EventLog.new('preview-session')
  self.flow = SceneFlow.new(self.log)
  self.bridge = BridgeClient.new(self.log)
  self.bridge_source = BridgeFileSource.new(bridge_source_path() or '.bridge-source.ndjson')
  self.calibration = Calibration.new(clone_calibration_profile())
  self.calibration_session = nil
  self.calibration_feedback = nil
  self.last_motion = nil
  self.summary = nil
  self.grade_history = {}
  self.debug_bridge_state_index = 1
  self.debug_sample_index = 1
  self:push_bridge_line(
    BridgeProtocol.encode_line(
      BridgeProtocol.device_status(
        self:timestamp_ms(),
        'ringcon',
        'disconnected',
        bridge_reason_for('disconnected')
      )
    )
  )
  EventLog.record(self.log, 'session.reset', {
    scene = self.flow.current,
  })
end

function App:reset_battle()
  self.state = BattleModel.new(Encounters.vertical_slice)
  self.grade_history = {}
  EventLog.record(self.log, 'battle.reset', {
    encounter_id = self.state.encounter_id,
    enemy = self.state.enemy.name,
    enemy_hp = self.state.enemy.hp,
    player_hp = self.state.player.hp,
  })
end

function App:update(_dt)
  local polled = BridgeFileSource.poll(self.bridge_source)

  if polled.status_changed then
    EventLog.record(self.log, 'bridge.source_status', {
      offset = polled.offset,
      path = polled.path,
      reason = polled.reason,
      status = polled.status,
    })
  end

  for _, line in ipairs(polled.lines) do
    local ok, err = pcall(function()
      self:push_bridge_line(line)
    end)

    if not ok then
      EventLog.record(self.log, 'bridge.source_decode_error', {
        line = line:gsub('[\r\n]+$', ''),
        message = err,
        path = polled.path,
      })
    end
  end
end

function App:enter_calibration_scene()
  SceneFlow.transition(self.flow, 'calibration')
  self.calibration_session = CalibrationSession.new()
  self.calibration_feedback =
    'Capture the current step with Enter. Inject or receive a bridge sample first.'
  EventLog.record(self.log, 'calibration.started', {
    steps = #CalibrationSession.STEP_ORDER,
  })
end

function App:start_battle_scene()
  self:reset_battle()
  SceneFlow.transition(self.flow, 'battle')
  EventLog.record(self.log, 'battle.started', {
    encounter_id = self.state.encounter_id,
    enemy = self.state.enemy.name,
    enemy_hp = self.state.enemy.hp,
    player_hp = self.state.player.hp,
  })
end

function App:enter_summary_scene(outcome)
  local replay_summary

  self.summary = {
    enemy_hp = self.state.enemy.hp,
    enemy_name = self.state.enemy.name,
    event_count = #self.log.events,
    last_grade = self.state.last_grade,
    outcome = outcome,
    player_hp = self.state.player.hp,
    turn = self.state.turn,
  }

  SceneFlow.transition(self.flow, 'summary')
  EventLog.record(self.log, 'battle.finished', {
    enemy_hp = self.summary.enemy_hp,
    enemy_name = self.summary.enemy_name,
    grade_count = #self.grade_history,
    outcome = self.summary.outcome,
    player_hp = self.summary.player_hp,
    turn = self.summary.turn,
  })

  replay_summary = SessionReplay.replay_log(self.log)
  self.summary.replay = replay_summary
  self.summary.next_step = SessionReplay.recommended_next_step(replay_summary)

  EventLog.record(self.log, 'summary.presented', {
    calibration_completed = replay_summary.calibration.completed,
    event_count = replay_summary.event_count,
    grade_counts = replay_summary.battle.grade_counts,
    next_step = self.summary.next_step,
    outcome = self.summary.outcome,
    prompt_count = replay_summary.battle.prompt_count,
  })

  self.summary.replay = SessionReplay.replay_log(self.log)
end

function App:return_to_title()
  SceneFlow.transition(self.flow, 'title')
  self.calibration_session = nil
  self.calibration_feedback = nil
  self.summary = nil
  self.state = nil
  self.grade_history = {}
end

function App:set_bridge_state(state)
  self:push_bridge_line(
    BridgeProtocol.encode_line(
      BridgeProtocol.device_status(self:timestamp_ms(), 'ringcon', state, bridge_reason_for(state))
    )
  )
end

function App:cycle_bridge_state()
  self.debug_bridge_state_index = (self.debug_bridge_state_index % #DEBUG_CONNECTION_STATES) + 1

  local state = DEBUG_CONNECTION_STATES[self.debug_bridge_state_index]

  self:set_bridge_state(state)
end

function App:inject_sample()
  local bridge = BridgeClient.status_summary(self.bridge)

  if bridge.connection_state ~= 'ready' then
    self:set_bridge_state('ready')
  end

  local tension = DEBUG_SAMPLE_TENSIONS[self.debug_sample_index]
  self.debug_sample_index = (self.debug_sample_index % #DEBUG_SAMPLE_TENSIONS) + 1

  self:push_bridge_line(
    BridgeProtocol.encode_line(
      BridgeProtocol.sample(
        self:timestamp_ms(),
        self.bridge.samples_received + 1,
        tension,
        'ringcon'
      )
    )
  )
end

function App:inject_error()
  self:push_bridge_line(
    BridgeProtocol.encode_line(
      BridgeProtocol.bridge_error(
        self:timestamp_ms(),
        'BRIDGE_TIMEOUT',
        'Bridge heartbeat timed out.',
        false
      )
    )
  )
end

function App:handle_calibration_confirm()
  if self.calibration_session.state == 'error' then
    CalibrationSession.restart(self.calibration_session)
    self.calibration_feedback = 'Calibration restarted. Capture neutral first.'
    EventLog.record(self.log, 'calibration.restarted', {})
    return
  end

  if self.calibration_session.state == 'complete' then
    self:start_battle_scene()
    return
  end

  local bridge = BridgeClient.status_summary(self.bridge)
  local step = CalibrationSession.current_step(self.calibration_session)

  if bridge.last_sample == nil then
    self.calibration_feedback =
      'No bridge sample is available yet. Inject or receive one before capturing.'
    EventLog.record(self.log, 'calibration.capture_rejected', {
      reason = 'missing_sample',
      step = step,
    })
    return
  end

  local result, error_message =
    CalibrationSession.capture(self.calibration_session, bridge.last_sample.tension)

  if result == nil then
    self.calibration_feedback = error_message
    EventLog.record(self.log, 'calibration.capture_rejected', {
      reason = error_message,
      step = step,
    })
    return
  end

  EventLog.record(self.log, 'calibration.step_captured', {
    sequence = bridge.last_sample.sequence,
    step = result.captured_step,
    tension = bridge.last_sample.tension,
  })

  if result.status == 'capturing' then
    local next_detail = CalibrationSession.STEP_DETAILS[result.next_step]
    self.calibration_feedback = string.format(
      '%s captured at %.2f. Next: %s.',
      CalibrationSession.STEP_DETAILS[result.captured_step].title,
      bridge.last_sample.tension,
      next_detail.title
    )
    return
  end

  if result.status == 'error' then
    self.calibration_feedback = result.error .. ' Press Enter to restart calibration.'
    EventLog.record(self.log, 'calibration.failed', {
      error = result.error,
    })
    return
  end

  self.calibration = result.profile
  self.calibration_feedback = 'Calibration complete. Press Enter to continue to battle.'
  EventLog.record(self.log, 'calibration.completed', {
    compress = self.calibration.compress,
    expand = self.calibration.expand,
    hold_tolerance = self.calibration.hold_tolerance,
    neutral = self.calibration.neutral,
  })
end

function App:keypressed(key)
  if key == 'r' then
    self:reset_session()
    return
  end

  if key == 'c' then
    self:cycle_bridge_state()
    return
  end

  if key == 'v' then
    self:inject_sample()
    return
  end

  if key == 'x' then
    self:inject_error()
    return
  end

  if self.flow.current == 'title' then
    if key == 'return' or key == 'space' then
      self:enter_calibration_scene()
    end
    return
  end

  if self.flow.current == 'calibration' then
    if key == 'backspace' then
      self:return_to_title()
      return
    end

    if key == 'return' or key == 'space' then
      self:handle_calibration_confirm()
    end
    return
  end

  if self.flow.current == 'summary' then
    if key == 'return' or key == 'space' then
      self:return_to_title()
    end
    return
  end

  if key == 'a' then
    local prompt = BattleModel.select_command(self.state, 'attack')
    EventLog.record(self.log, 'command.selected', {
      command = 'attack',
      prompt_id = prompt.id,
      prompt_motion = prompt.motion,
      turn = self.state.turn,
    })
    return
  end

  if key == 'g' then
    local prompt = BattleModel.select_command(self.state, 'guard')
    EventLog.record(self.log, 'command.selected', {
      command = 'guard',
      prompt_id = prompt.id,
      prompt_motion = prompt.motion,
      turn = self.state.turn,
    })
    return
  end

  local grade = GRADE_KEYS[key]

  if grade and self.state.pending_prompt then
    local resolution = BattleModel.apply_grade(self.state, grade)
    self.grade_history[#self.grade_history + 1] = resolution.command .. ':' .. grade
    EventLog.record(self.log, 'prompt.resolved', {
      command = resolution.command,
      enemy_hp_delta = resolution.enemy_hp_delta,
      grade = grade,
      enemy_hp = self.state.enemy.hp,
      player_hp_delta = resolution.player_hp_delta,
      player_hp = self.state.player.hp,
      prompt_id = resolution.prompt_id,
      prompt_motion = resolution.motion,
      turn = self.state.turn,
    })

    if self.state.phase == 'victory' then
      self:enter_summary_scene('victory')
      return
    end

    if self.state.phase == 'defeat' then
      self:enter_summary_scene('defeat')
    end
  end
end

local function draw_shell_scene(layout, title, subtitle, body_lines, action_lines, footer_lines)
  Presentation.draw_panel(layout.header, Presentation.styles.shell_header)
  Presentation.draw_panel(layout.main, Presentation.styles.shell_main)
  Presentation.draw_panel(layout.side, Presentation.styles.shell_side)
  Presentation.draw_panel(layout.footer, Presentation.styles.shell_footer)

  Presentation.printf_text(
    title,
    layout.header.x + 24,
    layout.header.y + 16,
    layout.header.w - 48,
    'center',
    'title',
    'paper'
  )
  Presentation.printf_text(
    subtitle,
    layout.header.x + 24,
    layout.header.y + 60,
    layout.header.w - 48,
    'center',
    'subtitle',
    'text_soft'
  )

  Presentation.draw_box_lines(
    layout.main.x + 24,
    layout.main.y + 24,
    layout.main.w - 48,
    layout.main.h - 48,
    body_lines,
    {
      role = 'small',
      kind = 'text',
      extra_spacing = 4,
    }
  )
  Presentation.draw_box_lines(
    layout.side.x + 24,
    layout.side.y + 24,
    layout.side.w - 48,
    layout.side.h - 48,
    action_lines,
    {
      role = 'small',
      kind = 'text',
      extra_spacing = 4,
    }
  )
  Presentation.draw_box_lines(
    layout.footer.x + 20,
    layout.footer.y + 18,
    layout.footer.w - 40,
    layout.footer.h - 30,
    footer_lines,
    {
      role = 'tiny',
      kind = 'text_soft',
      extra_spacing = 2,
    }
  )
end

function App:draw_title_scene(width, height)
  local layout = Layout.shell(width, height)

  draw_shell_scene(layout, 'WORKOUTALYPSE', 'original retro-inspired workout survival rpg shell', {
    'This preview now boots into an explicit scene flow.',
    '',
    'Sequence:',
    'Title -> Calibration -> Battle -> Summary -> Title',
    '',
    'The shell is deterministic and resets to a known baseline.',
  }, {
    'Title controls',
    '',
    '[Enter] Start slice',
    '[C] Cycle bridge state',
    '[V] Inject sample',
    '[X] Inject error',
    '[R] Reset session',
  }, status_lines(self))
end

function App:draw_calibration_scene(width, height)
  local layout = Layout.shell(width, height)
  local bridge = BridgeClient.status_summary(self.bridge)
  local current_step = CalibrationSession.current_step(self.calibration_session)
  local current_detail = CalibrationSession.describe_step(self.calibration_session)
  local captured = self.calibration_session.captured
  local footer = status_lines(self)

  footer[#footer + 1] = 'Latest sample: ' .. format_sample(bridge)
  footer[#footer + 1] = 'Feedback: ' .. (self.calibration_feedback or 'none')

  draw_shell_scene(layout, 'CALIBRATION', 'guided capture before the first encounter', {
    'Current step: ' .. (current_detail and current_detail.title or 'Complete'),
    current_detail and current_detail.instruction or 'Calibration is complete.',
    '',
    string.format(
      'Neutral: %s',
      captured.neutral and string.format('%.2f', captured.neutral) or 'pending'
    ),
    string.format(
      'Compress: %s',
      captured.compress and string.format('%.2f', captured.compress) or 'pending'
    ),
    string.format(
      'Expand: %s',
      captured.expand and string.format('%.2f', captured.expand) or 'pending'
    ),
    string.format('Hold: %s', captured.hold and string.format('%.2f', captured.hold) or 'pending'),
  }, {
    'Calibration controls',
    '',
    current_step and '[Enter] Capture current step'
      or (
        self.calibration_session.state == 'error' and '[Enter] Restart calibration'
        or '[Enter] Continue to battle'
      ),
    '[Backspace] Return to title',
    '[C] Cycle bridge state',
    '[V] Inject sample',
    '[X] Inject error',
  }, {
    string.format('Neutral: %.2f', self.calibration.neutral),
    string.format('Compress: %.2f', self.calibration.compress),
    string.format('Expand: %.2f', self.calibration.expand),
    string.format('Hold tol: %.2f', self.calibration.hold_tolerance),
    '',
    footer[1],
    footer[2],
    footer[3],
    footer[4],
    footer[5],
    footer[6],
    footer[7],
    footer[8],
  })
end

function App:draw_summary_scene(width, height)
  local layout = Layout.shell(width, height)
  local summary = self.summary
    or {
      outcome = 'unknown',
      turn = 0,
      player_hp = 0,
      enemy_hp = 0,
      enemy_name = 'Unknown',
      last_grade = 'none',
      event_count = #self.log.events,
      next_step = 'Return to title.',
      replay = SessionReplay.new_summary(self.log.session_id),
    }
  local replay = summary.replay or SessionReplay.new_summary(self.log.session_id)
  local grade_counts = replay.battle.grade_counts
  local calibration_status = replay.calibration.completed and 'Complete' or 'Incomplete'

  draw_shell_scene(layout, 'SUMMARY', 'loop complete; return cleanly to title or restart', {
    'Outcome: ' .. summary.outcome,
    'Enemy: ' .. summary.enemy_name,
    string.format('Player HP: %d', summary.player_hp),
    string.format('Enemy HP: %d', summary.enemy_hp),
    string.format('Turns resolved: %d', summary.turn),
    'Last grade: ' .. tostring(summary.last_grade),
    'Calibration: ' .. calibration_status,
    'Next step: ' .. summary.next_step,
  }, {
    'Run breakdown',
    '',
    string.format('Perfect %d', grade_counts.perfect),
    string.format('Good %d', grade_counts.good),
    string.format('Fail %d', grade_counts.fail),
    '',
    string.format('Commands %d', replay.battle.command_count),
    string.format('Prompts %d', replay.battle.prompt_count),
    string.format('Calibration steps %d', replay.calibration.steps_captured),
  }, {
    'Logged events: ' .. tostring(replay.event_count),
    'Session: ' .. tostring(replay.session_id),
    'Scene history: ' .. table.concat(self.flow.history, ' -> '),
    '',
    'Summary controls',
    '[Enter] Return to title',
    '[R] Reset session',
    '',
    replay.summary_presented and 'Summary event logged.' or 'Summary event pending.',
    summary.next_step,
    status_lines(self)[1],
    status_lines(self)[2],
  })
end

function App:draw_battle_scene(width, height)
  local layout = Layout.battle(width, height)
  local bridge = BridgeClient.status_summary(self.bridge)
  local enemy_ratio = hp_ratio(self.state.enemy.hp, self.state.enemy.max_hp)
  local player_ratio = hp_ratio(self.state.player.hp, self.state.player.max_hp)
  local active_prompt = self.state.pending_prompt
  local prompt_color = Presentation.motion_color(active_prompt and active_prompt.motion or nil)
  local phase_color = Presentation.phase_color(self.state.phase)

  Presentation.printf_text(
    'WORKOUTALYPSE // VERTICAL SLICE ARENA',
    0,
    18,
    width,
    'center',
    'subtitle',
    'paper'
  )

  Presentation.draw_panel(layout.enemy, Presentation.styles.enemy)
  Presentation.draw_panel(layout.vitals, Presentation.styles.vitals)
  Presentation.draw_panel(layout.commands, Presentation.styles.commands)
  Presentation.draw_panel(layout.prompt, Presentation.styles.prompt)
  Presentation.draw_panel(layout.log, Presentation.styles.log)
  Presentation.draw_enemy_stage(
    layout.enemy_stage,
    self.state,
    active_prompt and prompt_color or phase_color
  )

  Presentation.draw_chip(
    layout.enemy_read.x,
    layout.enemy_read.y,
    self.state.enemy.name,
    phase_color
  )
  Presentation.print_text(
    string.format('Turn %d', self.state.turn),
    layout.enemy_read.x + layout.enemy_read.w - 96,
    layout.enemy_read.y + 4,
    'small',
    'text_soft'
  )
  Presentation.draw_meter(
    layout.enemy_read.x,
    layout.enemy_read.y + 40,
    layout.enemy_read.w,
    26,
    enemy_ratio,
    { 0.88, 0.3, 0.36, 1 },
    string.format('Enemy HP %d / %d', self.state.enemy.hp, self.state.enemy.max_hp)
  )
  Presentation.printf_text(
    self.state.message,
    layout.enemy_read.x,
    layout.enemy_read.y + 82,
    layout.enemy_read.w,
    'left',
    'body',
    'text'
  )
  if self.state.last_resolution ~= nil then
    Presentation.printf_text(
      'Last result: ' .. self.state.last_resolution.message,
      layout.enemy_read.x,
      layout.enemy_read.y + 118,
      layout.enemy_read.w,
      'left',
      'small',
      'text_soft'
    )
  end

  Presentation.draw_meter(
    layout.vitals.x + 20,
    layout.vitals.y + 20,
    layout.vitals.w - 40,
    26,
    player_ratio,
    { 0.35, 0.78, 0.52, 1 },
    string.format('Player HP %d / %d', self.state.player.hp, self.state.player.max_hp)
  )
  Presentation.draw_box_lines(
    layout.vitals_read.x,
    layout.vitals_read.y,
    layout.vitals_read.w,
    layout.vitals_read.h,
    {
      'Calibration profile',
      string.format('Neutral %.2f', self.calibration.neutral),
      string.format('Compress %.2f', self.calibration.compress),
      string.format('Expand %.2f', self.calibration.expand),
      string.format('Hold tol %.2f', self.calibration.hold_tolerance),
    },
    {
      role = 'tiny',
      kind = 'text_soft',
      extra_spacing = 2,
    }
  )
  Presentation.draw_tension_scale(
    layout.vitals_scale,
    self.calibration,
    bridge.last_sample and bridge.last_sample.tension or nil,
    self.last_motion
  )

  Presentation.draw_chip(
    layout.commands.x + 20,
    layout.commands.y + 20,
    self.state.phase == 'prompt' and 'Prompt Live' or 'Command Ready',
    phase_color
  )
  Presentation.draw_box_lines(
    layout.commands.x + 20,
    layout.commands.y + 60,
    layout.commands.w - 40,
    layout.commands.h - 80,
    command_lines(self.state),
    {
      role = 'tiny',
      kind = 'text',
      extra_spacing = 2,
    }
  )

  local prompt_lines = {
    'Microgame focus layer',
    '',
  }

  if active_prompt ~= nil then
    local chip_width = Presentation.draw_chip(
      layout.prompt.x + 24,
      layout.prompt.y + 24,
      Presentation.motion_label(active_prompt.motion),
      prompt_color
    )
    Presentation.draw_motion_glyph(layout.prompt_icon, active_prompt.motion, prompt_color)

    Presentation.print_text(
      active_prompt.title,
      layout.prompt.x + 24 + chip_width + 12,
      layout.prompt.y + 28,
      'small',
      'paper'
    )

    prompt_lines[#prompt_lines + 1] = 'Prompt ID: ' .. active_prompt.id
    prompt_lines[#prompt_lines + 1] = ''
    prompt_lines[#prompt_lines + 1] = active_prompt.prompt_text
    prompt_lines[#prompt_lines + 1] = ''
    local outcomes = outcome_lines(active_prompt)
    for _, line in ipairs(outcomes) do
      prompt_lines[#prompt_lines + 1] = line
    end
  else
    Presentation.draw_motion_glyph(layout.prompt_icon, nil, prompt_color)
    prompt_lines[#prompt_lines + 1] = 'No prompt is armed.'
    prompt_lines[#prompt_lines + 1] = ''
    prompt_lines[#prompt_lines + 1] = 'Select Attack or Guard to load a'
    prompt_lines[#prompt_lines + 1] = 'motion prompt from the content catalog.'
  end

  Presentation.draw_box_lines(
    layout.prompt_body.x,
    layout.prompt_body.y,
    layout.prompt_body.w,
    layout.prompt_body.h,
    prompt_lines,
    {
      role = 'small',
      kind = 'text',
      align = 'center',
      extra_spacing = 2,
    }
  )

  Presentation.draw_box_lines(
    layout.log_body.x,
    layout.log_body.y,
    layout.log_body.w,
    layout.log_body.h,
    battle_log_lines(self),
    {
      role = 'tiny',
      kind = 'text_soft',
      extra_spacing = 1,
    }
  )
end

function App:draw()
  local width, height = love.graphics.getDimensions()
  Presentation.draw_background(width, height, self.flow.current)

  if self.flow.current == 'title' then
    self:draw_title_scene(width, height)
    return
  end

  if self.flow.current == 'calibration' then
    self:draw_calibration_scene(width, height)
    return
  end

  if self.flow.current == 'summary' then
    self:draw_summary_scene(width, height)
    return
  end

  self:draw_battle_scene(width, height)
end

return App
