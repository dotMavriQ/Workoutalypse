local BattleModel = require('src.combat.battle_model')
local EventLog = require('src.analytics.event_log')
local Calibration = require('src.input.calibration')
local BridgeClient = require('src.hardware.bridge_client')
local BridgeProtocol = require('src.hardware.bridge_protocol')
local Layout = require('src.ui.layout')

local App = {}
App.__index = App

local ENCOUNTER = {
  enemy = {
    name = 'Dreadmill Rat',
    max_hp = 10,
  },
  player = {
    max_hp = 12,
  },
}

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
  0.18,
  0.5,
  0.83,
  0.66,
}

local function clone_encounter()
  return {
    enemy = {
      name = ENCOUNTER.enemy.name,
      max_hp = ENCOUNTER.enemy.max_hp,
    },
    player = {
      max_hp = ENCOUNTER.player.max_hp,
    },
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

local function status_lines(app)
  local bridge = BridgeClient.status_summary(app.bridge)

  return {
    'A/G = command   1/2/3 = grade   R = reset session',
    'C = cycle bridge state   V = inject sample   X = inject bridge error',
    string.format('Bridge: %s  Samples: %d  Last: %s', bridge.connection_state, bridge.samples_received, format_sample(bridge)),
    'Motion: ' .. (app.last_motion or 'none') .. '  Error: ' .. format_error(bridge),
    'Phase: ' .. app.state.phase .. '  Last result: ' .. (app.state.last_grade or 'none'),
  }
end

function App.new()
  local self = setmetatable({}, App)

  self.calibration = Calibration.new({
    neutral = 0.5,
    compress = 0.2,
    expand = 0.8,
    hold_tolerance = 0.08,
  })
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
  self.bridge = BridgeClient.new(self.log)
  self.last_motion = nil
  self.debug_bridge_state_index = 1
  self.debug_sample_index = 1
  self:push_bridge_line(
    BridgeProtocol.encode_line(
      BridgeProtocol.device_status(self:timestamp_ms(), 'ringcon', 'disconnected', bridge_reason_for('disconnected'))
    )
  )
  self:reset_battle()
end

function App:reset_battle()
  self.state = BattleModel.new(clone_encounter())
  EventLog.record(self.log, 'battle.reset', {
    enemy = self.state.enemy.name,
    player_hp = self.state.player.hp,
  })
end

function App:update(_dt)
end

function App:cycle_bridge_state()
  self.debug_bridge_state_index = (self.debug_bridge_state_index % #DEBUG_CONNECTION_STATES) + 1

  local state = DEBUG_CONNECTION_STATES[self.debug_bridge_state_index]

  self:push_bridge_line(
    BridgeProtocol.encode_line(
      BridgeProtocol.device_status(self:timestamp_ms(), 'ringcon', state, bridge_reason_for(state))
    )
  )
end

function App:inject_sample()
  local tension = DEBUG_SAMPLE_TENSIONS[self.debug_sample_index]
  self.debug_sample_index = (self.debug_sample_index % #DEBUG_SAMPLE_TENSIONS) + 1

  self:push_bridge_line(
    BridgeProtocol.encode_line(
      BridgeProtocol.sample(self:timestamp_ms(), self.bridge.samples_received + 1, tension, 'ringcon')
    )
  )
end

function App:inject_error()
  self:push_bridge_line(
    BridgeProtocol.encode_line(
      BridgeProtocol.bridge_error(self:timestamp_ms(), 'BRIDGE_TIMEOUT', 'Bridge heartbeat timed out.', false)
    )
  )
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

  if key == 'a' then
    BattleModel.select_command(self.state, 'attack')
    EventLog.record(self.log, 'command.selected', {
      command = 'attack',
      turn = self.state.turn,
    })
    return
  end

  if key == 'g' then
    BattleModel.select_command(self.state, 'guard')
    EventLog.record(self.log, 'command.selected', {
      command = 'guard',
      turn = self.state.turn,
    })
    return
  end

  local grade = GRADE_KEYS[key]

  if grade and self.state.pending_command then
    BattleModel.apply_grade(self.state, grade)
    EventLog.record(self.log, 'prompt.resolved', {
      command = self.state.last_command,
      grade = grade,
      enemy_hp = self.state.enemy.hp,
      player_hp = self.state.player.hp,
      turn = self.state.turn,
    })
  end
end

local function draw_panel(rect, color)
  love.graphics.setColor(color[1], color[2], color[3], color[4] or 1)
  love.graphics.rectangle('fill', rect.x, rect.y, rect.w, rect.h, 18, 18)
  love.graphics.setColor(1, 1, 1, 0.12)
  love.graphics.rectangle('line', rect.x, rect.y, rect.w, rect.h, 18, 18)
end

local function draw_lines(lines, start_x, start_y, line_height)
  local y = start_y

  for _, line in ipairs(lines) do
    love.graphics.print(line, start_x, y)
    y = y + line_height
  end
end

function App:draw()
  local width, height = love.graphics.getDimensions()
  local layout = Layout.battle(width, height)

  love.graphics.setColor(0.96, 0.97, 1)
  love.graphics.printf('Workoutalypse Foundation Preview', 0, 24, width, 'center')

  draw_panel(layout.enemy, { 0.14, 0.16, 0.22, 1 })
  draw_panel(layout.vitals, { 0.16, 0.11, 0.18, 1 })
  draw_panel(layout.commands, { 0.12, 0.16, 0.17, 1 })
  draw_panel(layout.prompt, { 0.23, 0.18, 0.12, 0.92 })
  draw_panel(layout.log, { 0.09, 0.11, 0.14, 1 })

  love.graphics.setColor(1, 1, 1)
  love.graphics.print(self.state.enemy.name, layout.enemy.x + 24, layout.enemy.y + 18)
  love.graphics.print(
    string.format('Enemy HP: %d / %d', self.state.enemy.hp, self.state.enemy.max_hp),
    layout.enemy.x + 24,
    layout.enemy.y + 54
  )
  love.graphics.printf(self.state.message, layout.enemy.x + 24, layout.enemy.y + 94, layout.enemy.w - 48)

  draw_lines(
    {
      string.format('Player HP: %d / %d', self.state.player.hp, self.state.player.max_hp),
      'Calibration neutral: ' .. string.format('%.2f', self.calibration.neutral),
      'Compress threshold: ' .. string.format('%.2f', self.calibration.compress),
      'Expand threshold: ' .. string.format('%.2f', self.calibration.expand),
    },
    layout.vitals.x + 20,
    layout.vitals.y + 20,
    28
  )

  draw_lines(
    {
      'Commands',
      '',
      '[A] Attack',
      '[G] Guard',
      '',
      'Prompt Grades',
      '[1] Fail',
      '[2] Good',
      '[3] Perfect',
    },
    layout.commands.x + 20,
    layout.commands.y + 20,
    28
  )

  love.graphics.printf(
    'Microgame focus layer\n\nRing-Con verbs are normalized before combat sees them.\n\nActive command: '
      .. (self.state.pending_command or 'none'),
    layout.prompt.x + 24,
    layout.prompt.y + 28,
    layout.prompt.w - 48,
    'center'
  )

  draw_lines(status_lines(self), layout.log.x + 20, layout.log.y + 18, 20)
end

return App
