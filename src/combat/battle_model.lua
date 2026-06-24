local CombatPrompts = require('src.content.combat_prompts')

local BattleModel = {}

local function clamp_min_zero(value)
  if value < 0 then
    return 0
  end

  return value
end

local function assert_grade(prompt, grade)
  assert(prompt.outcomes[grade] ~= nil, 'Unknown grade: ' .. tostring(grade))
end

local function clone_outcome(outcome)
  return {
    enemy_hp_delta = outcome.enemy_hp_delta or 0,
    message = outcome.message,
    player_hp_delta = outcome.player_hp_delta or 0,
  }
end

local function clone_prompt(prompt)
  return {
    command = prompt.command,
    id = prompt.id,
    motion = prompt.motion,
    outcomes = prompt.outcomes,
    prompt_text = prompt.prompt_text,
    title = prompt.title,
  }
end

function BattleModel.new(encounter)
  return {
    encounter_id = encounter.id,
    phase = 'command',
    turn = 1,
    command_prompts = encounter.command_prompts,
    pending_prompt = nil,
    last_command = nil,
    last_prompt_id = nil,
    last_grade = nil,
    last_resolution = nil,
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
  local prompt_id = state.command_prompts[command]
  assert(prompt_id ~= nil, 'Unsupported command: ' .. tostring(command))

  local prompt = clone_prompt(CombatPrompts.get(prompt_id))

  state.pending_prompt = prompt
  state.last_command = command
  state.last_prompt_id = prompt.id
  state.phase = 'prompt'
  state.message = prompt.prompt_text

  return prompt
end

function BattleModel.apply_grade(state, grade)
  assert(state.pending_prompt ~= nil, 'No prompt is waiting for a grade')

  local prompt = state.pending_prompt
  assert_grade(prompt, grade)
  local outcome = clone_outcome(prompt.outcomes[grade])

  state.last_grade = grade
  state.last_resolution = {
    command = prompt.command,
    enemy_hp_delta = outcome.enemy_hp_delta,
    grade = grade,
    message = outcome.message,
    motion = prompt.motion,
    player_hp_delta = outcome.player_hp_delta,
    prompt_id = prompt.id,
  }

  state.enemy.hp = clamp_min_zero(state.enemy.hp + outcome.enemy_hp_delta)
  state.player.hp = clamp_min_zero(state.player.hp + outcome.player_hp_delta)

  if state.enemy.hp == 0 then
    state.phase = 'victory'
    state.pending_prompt = nil
    state.message = 'Enemy defeated.'
    return state.last_resolution
  end

  if state.player.hp == 0 then
    state.phase = 'defeat'
    state.pending_prompt = nil
    state.message = 'Player down.'
    return state.last_resolution
  end

  state.phase = 'command'
  state.pending_prompt = nil
  state.turn = state.turn + 1
  state.message = outcome.message .. ' Pick the next command.'

  return state.last_resolution
end

return BattleModel
