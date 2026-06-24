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
    local expected_first = '{"index":1,"payload":{"command":"attack","turn":1},"session_id":"demo","type":"command.selected"}'
    local expected_second =
      '{"index":2,"payload":{"command":"attack","grade":"good","turn":1},"session_id":"demo","type":"prompt.resolved"}'

    assert(jsonl:match(expected_first, 1, true) ~= nil, 'first event should be stable')
    assert(jsonl:match(expected_second, 1, true) ~= nil, 'second event should be stable')
  end)
end
