local BattleModel = require('src.combat.battle_model')

return function(run_case)
  run_case('perfect attack advances turn and deals expected damage', function()
    local state = BattleModel.new({
      enemy = { name = 'Dummy', max_hp = 10 },
      player = { max_hp = 12 },
    })

    BattleModel.select_command(state, 'attack')
    BattleModel.apply_grade(state, 'perfect')

    assert(state.enemy.hp == 5, 'perfect attack should deal 5 damage')
    assert(state.phase == 'command', 'state should return to command phase')
    assert(state.turn == 2, 'turn should advance')
  end)

  run_case('perfect guard prevents damage', function()
    local state = BattleModel.new({
      enemy = { name = 'Dummy', max_hp = 10 },
      player = { max_hp = 12 },
    })

    BattleModel.select_command(state, 'guard')
    BattleModel.apply_grade(state, 'perfect')

    assert(state.player.hp == 12, 'perfect guard should prevent damage')
    assert(state.phase == 'command', 'state should return to command phase')
  end)

  run_case('victory state locks after lethal attack', function()
    local state = BattleModel.new({
      enemy = { name = 'Dummy', max_hp = 5 },
      player = { max_hp = 12 },
    })

    BattleModel.select_command(state, 'attack')
    BattleModel.apply_grade(state, 'perfect')

    assert(state.enemy.hp == 0, 'enemy hp should bottom out at zero')
    assert(state.phase == 'victory', 'state should move to victory')
    assert(state.pending_command == nil, 'no command should remain pending')
  end)
end
