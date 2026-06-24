local Layout = {}

local function rect(x, y, w, h)
  return {
    x = x,
    y = y,
    w = w,
    h = h,
  }
end

function Layout.battle(width, height)
  local margin = math.max(24, math.floor(math.min(width, height) * 0.025))
  local gutter = math.max(16, math.floor(margin * 0.66))
  local top_height = math.floor(height * 0.26)
  local bottom_height = math.floor(height * 0.24)
  local command_width = math.floor(width * 0.28)
  local vitals_width = math.floor(width * 0.3)
  local log_height = math.floor(height * 0.18)
  local middle_y = margin + top_height + gutter
  local middle_height = height - middle_y - bottom_height - log_height - (gutter * 2) - margin

  return {
    enemy = rect(margin, margin, width - (margin * 2), top_height),
    vitals = rect(margin, height - bottom_height - margin, vitals_width, bottom_height),
    commands = rect(width - command_width - margin, height - bottom_height - margin, command_width, bottom_height),
    prompt = rect(
      margin + math.floor((width - (margin * 2)) * 0.16),
      middle_y,
      math.floor((width - (margin * 2)) * 0.68),
      middle_height
    ),
    log = rect(margin, height - bottom_height - log_height - gutter - margin, width - (margin * 2), log_height),
  }
end

return Layout
