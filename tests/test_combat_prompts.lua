local CombatPrompts = require('src.content.combat_prompts')

return function(run_case)
  run_case('combat prompt catalog exposes validated attack and guard prompts', function()
    local attack = CombatPrompts.get('attack-basic')
    local guard = CombatPrompts.get('guard-basic')

    assert(attack.command == 'attack', 'attack prompt should target the attack command')
    assert(attack.motion == 'compress', 'attack prompt should use compress motion')
    assert(guard.command == 'guard', 'guard prompt should target the guard command')
    assert(guard.motion == 'expand', 'guard prompt should use expand motion')
    assert(
      attack.outcomes.perfect.enemy_hp_delta == -5,
      'attack perfect outcome should be tunable in data'
    )
    assert(
      guard.outcomes.fail.player_hp_delta == -4,
      'guard fail outcome should be tunable in data'
    )
  end)

  run_case('combat prompt validation rejects incomplete outcome data', function()
    local ok = pcall(function()
      CombatPrompts.validate_prompt({
        id = 'broken-prompt',
        title = 'Broken',
        command = 'attack',
        motion = 'compress',
        prompt_text = 'Nope.',
        outcomes = {
          fail = { message = 'missing hp change' },
          good = { enemy_hp_delta = -1, message = 'ok' },
          perfect = { enemy_hp_delta = -2, message = 'ok' },
        },
      })
    end)

    assert(ok == false, 'prompt validation should reject outcomes without hp changes')
  end)
end
