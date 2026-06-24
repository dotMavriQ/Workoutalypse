local Json = require('src.analytics.json')

local EventLog = {}

function EventLog.new(session_id)
  return {
    session_id = session_id or 'local-preview',
    events = {},
  }
end

function EventLog.record(log, event_type, payload)
  local event = {
    index = #log.events + 1,
    session_id = log.session_id,
    type = event_type,
    payload = payload or {},
  }

  log.events[#log.events + 1] = event

  return event
end

function EventLog.to_jsonl(log)
  local lines = {}

  for _, event in ipairs(log.events) do
    lines[#lines + 1] = Json.encode(event)
  end

  if #lines == 0 then
    return ''
  end

  return table.concat(lines, '\n') .. '\n'
end

return EventLog
