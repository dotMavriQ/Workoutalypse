local TextLayout = {}

local function default_measure(text)
  return #text
end

local function trim_trailing_space(text)
  return (text:gsub('%s+$', ''))
end

local function split_long_token(token, max_width, measure_text)
  local parts = {}
  local start_index = 1

  while start_index <= #token do
    local best_end = nil

    for finish = start_index, #token do
      local fragment = token:sub(start_index, finish)
      if measure_text(fragment) <= max_width then
        best_end = finish
      else
        break
      end
    end

    assert(best_end ~= nil, 'max_width is too small to fit any text')
    parts[#parts + 1] = token:sub(start_index, best_end)
    start_index = best_end + 1
  end

  return parts
end

local function wrap_line(line, max_width, measure_text)
  if line == '' then
    return { '' }
  end

  local wrapped = {}
  local current = ''

  for token in line:gmatch('%S+') do
    local token_parts = measure_text(token) <= max_width and { token }
      or split_long_token(token, max_width, measure_text)

    for _, part in ipairs(token_parts) do
      local candidate = current == '' and part or (current .. ' ' .. part)

      if measure_text(candidate) <= max_width then
        current = candidate
      else
        if current ~= '' then
          wrapped[#wrapped + 1] = current
        end
        current = part
      end
    end
  end

  if current ~= '' then
    wrapped[#wrapped + 1] = current
  end

  return wrapped
end

local function fit_with_ellipsis(text, max_width, measure_text, force_ellipsis)
  local ellipsis = '...'
  if not force_ellipsis and measure_text(text) <= max_width then
    return text
  end

  local trimmed = trim_trailing_space(text)
  while trimmed ~= '' and measure_text(trimmed .. ellipsis) > max_width do
    trimmed = trim_trailing_space(trimmed:sub(1, #trimmed - 1))
  end

  if trimmed == '' then
    local bare = ellipsis
    while bare ~= '' and measure_text(bare) > max_width do
      bare = bare:sub(1, #bare - 1)
    end
    return bare
  end

  return trimmed .. ellipsis
end

function TextLayout.fit_lines(lines, max_width, max_lines, measure_text)
  assert(type(lines) == 'table', 'lines must be a table')
  assert(type(max_width) == 'number' and max_width > 0, 'max_width must be positive')
  assert(type(max_lines) == 'number' and max_lines >= 0, 'max_lines must be zero or greater')

  if max_lines == 0 then
    return {}
  end

  local measure = measure_text or default_measure
  local fitted = {}
  local truncated = false

  for _, line in ipairs(lines) do
    local wrapped = wrap_line(line, max_width, measure)

    for _, wrapped_line in ipairs(wrapped) do
      if #fitted == max_lines then
        truncated = true
        break
      end

      fitted[#fitted + 1] = wrapped_line
    end

    if truncated then
      break
    end
  end

  if truncated and #fitted > 0 then
    fitted[#fitted] = fit_with_ellipsis(fitted[#fitted], max_width, measure, true)
  end

  return fitted
end

return TextLayout
