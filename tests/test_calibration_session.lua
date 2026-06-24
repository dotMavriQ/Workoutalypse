local CalibrationSession = require('src.input.calibration_session')

return function(run_case)
  run_case('calibration session progresses through all guided steps', function()
    local session = CalibrationSession.new()

    local result = CalibrationSession.capture(session, 0.5)
    assert(result.status == 'capturing', 'neutral capture should keep the session active')
    assert(result.next_step == 'compress', 'compress should follow neutral')

    result = CalibrationSession.capture(session, 0.18)
    assert(result.next_step == 'expand', 'expand should follow compress')

    result = CalibrationSession.capture(session, 0.83)
    assert(result.next_step == 'hold', 'hold should follow expand')

    result = CalibrationSession.capture(session, 0.52)
    assert(result.status == 'complete', 'fourth capture should complete the session')
    assert(result.profile.neutral == 0.5, 'neutral should be retained in the profile')
    assert(result.profile.compress == 0.18, 'compress should be retained in the profile')
    assert(result.profile.expand == 0.83, 'expand should be retained in the profile')
    assert(
      result.profile.hold_tolerance >= 0.03,
      'hold tolerance should be derived from hold drift'
    )
  end)

  run_case('calibration session rejects invalid measurement relationships clearly', function()
    local session = CalibrationSession.new()

    CalibrationSession.capture(session, 0.5)
    CalibrationSession.capture(session, 0.49)
    CalibrationSession.capture(session, 0.83)
    local result = CalibrationSession.capture(session, 0.5)

    assert(result.status == 'error', 'invalid captures should fail the session')
    assert(
      result.error == 'Compress capture must land at least 0.05 below neutral.',
      'relationship failure should be explained clearly'
    )
    assert(session.state == 'error', 'session state should reflect the failure')
  end)

  run_case('calibration session restart restores the first step', function()
    local session = CalibrationSession.new()

    CalibrationSession.capture(session, 0.5)
    CalibrationSession.restart(session)

    assert(session.state == 'capturing', 'restart should return to capturing')
    assert(
      CalibrationSession.current_step(session) == 'neutral',
      'restart should return to neutral capture'
    )
    assert(next(session.captured) == nil, 'restart should clear captured values')
  end)
end
