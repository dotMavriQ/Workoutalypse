local BattleModel = {}

local ATTACK_DAMAGE = {
  fail = 1,
  good = 3,
  perfect = 5,
}

local GUARD_DAMAGE = {
  fail = 4,
  good = 2,
  perfect = 0,
}

local function assert_grade(grade)
  assert(ATTACK_DAMAGE[grade] ~= nil, 'Unknown grade: ' .. tostring(grade))
end

local function clamp_min_zero(value)
  if value < 0 then
    return 0
  end

  return value
end

function BattleModel.new(encounter)
  return {
    phase = 'command',
    turn = 1,
    pending_command = nil,
    last_command = nil,
    last_grade = nil,
    message = 'Pick Attack or Guard.',
    enemy = {
      name = encounter.enemy.name,
      hp = encounter.enemy.max_hp,
      max_hp = encounter.enemy.max_hp,
    },
    player = {
      hp = encounter.player.max_hp,
      max_hp = encounter.player.max_hp,
    },
  }
end

function BattleModel.select_command(state, command)
  assert(state.phase == 'command', 'Commands can only be selected in command phase')
  assert(command == 'attack' or command == 'guard', 'Unsupported command: ' .. tostring(command))

  state.pending_command = command
  state.last_command = command
  state.phase = command .. '_prompt'

  if command == 'attack' then
    state.message = 'Attack prompt armed. Resolve it with Fail, Good, or Perfect.'
  else
    state.message = 'Guard prompt armed. Brace for incoming damage.'
  end

  return state
end

function BattleModel.apply_grade(state, grade)
  assert_grade(grade)
  assert(state.pending_command ~= nil, 'No command is waiting for a grade')

  state.last_grade = grade

  if state.pending_command == 'attack' then
    state.enemy.hp = clamp_min_zero(state.enemy.hp - ATTACK_DAMAGE[grade])

    if state.enemy.hp == 0 then
      state.phase = 'victory'
      state.pending_command = nil
      state.message = 'Enemy defeated.'
      return state
    end

    state.phase = 'command'
    state.pending_command = nil
    state.turn = state.turn + 1
    state.message = 'Attack landed. Pick the next command.'
    return state
  end

  state.player.hp = clamp_min_zero(state.player.hp - GUARD_DAMAGE[grade])

  if state.player.hp == 0 then
    state.phase = 'defeat'
    state.pending_command = nil
    state.message = 'Player down.'
    return state
  end

  state.phase = 'command'
  state.pending_command = nil
  state.turn = state.turn + 1
  state.message = 'Guard resolved. Pick the next command.'

  return state
end

return BattleModel
