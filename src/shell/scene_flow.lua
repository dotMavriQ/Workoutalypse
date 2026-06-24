local EventLog = require('src.analytics.event_log')

local SceneFlow = {}

local VALID_TRANSITIONS = {
  title = {
    calibration = true,
  },
  calibration = {
    battle = true,
    title = true,
  },
  battle = {
    summary = true,
  },
  summary = {
    title = true,
  },
}

local function record_scene(flow, scene, previous_scene)
  EventLog.record(flow.log, 'shell.scene_entered', {
    from = previous_scene,
    index = #flow.history,
    scene = scene,
  })
end

function SceneFlow.new(log)
  local flow = {
    current = 'title',
    history = { 'title' },
    log = log,
  }

  record_scene(flow, 'title', nil)

  return flow
end

function SceneFlow.transition(flow, next_scene)
  assert(type(flow) == 'table', 'flow must be a table')
  assert(type(next_scene) == 'string', 'next_scene must be a string')
  assert(
    VALID_TRANSITIONS[flow.current] ~= nil,
    'Unknown current scene: ' .. tostring(flow.current)
  )
  assert(
    VALID_TRANSITIONS[flow.current][next_scene],
    flow.current .. ' cannot transition to ' .. next_scene
  )

  local previous_scene = flow.current
  flow.current = next_scene
  flow.history[#flow.history + 1] = next_scene

  record_scene(flow, next_scene, previous_scene)

  return flow
end

function SceneFlow.reset(flow)
  assert(type(flow) == 'table', 'flow must be a table')

  flow.current = 'title'
  flow.history = { 'title' }

  EventLog.record(flow.log, 'shell.scene_reset', {
    scene = 'title',
  })
  record_scene(flow, 'title', nil)

  return flow
end

return SceneFlow
