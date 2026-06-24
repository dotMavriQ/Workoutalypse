local Layout = require('src.ui.layout')

local function rect_within(bounds, rect)
  return rect.x >= 0
    and rect.y >= 0
    and rect.w > 0
    and rect.h > 0
    and rect.x + rect.w <= bounds.width
    and rect.y + rect.h <= bounds.height
end

local function rect_within_rect(bounds, rect)
  return rect.x >= bounds.x
    and rect.y >= bounds.y
    and rect.w > 0
    and rect.h > 0
    and rect.x + rect.w <= bounds.x + bounds.w
    and rect.y + rect.h <= bounds.y + bounds.h
end

return function(run_case)
  run_case('battle layout stays inside common desktop sizes', function()
    for _, size in ipairs({
      { width = 1280, height = 720 },
      { width = 1600, height = 900 },
      { width = 1920, height = 1080 },
    }) do
      local battle = Layout.battle(size.width, size.height)

      assert(rect_within(size, battle.enemy), 'enemy panel should stay in bounds')
      assert(
        rect_within_rect(battle.enemy, battle.enemy_stage),
        'enemy stage should stay inside enemy panel'
      )
      assert(
        rect_within_rect(battle.enemy, battle.enemy_read),
        'enemy read should stay inside enemy panel'
      )
      assert(rect_within(size, battle.vitals), 'vitals panel should stay in bounds')
      assert(
        rect_within_rect(battle.vitals, battle.vitals_read),
        'vitals read should stay inside vitals panel'
      )
      assert(
        rect_within_rect(battle.vitals, battle.vitals_scale),
        'vitals scale should stay inside vitals panel'
      )
      assert(rect_within(size, battle.commands), 'commands panel should stay in bounds')
      assert(rect_within(size, battle.prompt), 'prompt panel should stay in bounds')
      assert(
        rect_within_rect(battle.prompt, battle.prompt_icon),
        'prompt icon should stay inside prompt panel'
      )
      assert(
        rect_within_rect(battle.prompt, battle.prompt_body),
        'prompt body should stay inside prompt panel'
      )
      assert(rect_within(size, battle.log), 'log panel should stay in bounds')
      assert(rect_within_rect(battle.log, battle.log_body), 'log body should stay inside log panel')
    end
  end)

  run_case('shell layout stays inside common desktop sizes', function()
    for _, size in ipairs({
      { width = 1280, height = 720 },
      { width = 1600, height = 900 },
      { width = 1920, height = 1080 },
    }) do
      local shell = Layout.shell(size.width, size.height)

      assert(rect_within(size, shell.header), 'header should stay in bounds')
      assert(rect_within(size, shell.main), 'main should stay in bounds')
      assert(rect_within(size, shell.side), 'side should stay in bounds')
      assert(rect_within(size, shell.footer), 'footer should stay in bounds')
    end
  end)
end
