local Calibration = require('src.input.calibration')

local CalibrationSession = {}

CalibrationSession.STEP_ORDER = {
  'neutral',
  'compress',
  'expand',
  'hold',
}

CalibrationSession.STEP_DETAILS = {
  neutral = {
    title = 'Neutral',
    instruction = 'Hold a comfortable neutral ring position, then capture it.',
  },
  compress = {
    title = 'Compress',
    instruction = 'Squeeze to a comfortable attack effort, then capture it.',
  },
  expand = {
    title = 'Expand',
    instruction = 'Pull outward to a comfortable defensive effort, then capture it.',
  },
  hold = {
    title = 'Hold',
    instruction = 'Return near neutral and hold steadily, then capture it.',
  },
}

local function invalid(message)
  return nil, message
end

local function ensure_normalized_tension(tension)
  if type(tension) ~= 'number' then
    return invalid('Calibration capture requires a numeric tension sample.')
  end

  if tension < 0 or tension > 1 then
    return invalid('Calibration samples must stay in the normalized 0.0 to 1.0 range.')
  end

  return true
end

function CalibrationSession.new()
  return {
    captured = {},
    error = nil,
    profile = nil,
    state = 'capturing',
    step_index = 1,
  }
end

function CalibrationSession.restart(session)
  session.captured = {}
  session.error = nil
  session.profile = nil
  session.state = 'capturing'
  session.step_index = 1

  return session
end

function CalibrationSession.current_step(session)
  if session.state ~= 'capturing' then
    return nil
  end

  return CalibrationSession.STEP_ORDER[session.step_index]
end

function CalibrationSession.describe_step(session)
  local step = CalibrationSession.current_step(session)

  if step == nil then
    return nil
  end

  return CalibrationSession.STEP_DETAILS[step]
end

function CalibrationSession.build_profile(captured)
  if type(captured) ~= 'table' then
    return invalid('Calibration measurements must be stored in a table.')
  end

  local neutral = captured.neutral
  local compress = captured.compress
  local expand = captured.expand
  local hold = captured.hold

  local ok, err = ensure_normalized_tension(neutral)
  if not ok then
    return nil, 'Neutral capture is invalid. ' .. err
  end

  ok, err = ensure_normalized_tension(compress)
  if not ok then
    return nil, 'Compress capture is invalid. ' .. err
  end

  ok, err = ensure_normalized_tension(expand)
  if not ok then
    return nil, 'Expand capture is invalid. ' .. err
  end

  ok, err = ensure_normalized_tension(hold)
  if not ok then
    return nil, 'Hold capture is invalid. ' .. err
  end

  if compress >= neutral - 0.05 then
    return invalid('Compress capture must land at least 0.05 below neutral.')
  end

  if expand <= neutral + 0.05 then
    return invalid('Expand capture must land at least 0.05 above neutral.')
  end

  local hold_delta = math.abs(hold - neutral)

  if hold_delta > 0.12 then
    return invalid('Hold capture drifted too far from neutral.')
  end

  local hold_tolerance = math.max(0.03, hold_delta + 0.02)

  return Calibration.new({
    neutral = neutral,
    compress = compress,
    expand = expand,
    hold_tolerance = hold_tolerance,
  })
end

function CalibrationSession.capture(session, tension)
  assert(type(session) == 'table', 'session must be a table')

  if session.state ~= 'capturing' then
    return nil, 'Calibration capture is only available while the session is active.'
  end

  local ok, err = ensure_normalized_tension(tension)
  if not ok then
    return nil, err
  end

  local step = CalibrationSession.current_step(session)
  session.captured[step] = tension

  if session.step_index < #CalibrationSession.STEP_ORDER then
    session.step_index = session.step_index + 1

    return {
      captured_step = step,
      next_step = CalibrationSession.current_step(session),
      status = 'capturing',
    }
  end

  local profile, profile_error = CalibrationSession.build_profile(session.captured)

  if profile == nil then
    session.error = profile_error
    session.state = 'error'

    return {
      captured_step = step,
      error = profile_error,
      status = 'error',
    }
  end

  session.profile = profile
  session.state = 'complete'
  session.error = nil

  return {
    captured_step = step,
    profile = profile,
    status = 'complete',
  }
end

return CalibrationSession
