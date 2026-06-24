local Calibration = {}

function Calibration.new(profile)
  assert(type(profile) == 'table', 'Calibration profile must be a table')
  assert(type(profile.neutral) == 'number', 'neutral must be a number')
  assert(type(profile.compress) == 'number', 'compress must be a number')
  assert(type(profile.expand) == 'number', 'expand must be a number')
  assert(type(profile.hold_tolerance) == 'number', 'hold_tolerance must be a number')
  assert(profile.compress < profile.neutral, 'compress must be below neutral')
  assert(profile.expand > profile.neutral, 'expand must be above neutral')
  assert(profile.hold_tolerance > 0, 'hold_tolerance must be positive')

  return {
    neutral = profile.neutral,
    compress = profile.compress,
    expand = profile.expand,
    hold_tolerance = profile.hold_tolerance,
  }
end

function Calibration.classify(profile, tension)
  if tension <= profile.compress then
    return 'compress'
  end

  if tension >= profile.expand then
    return 'expand'
  end

  if math.abs(tension - profile.neutral) <= profile.hold_tolerance then
    return 'hold'
  end

  return 'transition'
end

return Calibration
