package.path = './?.lua;./?/init.lua;' .. package.path

local BridgeProtocol = require('src.hardware.bridge_protocol')

local output_path =
  assert(arg[1], 'usage: lua scripts/bridge_write_demo.lua /path/to/bridge.ndjson')
local handle = assert(io.open(output_path, 'a'))

local messages = {
  BridgeProtocol.device_status(1000, 'ringcon', 'searching', 'Searching for Ring-Con.'),
  BridgeProtocol.device_status(1200, 'ringcon', 'ready', 'Ring-Con stream healthy.'),
  BridgeProtocol.sample(1220, 1, 0.5, 'ringcon'),
  BridgeProtocol.sample(1240, 2, 0.18, 'ringcon'),
  BridgeProtocol.sample(1260, 3, 0.83, 'ringcon'),
  BridgeProtocol.sample(1280, 4, 0.52, 'ringcon'),
}

for _, message in ipairs(messages) do
  handle:write(BridgeProtocol.encode_line(message))
end

handle:close()
