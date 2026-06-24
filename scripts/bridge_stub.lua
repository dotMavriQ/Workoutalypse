package.path = './?.lua;./?/init.lua;' .. package.path

local BridgeProtocol = require('src.hardware.bridge_protocol')

local messages = {
  BridgeProtocol.device_status(1000, 'ringcon', 'searching', 'Searching for Ring-Con.'),
  BridgeProtocol.device_status(1250, 'ringcon', 'ready', 'Ring-Con stream healthy.'),
  BridgeProtocol.sample(1266, 1, 0.18, 'ringcon'),
  BridgeProtocol.sample(1282, 2, 0.5, 'ringcon'),
  BridgeProtocol.sample(1298, 3, 0.83, 'ringcon'),
  BridgeProtocol.bridge_error(1500, 'BRIDGE_TIMEOUT', 'Bridge heartbeat timed out.', false),
}

for _, message in ipairs(messages) do
  io.write(BridgeProtocol.encode_line(message))
end
