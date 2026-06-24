local Calibration = require('src.input.calibration')

return function(run_case)
  run_case('calibration classifies compress hold and expand', function()
    local profile = Calibration.new({
      neutral = 0.5,
      compress = 0.2,
      expand = 0.8,
      hold_tolerance = 0.05,
    })

    assert(
      Calibration.classify(profile, 0.1) == 'compress',
      'low value should classify as compress'
    )
    assert(Calibration.classify(profile, 0.5) == 'hold', 'neutral value should classify as hold')
    assert(Calibration.classify(profile, 0.9) == 'expand', 'high value should classify as expand')
    assert(
      Calibration.classify(profile, 0.68) == 'transition',
      'intermediate values should classify as transition'
    )
  end)
end
