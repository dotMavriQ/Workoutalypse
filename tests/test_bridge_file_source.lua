local BridgeFileSource = require('src.hardware.bridge_file_source')

local function append(path, text)
  local handle = assert(io.open(path, 'a'))
  handle:write(text)
  handle:close()
end

return function(run_case)
  run_case('bridge file source reads appended complete lines and buffers partials', function()
    local path = os.tmpname()
    local remove_ok = os.remove(path)
    if remove_ok == nil then
      -- File may not exist yet on some platforms; ignore.
    end

    local source = BridgeFileSource.new(path)

    local first = BridgeFileSource.poll(source)
    assert(first.status == 'waiting', 'missing file should report waiting')

    append(path, '{"kind":"sample"}')
    local second = BridgeFileSource.poll(source)
    assert(second.status == 'ready', 'created file should switch source to ready')
    assert(#second.lines == 0, 'partial line should not flush early')

    append(path, '\n{"kind":"device_status"}\n')
    local third = BridgeFileSource.poll(source)
    assert(#third.lines == 2, 'completed lines should flush after append')
    assert(source.lines_read == 2, 'line count should track emitted lines')

    os.remove(path)
  end)
end
