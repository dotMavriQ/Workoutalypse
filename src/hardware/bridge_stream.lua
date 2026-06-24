local BridgeStream = {}

function BridgeStream.new()
  return {
    buffer = '',
  }
end

function BridgeStream.reset(stream)
  assert(type(stream) == 'table', 'stream must be a table')

  stream.buffer = ''

  return stream
end

function BridgeStream.push_chunk(stream, chunk)
  assert(type(stream) == 'table', 'stream must be a table')
  assert(type(chunk) == 'string', 'chunk must be a string')

  if chunk == '' then
    return {}
  end

  stream.buffer = stream.buffer .. chunk

  local lines = {}

  while true do
    local newline_index = stream.buffer:find('\n', 1, true)

    if newline_index == nil then
      break
    end

    lines[#lines + 1] = stream.buffer:sub(1, newline_index)
    stream.buffer = stream.buffer:sub(newline_index + 1)
  end

  return lines
end

return BridgeStream
