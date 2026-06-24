local EventLog = require('src.analytics.event_log')

return function(run_case)
  run_case('event log exports stable jsonl', function()
    local log = EventLog.new('demo')

    EventLog.record(log, 'command.selected', {
      command = 'attack',
      turn = 1,
    })
    EventLog.record(log, 'prompt.resolved', {
      command = 'attack',
      grade = 'good',
      turn = 1,
    })

    local jsonl = EventLog.to_jsonl(log)
    local expected_first =
      '{"index":1,"payload":{"command":"attack","turn":1},"session_id":"demo","type":"command.selected"}'
    local expected_second =
      '{"index":2,"payload":{"command":"attack","grade":"good","turn":1},"session_id":"demo","type":"prompt.resolved"}'

    assert(jsonl:match(expected_first, 1, true) ~= nil, 'first event should be stable')
    assert(jsonl:match(expected_second, 1, true) ~= nil, 'second event should be stable')
  end)

  run_case('event log round-trips from jsonl', function()
    local log = EventLog.new('demo-roundtrip')

    EventLog.record(log, 'shell.scene_entered', {
      from = nil,
      scene = 'title',
    })
    EventLog.record(log, 'battle.started', {
      encounter_id = 'vertical-slice-encounter',
      enemy = 'Dreadmill Rat',
      enemy_hp = 10,
      player_hp = 12,
    })

    local decoded = EventLog.from_jsonl(EventLog.to_jsonl(log))

    assert(decoded.session_id == 'demo-roundtrip', 'session id should survive round trip')
    assert(#decoded.events == 2, 'all events should survive round trip')
    assert(decoded.events[2].payload.enemy_hp == 10, 'payload values should survive round trip')
  end)
end
