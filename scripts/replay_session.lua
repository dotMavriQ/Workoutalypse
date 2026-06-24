package.path = './?.lua;./?/init.lua;' .. package.path

local EventLog = require('src.analytics.event_log')
local Json = require('src.analytics.json')
local SessionReplay = require('src.analytics.session_replay')

local function read_all(handle)
  local chunks = {}

  while true do
    local chunk = handle:read('*a')
    if chunk == nil or chunk == '' then
      break
    end
    chunks[#chunks + 1] = chunk
  end

  return table.concat(chunks)
end

local input_path = arg[1]
local source

if input_path ~= nil and input_path ~= '-' then
  local handle = assert(io.open(input_path, 'r'))
  source = read_all(handle)
  handle:close()
else
  source = read_all(io.stdin)
end

local log = EventLog.from_jsonl(source)
local summary = SessionReplay.replay_log(log)

io.write(Json.encode(summary) .. '\n')
