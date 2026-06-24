local BattleModel = require('src.combat.battle_model')
local EventLog = require('src.analytics.event_log')
local Calibration = require('src.input.calibration')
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

local function status_lines(state)
  return {
    'A = Attack   G = Guard   1/2/3 = Fail/Good/Perfect   R = Reset',
    'Motion verbs: compress / expand / hold',
    'Mandatory calibration is represented by a stable sample profile.',
    'Hardware is expected to flow through an external local bridge process.',
    'Current phase: ' .. state.phase,
    'Last result: ' .. (state.last_grade or 'none'),
  }
end

function App.new()
  local self = setmetatable({}, App)

  self.log = EventLog.new('preview-session')
  self.calibration = Calibration.new({
    neutral = 0.5,
    compress = 0.2,
    expand = 0.8,
    hold_tolerance = 0.08,
  })

  self:reset_battle()

  return self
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

function App:keypressed(key)
  if key == 'r' then
    self.log = EventLog.new('preview-session')
    self:reset_battle()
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

  draw_lines(status_lines(self.state), layout.log.x + 20, layout.log.y + 20, 26)
end

return App
