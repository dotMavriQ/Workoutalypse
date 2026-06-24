local CombatPrompts = {}

local VALID_COMMANDS = {
  attack = true,
  guard = true,
}

local VALID_GRADES = {
  fail = true,
  good = true,
  perfect = true,
}

local VALID_MOTIONS = {
  compress = true,
  expand = true,
  hold = true,
}

local function ensure_string(value, field_name)
  assert(type(value) == 'string', field_name .. ' must be a string')
end

local function ensure_number(value, field_name)
  assert(type(value) == 'number', field_name .. ' must be a number')
end

local function validate_outcome(prompt, grade, outcome)
  assert(type(outcome) == 'table', prompt.id .. ' outcome for ' .. grade .. ' must be a table')
  assert(VALID_GRADES[grade], 'Unknown grade: ' .. tostring(grade))
  ensure_string(outcome.message, prompt.id .. ' ' .. grade .. ' message')

  local has_effect = false

  if outcome.enemy_hp_delta ~= nil then
    ensure_number(outcome.enemy_hp_delta, prompt.id .. ' ' .. grade .. ' enemy_hp_delta')
    has_effect = true
  end

  if outcome.player_hp_delta ~= nil then
    ensure_number(outcome.player_hp_delta, prompt.id .. ' ' .. grade .. ' player_hp_delta')
    has_effect = true
  end

  assert(has_effect, prompt.id .. ' outcome for ' .. grade .. ' must modify player or enemy hp')
end

function CombatPrompts.validate_prompt(prompt)
  assert(type(prompt) == 'table', 'prompt must be a table')
  ensure_string(prompt.id, 'prompt.id')
  ensure_string(prompt.title, prompt.id .. ' title')
  ensure_string(prompt.command, prompt.id .. ' command')
  ensure_string(prompt.motion, prompt.id .. ' motion')
  ensure_string(prompt.prompt_text, prompt.id .. ' prompt_text')
  assert(VALID_COMMANDS[prompt.command], prompt.id .. ' command must be attack or guard')
  assert(VALID_MOTIONS[prompt.motion], prompt.id .. ' motion must be compress, expand, or hold')
  assert(type(prompt.outcomes) == 'table', prompt.id .. ' outcomes must be a table')

  validate_outcome(prompt, 'fail', prompt.outcomes.fail)
  validate_outcome(prompt, 'good', prompt.outcomes.good)
  validate_outcome(prompt, 'perfect', prompt.outcomes.perfect)

  return prompt
end

local CATALOG = {
  ['attack-basic'] = CombatPrompts.validate_prompt({
    id = 'attack-basic',
    title = 'Ring Crush',
    command = 'attack',
    motion = 'compress',
    prompt_text = 'Compress the Ring-Con to power up your swing.',
    outcomes = {
      fail = {
        enemy_hp_delta = -1,
        message = 'The swing glances off.',
      },
      good = {
        enemy_hp_delta = -3,
        message = 'Solid contact lands on the target.',
      },
      perfect = {
        enemy_hp_delta = -5,
        message = 'A crushing hit lands cleanly.',
      },
    },
  }),
  ['guard-basic'] = CombatPrompts.validate_prompt({
    id = 'guard-basic',
    title = 'Brace Pull',
    command = 'guard',
    motion = 'expand',
    prompt_text = 'Expand the Ring-Con to brace against the incoming hit.',
    outcomes = {
      fail = {
        player_hp_delta = -4,
        message = 'Your guard buckles under the hit.',
      },
      good = {
        player_hp_delta = -2,
        message = 'You absorb most of the impact.',
      },
      perfect = {
        player_hp_delta = 0,
        message = 'You deflect the attack cleanly.',
      },
    },
  }),
}

function CombatPrompts.get(prompt_id)
  local prompt = CATALOG[prompt_id]
  assert(prompt ~= nil, 'Unknown combat prompt: ' .. tostring(prompt_id))

  return prompt
end

function CombatPrompts.all()
  return CATALOG
end

return CombatPrompts
