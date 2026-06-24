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
    commands = rect(
      width - command_width - margin,
      height - bottom_height - margin,
      command_width,
      bottom_height
    ),
    prompt = rect(
      margin + math.floor((width - (margin * 2)) * 0.16),
      middle_y,
      math.floor((width - (margin * 2)) * 0.68),
      middle_height
    ),
    log = rect(
      margin,
      height - bottom_height - log_height - gutter - margin,
      width - (margin * 2),
      log_height
    ),
  }
end

function Layout.shell(width, height)
  local margin = math.max(24, math.floor(math.min(width, height) * 0.025))
  local gutter = math.max(16, math.floor(margin * 0.66))
  local header_height = math.floor(height * 0.18)
  local footer_height = math.floor(height * 0.18)
  local body_height = height - header_height - footer_height - (gutter * 2) - (margin * 2)
  local main_width = math.floor((width - (margin * 2) - gutter) * 0.64)
  local side_width = width - (margin * 2) - gutter - main_width
  local body_y = margin + header_height + gutter

  return {
    header = rect(margin, margin, width - (margin * 2), header_height),
    main = rect(margin, body_y, main_width, body_height),
    side = rect(margin + main_width + gutter, body_y, side_width, body_height),
    footer = rect(margin, body_y + body_height + gutter, width - (margin * 2), footer_height),
  }
end

return Layout
