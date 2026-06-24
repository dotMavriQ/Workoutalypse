local BridgeProtocol = require('src.hardware.bridge_protocol')

return function(run_case)
  run_case('bridge protocol encodes and decodes sample lines', function()
    local line = BridgeProtocol.encode_line(BridgeProtocol.sample(1016, 4, 0.75, 'ringcon'))
    local message = BridgeProtocol.decode_line(line)

    assert(message.kind == 'sample', 'sample kind should survive round trip')
    assert(message.sequence == 4, 'sequence should survive round trip')
    assert(message.tension == 0.75, 'tension should survive round trip')
    assert(
      message.protocol_version == BridgeProtocol.PROTOCOL_VERSION,
      'protocol version should match'
    )
  end)

  run_case('bridge protocol rejects out-of-range tension', function()
    local ok = pcall(function()
      BridgeProtocol.sample(1016, 4, 1.2, 'ringcon')
    end)

    assert(ok == false, 'out-of-range tension should be rejected')
  end)

  run_case('bridge protocol decodes bridge errors', function()
    local line = BridgeProtocol.encode_line(
      BridgeProtocol.bridge_error(2000, 'BRIDGE_TIMEOUT', 'Bridge heartbeat timed out.', false)
    )
    local message = BridgeProtocol.decode_line(line)

    assert(message.kind == 'bridge_error', 'bridge_error kind should survive round trip')
    assert(message.fatal == false, 'fatal flag should survive round trip')
    assert(message.code == 'BRIDGE_TIMEOUT', 'error code should survive round trip')
  end)
end
