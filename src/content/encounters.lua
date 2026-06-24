local CombatPrompts = require('src.content.combat_prompts')

local Encounters = {}

local function ensure_string(value, field_name)
  assert(type(value) == 'string', field_name .. ' must be a string')
end

local function ensure_number(value, field_name)
  assert(type(value) == 'number', field_name .. ' must be a number')
end

local function validate_encounter(encounter)
  assert(type(encounter) == 'table', 'encounter must be a table')
  ensure_string(encounter.id, 'encounter.id')
  assert(type(encounter.enemy) == 'table', 'encounter.enemy must be a table')
  assert(type(encounter.player) == 'table', 'encounter.player must be a table')
  assert(type(encounter.command_prompts) == 'table', 'encounter.command_prompts must be a table')

  ensure_string(encounter.enemy.name, 'encounter.enemy.name')
  ensure_number(encounter.enemy.max_hp, 'encounter.enemy.max_hp')
  ensure_number(encounter.player.max_hp, 'encounter.player.max_hp')

  for command, prompt_id in pairs(encounter.command_prompts) do
    ensure_string(command, 'encounter.command_prompts key')
    ensure_string(prompt_id, 'encounter.command_prompts value')
    local prompt = CombatPrompts.get(prompt_id)
    assert(prompt.command == command, prompt_id .. ' must match encounter command ' .. command)
  end

  return encounter
end

Encounters.vertical_slice = validate_encounter({
  id = 'vertical-slice-encounter',
  enemy = {
    name = 'Dreadmill Rat',
    max_hp = 10,
  },
  player = {
    max_hp = 12,
  },
  command_prompts = {
    attack = 'attack-basic',
    guard = 'guard-basic',
  },
})

return Encounters
