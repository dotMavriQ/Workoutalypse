local Json = require('src.analytics.json')

local BridgeProtocol = {}
BridgeProtocol.PROTOCOL_VERSION = 1

local VALID_KINDS = {
  device_status = true,
  sample = true,
  bridge_error = true,
}

local VALID_DEVICE_STATES = {
  disconnected = true,
  searching = true,
  ready = true,
  error = true,
}

local function ensure_number(value, field_name)
  assert(type(value) == 'number', field_name .. ' must be a number')
end

local function ensure_string(value, field_name)
  assert(type(value) == 'string', field_name .. ' must be a string')
end

local function ensure_boolean(value, field_name)
  assert(type(value) == 'boolean', field_name .. ' must be a boolean')
end

local function ensure_integer(value, field_name)
  ensure_number(value, field_name)
  assert(value % 1 == 0, field_name .. ' must be an integer')
end

local function ensure_optional_string(value, field_name)
  if value == nil then
    return
  end

  ensure_string(value, field_name)
end

function BridgeProtocol.validate(message)
  assert(type(message) == 'table', 'Bridge message must be a table')
  assert(VALID_KINDS[message.kind], 'Unknown bridge message kind: ' .. tostring(message.kind))
  ensure_number(message.timestamp_ms, 'timestamp_ms')
  ensure_integer(message.protocol_version, 'protocol_version')
  assert(
    message.protocol_version == BridgeProtocol.PROTOCOL_VERSION,
    'Unsupported protocol_version: ' .. tostring(message.protocol_version)
  )

  if message.kind == 'sample' then
    ensure_string(message.device, 'device')
    ensure_integer(message.sequence, 'sequence')
    ensure_number(message.tension, 'tension')
    assert(
      message.tension >= 0 and message.tension <= 1,
      'tension must be normalized between 0 and 1'
    )
    return message
  end

  if message.kind == 'device_status' then
    ensure_string(message.device, 'device')
    ensure_string(message.state, 'state')
    assert(VALID_DEVICE_STATES[message.state], 'Unknown device state: ' .. tostring(message.state))
    ensure_optional_string(message.reason, 'reason')
    return message
  end

  ensure_string(message.code, 'code')
  ensure_string(message.message, 'message')
  ensure_boolean(message.fatal, 'fatal')

  return message
end

function BridgeProtocol.sample(timestamp_ms, sequence, tension, device)
  return BridgeProtocol.validate({
    kind = 'sample',
    protocol_version = BridgeProtocol.PROTOCOL_VERSION,
    timestamp_ms = timestamp_ms,
    device = device or 'ringcon',
    sequence = sequence,
    tension = tension,
  })
end

function BridgeProtocol.device_status(timestamp_ms, device, state, reason)
  return BridgeProtocol.validate({
    kind = 'device_status',
    protocol_version = BridgeProtocol.PROTOCOL_VERSION,
    timestamp_ms = timestamp_ms,
    device = device,
    state = state,
    reason = reason,
  })
end

function BridgeProtocol.bridge_error(timestamp_ms, code, message, fatal)
  return BridgeProtocol.validate({
    kind = 'bridge_error',
    protocol_version = BridgeProtocol.PROTOCOL_VERSION,
    timestamp_ms = timestamp_ms,
    code = code,
    message = message,
    fatal = fatal,
  })
end

function BridgeProtocol.encode_line(message)
  return Json.encode(BridgeProtocol.validate(message)) .. '\n'
end

function BridgeProtocol.decode_line(line)
  assert(type(line) == 'string', 'Bridge line must be a string')

  local trimmed = line:gsub('[\r\n]+$', '')
  assert(trimmed ~= '', 'Bridge line must not be empty')

  return BridgeProtocol.validate(Json.decode(trimmed))
end

return BridgeProtocol
