local EventLog = require('src.analytics.event_log')
local BridgeClient = require('src.hardware.bridge_client')
local BridgeProtocol = require('src.hardware.bridge_protocol')

return function(run_case)
  run_case('bridge client records device status and samples', function()
    local log = EventLog.new('bridge-client')
    local client = BridgeClient.new(log)

    BridgeClient.push_line(
      client,
      BridgeProtocol.encode_line(
        BridgeProtocol.device_status(1000, 'ringcon', 'ready', 'Ring-Con stream healthy.')
      )
    )
    BridgeClient.push_line(
      client,
      BridgeProtocol.encode_line(BridgeProtocol.sample(1016, 1, 0.81, 'ringcon'))
    )

    local summary = BridgeClient.status_summary(client)

    assert(summary.connection_state == 'ready', 'connection state should be ready')
    assert(summary.samples_received == 1, 'sample count should increase')
    assert(summary.last_sample.sequence == 1, 'last sample sequence should be recorded')
    assert(log.events[1].type == 'bridge.device_status', 'device status should be logged')
    assert(log.events[2].type == 'bridge.sample', 'sample should be logged')
  end)

  run_case('fatal bridge errors move client into error state', function()
    local client = BridgeClient.new()

    BridgeClient.push_line(
      client,
      BridgeProtocol.encode_line(
        BridgeProtocol.bridge_error(1500, 'BRIDGE_DIED', 'Bridge exited.', true)
      )
    )

    local summary = BridgeClient.status_summary(client)

    assert(
      summary.connection_state == 'error',
      'fatal errors should move the client into error state'
    )
    assert(summary.last_error.code == 'BRIDGE_DIED', 'error code should be retained')
  end)
end
