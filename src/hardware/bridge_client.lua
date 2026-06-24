local EventLog = require('src.analytics.event_log')
local BridgeProtocol = require('src.hardware.bridge_protocol')

local BridgeClient = {}

local function record(client, event_type, payload)
  if client.log == nil then
    return
  end

  EventLog.record(client.log, event_type, payload)
end

function BridgeClient.new(log)
  return {
    log = log,
    connection_state = 'disconnected',
    device = 'ringcon',
    last_error = nil,
    last_sample = nil,
    line_count = 0,
    samples_received = 0,
  }
end

function BridgeClient.accept_message(client, message)
  local validated = BridgeProtocol.validate(message)

  if validated.kind == 'device_status' then
    client.device = validated.device
    client.connection_state = validated.state

    if validated.state ~= 'error' then
      client.last_error = nil
    elseif validated.reason then
      client.last_error = {
        code = 'DEVICE_STATE_ERROR',
        message = validated.reason,
        fatal = false,
      }
    end

    record(client, 'bridge.device_status', {
      device = validated.device,
      protocol_version = validated.protocol_version,
      reason = validated.reason,
      state = validated.state,
      timestamp_ms = validated.timestamp_ms,
    })

    return validated
  end

  if validated.kind == 'sample' then
    client.device = validated.device
    client.last_sample = {
      sequence = validated.sequence,
      tension = validated.tension,
      timestamp_ms = validated.timestamp_ms,
    }
    client.samples_received = client.samples_received + 1

    record(client, 'bridge.sample', {
      device = validated.device,
      protocol_version = validated.protocol_version,
      sequence = validated.sequence,
      tension = validated.tension,
      timestamp_ms = validated.timestamp_ms,
    })

    return validated
  end

  client.last_error = {
    code = validated.code,
    message = validated.message,
    fatal = validated.fatal,
  }

  if validated.fatal then
    client.connection_state = 'error'
  end

  record(client, 'bridge.error', {
    code = validated.code,
    fatal = validated.fatal,
    message = validated.message,
    protocol_version = validated.protocol_version,
    timestamp_ms = validated.timestamp_ms,
  })

  return validated
end

function BridgeClient.push_line(client, line)
  client.line_count = client.line_count + 1

  return BridgeClient.accept_message(client, BridgeProtocol.decode_line(line))
end

function BridgeClient.status_summary(client)
  return {
    connection_state = client.connection_state,
    device = client.device,
    last_error = client.last_error,
    last_sample = client.last_sample,
    line_count = client.line_count,
    samples_received = client.samples_received,
  }
end

return BridgeClient
