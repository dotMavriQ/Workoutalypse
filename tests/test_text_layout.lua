local TextLayout = require('src.ui.text_layout')

local function measure_text(text)
  return #text
end

return function(run_case)
  run_case('text layout wraps long labels inside constrained widths', function()
    local fitted = TextLayout.fit_lines({
      'Hold tolerance: 0.08',
      '[X] Inject bridge error',
    }, 12, 4, measure_text)

    assert(#fitted > 2, 'long labels should wrap into additional lines')

    for _, line in ipairs(fitted) do
      assert(#line <= 12, 'wrapped line should fit the available width')
    end
  end)

  run_case('text layout truncates when height budget is exhausted', function()
    local fitted = TextLayout.fit_lines({
      'Current step: comfortable hold target',
      'Ring read should stay centered and readable.',
    }, 16, 2, measure_text)

    assert(#fitted == 2, 'fitted lines should honor the max line count')
    assert(fitted[2]:sub(-3) == '...', 'last visible line should be ellipsized when truncated')
  end)
end
