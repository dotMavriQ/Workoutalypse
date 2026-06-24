local Json = require('src.analytics.json')

local EventLog = {}

local function append_event(log, event)
  assert(type(log) == 'table', 'log must be a table')
  assert(type(event) == 'table', 'event must be a table')
  assert(type(event.index) == 'number', 'event.index must be a number')
  assert(type(event.session_id) == 'string', 'event.session_id must be a string')
  assert(type(event.type) == 'string', 'event.type must be a string')
  assert(type(event.payload) == 'table', 'event.payload must be a table')

  log.events[#log.events + 1] = event

  return event
end

function EventLog.new(session_id)
  return {
    session_id = session_id or 'local-preview',
    events = {},
  }
end

function EventLog.record(log, event_type, payload)
  return append_event(log, {
    index = #log.events + 1,
    session_id = log.session_id,
    type = event_type,
    payload = payload or {},
  })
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

function EventLog.from_jsonl(source)
  assert(type(source) == 'string', 'JSONL source must be a string')

  local log = nil
  local line_index = 0

  for line in source:gmatch('[^\n]+') do
    local trimmed = line:gsub('\r$', '')

    if trimmed ~= '' then
      line_index = line_index + 1
      local event = Json.decode(trimmed)

      if log == nil then
        log = EventLog.new(event.session_id)
      end

      assert(event.index == line_index, 'Event indices must stay contiguous in JSONL replay input')
      append_event(log, event)
    end
  end

  return log or EventLog.new('local-preview')
end

function EventLog.clone(log)
  return EventLog.from_jsonl(EventLog.to_jsonl(log))
end

return EventLog
