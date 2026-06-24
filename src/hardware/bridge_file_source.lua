local BridgeStream = require('src.hardware.bridge_stream')

local BridgeFileSource = {}

local function classify_open_error(message)
  if message and message:match('No such file') then
    return 'waiting', 'Awaiting external bridge source file.'
  end

  return 'error', message or 'Unable to open external bridge source.'
end

local function set_status(source, status, reason)
  local changed = source.status ~= status or source.reason ~= reason

  source.status = status
  source.reason = reason

  return changed
end

function BridgeFileSource.new(path)
  assert(type(path) == 'string', 'bridge source path must be a string')
  assert(path ~= '', 'bridge source path must not be empty')

  return {
    lines_read = 0,
    offset = 0,
    path = path,
    reason = 'Awaiting external bridge source file.',
    status = 'waiting',
    stream = BridgeStream.new(),
  }
end

function BridgeFileSource.poll(source)
  assert(type(source) == 'table', 'source must be a table')

  local handle, open_error = io.open(source.path, 'r')

  if handle == nil then
    local status, reason = classify_open_error(open_error)

    return {
      lines = {},
      offset = source.offset,
      path = source.path,
      reason = reason,
      status = status,
      status_changed = set_status(source, status, reason),
    }
  end

  local size = assert(handle:seek('end'))

  if size < source.offset then
    source.offset = 0
    BridgeStream.reset(source.stream)
    set_status(source, 'ready', 'Bridge source truncated; replaying from the beginning.')
  end

  assert(handle:seek('set', source.offset))
  local chunk = handle:read('*a') or ''
  source.offset = assert(handle:seek())
  handle:close()

  local lines = BridgeStream.push_chunk(source.stream, chunk)
  source.lines_read = source.lines_read + #lines
  local status_changed = set_status(source, 'ready', 'External bridge source connected.')

  return {
    lines = lines,
    offset = source.offset,
    path = source.path,
    reason = source.reason,
    status = source.status,
    status_changed = status_changed,
  }
end

function BridgeFileSource.status_summary(source)
  return {
    lines_read = source.lines_read,
    offset = source.offset,
    path = source.path,
    reason = source.reason,
    status = source.status,
  }
end

return BridgeFileSource
