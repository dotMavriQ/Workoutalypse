local BattleModel = require('src.combat.battle_model')
local Encounters = require('src.content.encounters')

return function(run_case)
  run_case('perfect attack advances turn and deals expected damage', function()
    local state = BattleModel.new({
      enemy = { name = 'Dummy', max_hp = 10 },
      player = { max_hp = 12 },
      command_prompts = Encounters.vertical_slice.command_prompts,
    })

    local prompt = BattleModel.select_command(state, 'attack')
    local resolution = BattleModel.apply_grade(state, 'perfect')

    assert(prompt.id == 'attack-basic', 'attack should load the attack prompt')
    assert(state.enemy.hp == 5, 'perfect attack should deal 5 damage')
    assert(state.phase == 'command', 'state should return to command phase')
    assert(state.turn == 2, 'turn should advance')
    assert(resolution.prompt_id == 'attack-basic', 'resolution should retain the prompt id')
  end)

  run_case('perfect guard prevents damage', function()
    local state = BattleModel.new({
      enemy = { name = 'Dummy', max_hp = 10 },
      player = { max_hp = 12 },
      command_prompts = Encounters.vertical_slice.command_prompts,
    })

    BattleModel.select_command(state, 'guard')
    local resolution = BattleModel.apply_grade(state, 'perfect')

    assert(state.player.hp == 12, 'perfect guard should prevent damage')
    assert(state.phase == 'command', 'state should return to command phase')
    assert(resolution.motion == 'expand', 'guard should resolve through the expand motion')
  end)

  run_case('victory state locks after lethal attack', function()
    local state = BattleModel.new({
      enemy = { name = 'Dummy', max_hp = 5 },
      player = { max_hp = 12 },
      command_prompts = Encounters.vertical_slice.command_prompts,
    })

    BattleModel.select_command(state, 'attack')
    BattleModel.apply_grade(state, 'perfect')

    assert(state.enemy.hp == 0, 'enemy hp should bottom out at zero')
    assert(state.phase == 'victory', 'state should move to victory')
    assert(state.pending_prompt == nil, 'no prompt should remain pending')
  end)
end
