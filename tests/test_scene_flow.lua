local EventLog = require('src.analytics.event_log')
local SceneFlow = require('src.shell.scene_flow')

return function(run_case)
  run_case('scene flow walks title to summary deterministically', function()
    local log = EventLog.new('scene-flow')
    local flow = SceneFlow.new(log)

    SceneFlow.transition(flow, 'calibration')
    SceneFlow.transition(flow, 'battle')
    SceneFlow.transition(flow, 'summary')

    assert(flow.current == 'summary', 'flow should end in summary')
    assert(
      table.concat(flow.history, ' -> ') == 'title -> calibration -> battle -> summary',
      'history should be stable'
    )
    assert(log.events[1].type == 'shell.scene_entered', 'first event should log title entry')
    assert(log.events[4].payload.scene == 'summary', 'summary entry should be logged')
  end)

  run_case('scene flow reset returns to title baseline', function()
    local log = EventLog.new('scene-flow-reset')
    local flow = SceneFlow.new(log)

    SceneFlow.transition(flow, 'calibration')
    SceneFlow.reset(flow)

    assert(flow.current == 'title', 'reset should return to title')
    assert(
      #flow.history == 1 and flow.history[1] == 'title',
      'history should collapse back to title'
    )
    assert(log.events[#log.events - 1].type == 'shell.scene_reset', 'reset event should be logged')
    assert(log.events[#log.events].payload.scene == 'title', 'title re-entry should be logged')
  end)

  run_case('scene flow rejects invalid transitions', function()
    local flow = SceneFlow.new(EventLog.new('scene-flow-invalid'))
    local ok = pcall(function()
      SceneFlow.transition(flow, 'summary')
    end)

    assert(ok == false, 'invalid transitions should fail fast')
  end)
end
