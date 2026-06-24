package.path = './?.lua;./?/init.lua;' .. package.path

local total = 0
local failures = 0

local function run_case(name, fn)
  total = total + 1

  local ok, err = pcall(fn)

  if not ok then
    failures = failures + 1
    io.write('FAIL: ' .. name .. '\n' .. err .. '\n')
    return
  end

  io.write('PASS: ' .. name .. '\n')
end

local suites = {
  (require('tests.test_battle_model')),
  (require('tests.test_bridge_client')),
  (require('tests.test_bridge_file_source')),
  (require('tests.test_bridge_protocol')),
  (require('tests.test_bridge_stream')),
  (require('tests.test_calibration')),
  (require('tests.test_calibration_session')),
  (require('tests.test_combat_prompts')),
  (require('tests.test_event_log')),
  (require('tests.test_layout')),
  (require('tests.test_replay_fixtures')),
  (require('tests.test_scene_flow')),
  (require('tests.test_session_replay')),
  (require('tests.test_text_layout')),
}

for _, suite in ipairs(suites) do
  suite(run_case)
end

if failures > 0 then
  error(string.format('%d of %d tests failed', failures, total))
end

io.write(string.format('All %d tests passed\n', total))
