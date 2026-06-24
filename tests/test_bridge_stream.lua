local BridgeStream = require('src.hardware.bridge_stream')

return function(run_case)
  run_case('bridge stream buffers partial lines until newline arrives', function()
    local stream = BridgeStream.new()

    local lines = BridgeStream.push_chunk(stream, '{"kind":"sample"}')
    assert(#lines == 0, 'partial lines should stay buffered')

    lines = BridgeStream.push_chunk(stream, '\n{"kind":"device_status"}\n')
    assert(#lines == 2, 'completed lines should flush once newline arrives')
    assert(lines[1] == '{"kind":"sample"}\n', 'first completed line should be reconstructed')
    assert(lines[2] == '{"kind":"device_status"}\n', 'second line should be emitted directly')
  end)

  run_case('bridge stream reset clears buffered state', function()
    local stream = BridgeStream.new()

    BridgeStream.push_chunk(stream, 'partial')
    BridgeStream.reset(stream)

    local lines = BridgeStream.push_chunk(stream, 'fresh\n')
    assert(#lines == 1 and lines[1] == 'fresh\n', 'reset should drop stale partial data')
  end)
end
