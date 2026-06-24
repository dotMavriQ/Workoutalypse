local BridgeProtocol = {}

local VALID_KINDS = {
  device_status = true,
  sample = true,
}

local function ensure_number(value, field_name)
  assert(type(value) == 'number', field_name .. ' must be a number')
end

local function ensure_string(value, field_name)
  assert(type(value) == 'string', field_name .. ' must be a string')
end

function BridgeProtocol.validate(message)
  assert(type(message) == 'table', 'Bridge message must be a table')
  assert(VALID_KINDS[message.kind], 'Unknown bridge message kind: ' .. tostring(message.kind))
  ensure_number(message.timestamp_ms, 'timestamp_ms')

  if message.kind == 'sample' then
    ensure_number(message.tension, 'tension')
    return message
  end

  ensure_string(message.device, 'device')
  ensure_string(message.state, 'state')

  return message
end

function BridgeProtocol.sample(timestamp_ms, tension)
  return BridgeProtocol.validate({
    kind = 'sample',
    timestamp_ms = timestamp_ms,
    tension = tension,
  })
end

function BridgeProtocol.device_status(timestamp_ms, device, state)
  return BridgeProtocol.validate({
    kind = 'device_status',
    timestamp_ms = timestamp_ms,
    device = device,
    state = state,
  })
end

return BridgeProtocol
