local Json = require('src.analytics.json')
local SessionReplay = require('src.analytics.session_replay')

local FIXTURE_DIR = 'tests/fixtures/replays'
local FIXTURES = {
  'clean_victory',
  'defeat_recovery',
  'calibration_abort',
}

local function read_file(path)
  local handle = assert(io.open(path, 'r'))
  local source = assert(handle:read('*a'))
  handle:close()
  return source
end

return function(run_case)
  for _, fixture_name in ipairs(FIXTURES) do
    run_case('replay fixture stays stable: ' .. fixture_name, function()
      local source = read_file(string.format('%s/%s.jsonl', FIXTURE_DIR, fixture_name))
      local expected =
        Json.decode(read_file(string.format('%s/%s.expected.json', FIXTURE_DIR, fixture_name)))
      local actual = SessionReplay.replay_jsonl(source)

      actual.recommended_next_step = SessionReplay.recommended_next_step(actual)

      assert(
        Json.encode(actual) == Json.encode(expected),
        'replay fixture summary no longer matches expected output'
      )
    end)
  end
end
