local Presentation = {}

Presentation.styles = {
  shell_header = {
    accent = { 0.57, 0.45, 0.94, 1 },
    border = { 0.86, 0.86, 0.94, 0.22 },
    fill = { 0.14, 0.16, 0.24, 0.94 },
    highlight = { 0.92, 0.93, 1, 0.06 },
  },
  shell_main = {
    accent = { 0.38, 0.74, 0.92, 1 },
    border = { 0.86, 0.86, 0.94, 0.2 },
    fill = { 0.16, 0.11, 0.18, 0.94 },
    highlight = { 1, 1, 1, 0.04 },
  },
  shell_side = {
    accent = { 0.42, 0.8, 0.56, 1 },
    border = { 0.86, 0.86, 0.94, 0.2 },
    fill = { 0.12, 0.16, 0.17, 0.94 },
    highlight = { 1, 1, 1, 0.04 },
  },
  shell_footer = {
    accent = { 0.94, 0.73, 0.38, 1 },
    border = { 0.86, 0.86, 0.94, 0.18 },
    fill = { 0.09, 0.11, 0.14, 0.96 },
    highlight = { 1, 1, 1, 0.03 },
  },
  enemy = {
    accent = { 0.88, 0.3, 0.36, 1 },
    border = { 0.98, 0.82, 0.86, 0.24 },
    fill = { 0.14, 0.16, 0.22, 0.95 },
    highlight = { 1, 1, 1, 0.05 },
  },
  vitals = {
    accent = { 0.35, 0.78, 0.52, 1 },
    border = { 0.84, 0.94, 0.88, 0.22 },
    fill = { 0.16, 0.11, 0.18, 0.95 },
    highlight = { 1, 1, 1, 0.04 },
  },
  commands = {
    accent = { 0.38, 0.74, 0.92, 1 },
    border = { 0.84, 0.9, 0.98, 0.2 },
    fill = { 0.12, 0.16, 0.17, 0.95 },
    highlight = { 1, 1, 1, 0.04 },
  },
  prompt = {
    accent = { 0.94, 0.73, 0.38, 1 },
    border = { 1, 0.93, 0.78, 0.24 },
    fill = { 0.23, 0.18, 0.12, 0.92 },
    highlight = { 1, 0.96, 0.88, 0.05 },
  },
  log = {
    accent = { 0.57, 0.45, 0.94, 1 },
    border = { 0.86, 0.86, 0.94, 0.18 },
    fill = { 0.09, 0.11, 0.14, 0.96 },
    highlight = { 1, 1, 1, 0.03 },
  },
}

local SCENE_BACKDROPS = {
  battle = {
    base = { 0.05, 0.06, 0.09, 1 },
    glow = { 0.82, 0.28, 0.36, 1 },
    lower = { 0.1, 0.09, 0.12, 1 },
    upper = { 0.15, 0.11, 0.18, 1 },
  },
  calibration = {
    base = { 0.05, 0.07, 0.09, 1 },
    glow = { 0.34, 0.74, 0.94, 1 },
    lower = { 0.08, 0.11, 0.14, 1 },
    upper = { 0.11, 0.17, 0.18, 1 },
  },
  summary = {
    base = { 0.06, 0.06, 0.09, 1 },
    glow = { 0.92, 0.73, 0.38, 1 },
    lower = { 0.09, 0.08, 0.11, 1 },
    upper = { 0.16, 0.13, 0.2, 1 },
  },
  title = {
    base = { 0.06, 0.07, 0.1, 1 },
    glow = { 0.57, 0.45, 0.94, 1 },
    lower = { 0.09, 0.11, 0.14, 1 },
    upper = { 0.12, 0.14, 0.2, 1 },
  },
}

local function mix_color(left, right, t)
  return {
    left[1] + ((right[1] - left[1]) * t),
    left[2] + ((right[2] - left[2]) * t),
    left[3] + ((right[3] - left[3]) * t),
    (left[4] or 1) + (((right[4] or 1) - (left[4] or 1)) * t),
  }
end

local function set_color(color, alpha_scale)
  love.graphics.setColor(color[1], color[2], color[3], (color[4] or 1) * (alpha_scale or 1))
end

function Presentation.motion_label(motion)
  if motion == nil then
    return 'none'
  end

  return motion:gsub('^%l', string.upper)
end

function Presentation.motion_color(motion)
  if motion == 'compress' then
    return { 0.92, 0.46, 0.29, 1 }
  end

  if motion == 'expand' then
    return { 0.33, 0.64, 0.98, 1 }
  end

  if motion == 'hold' then
    return { 0.42, 0.8, 0.56, 1 }
  end

  return { 0.62, 0.64, 0.7, 1 }
end

function Presentation.phase_color(phase)
  if phase == 'prompt' then
    return { 0.94, 0.73, 0.38, 1 }
  end

  if phase == 'victory' then
    return { 0.42, 0.8, 0.56, 1 }
  end

  if phase == 'defeat' then
    return { 0.88, 0.3, 0.36, 1 }
  end

  return { 0.38, 0.74, 0.92, 1 }
end

function Presentation.draw_background(width, height, scene)
  local palette = SCENE_BACKDROPS[scene] or SCENE_BACKDROPS.title

  set_color(palette.base)
  love.graphics.rectangle('fill', 0, 0, width, height)

  for band = 0, 7 do
    local t = band / 7
    local y = math.floor((height / 8) * band)
    local color = mix_color(palette.upper, palette.lower, t)
    set_color(color, 0.9)
    love.graphics.rectangle('fill', 0, y, width, math.ceil(height / 8) + 2)
  end

  set_color(palette.glow, 0.15)
  love.graphics.circle('fill', width * 0.18, height * 0.22, math.min(width, height) * 0.18)
  love.graphics.circle('fill', width * 0.82, height * 0.72, math.min(width, height) * 0.22)

  set_color({ 1, 1, 1, 1 }, 0.04)
  love.graphics.setLineWidth(2)
  for index = 0, 5 do
    local start_y = (height * 0.18) + (index * height * 0.11)
    love.graphics.line(-80, start_y, width * 0.45, start_y - (height * 0.14))
    love.graphics.line(width * 0.55, start_y + (height * 0.14), width + 80, start_y)
  end
end

function Presentation.draw_panel(rect, style)
  local panel_style = style or Presentation.styles.shell_main
  local radius = 18

  set_color({ 0, 0, 0, 1 }, 0.24)
  love.graphics.rectangle('fill', rect.x + 8, rect.y + 10, rect.w, rect.h, radius, radius)

  set_color(panel_style.fill)
  love.graphics.rectangle('fill', rect.x, rect.y, rect.w, rect.h, radius, radius)

  set_color(panel_style.highlight)
  love.graphics.rectangle(
    'fill',
    rect.x + 2,
    rect.y + 2,
    rect.w - 4,
    math.max(28, rect.h * 0.18),
    radius,
    radius
  )

  set_color(panel_style.accent)
  love.graphics.rectangle('fill', rect.x + 2, rect.y + 2, rect.w - 4, 8, radius, radius)

  set_color(panel_style.border)
  love.graphics.rectangle('line', rect.x, rect.y, rect.w, rect.h, radius, radius)

  set_color({ 1, 1, 1, 1 }, 0.08)
  love.graphics.rectangle(
    'line',
    rect.x + 3,
    rect.y + 3,
    rect.w - 6,
    rect.h - 6,
    radius - 3,
    radius - 3
  )
end

function Presentation.draw_meter(x, y, width, height, ratio, fill_color, label)
  set_color({ 0, 0, 0, 1 }, 0.18)
  love.graphics.rectangle('fill', x + 4, y + 6, width, height, 12, 12)

  set_color({ 1, 1, 1, 1 }, 0.08)
  love.graphics.rectangle('fill', x, y, width, height, 12, 12)

  set_color(fill_color, 0.96)
  love.graphics.rectangle('fill', x, y, math.floor(width * ratio), height, 12, 12)

  set_color({ 1, 1, 1, 1 }, 0.18)
  love.graphics.rectangle('line', x, y, width, height, 12, 12)

  set_color({ 1, 1, 1, 1 }, 0.96)
  love.graphics.print(label, x + 12, y + 8)
end

function Presentation.draw_chip(x, y, text, color)
  local width = math.max(96, 16 + (#text * 9))

  set_color({ 0, 0, 0, 1 }, 0.18)
  love.graphics.rectangle('fill', x + 4, y + 4, width, 28, 14, 14)

  set_color(color, 0.96)
  love.graphics.rectangle('fill', x, y, width, 28, 14, 14)

  set_color({ 0.08, 0.09, 0.12, 1 })
  love.graphics.printf(text, x, y + 7, width, 'center')

  set_color({ 1, 1, 1, 1 }, 0.14)
  love.graphics.rectangle('line', x, y, width, 28, 14, 14)

  return width
end

local function draw_arrow(x1, y1, x2, y2, head_size)
  love.graphics.line(x1, y1, x2, y2)

  local dx = x2 - x1
  local dy = y2 - y1
  local length = math.sqrt((dx * dx) + (dy * dy))
  if length == 0 then
    return
  end

  local ux = dx / length
  local uy = dy / length
  local px = -uy
  local py = ux

  love.graphics.polygon(
    'fill',
    x2,
    y2,
    x2 - (ux * head_size) + (px * head_size * 0.55),
    y2 - (uy * head_size) + (py * head_size * 0.55),
    x2 - (ux * head_size) - (px * head_size * 0.55),
    y2 - (uy * head_size) - (py * head_size * 0.55)
  )
end

function Presentation.draw_motion_glyph(rect, motion, color)
  local glyph_color = color or Presentation.motion_color(motion)
  local cx = rect.x + (rect.w * 0.5)
  local cy = rect.y + (rect.h * 0.5)
  local radius = math.min(rect.w, rect.h) * 0.32

  set_color({ 1, 1, 1, 1 }, 0.05)
  love.graphics.circle('fill', cx, cy, radius * 1.35)

  set_color(glyph_color, 0.18)
  love.graphics.circle('fill', cx, cy, radius * 1.1)

  set_color(glyph_color, 0.96)
  love.graphics.setLineWidth(6)
  love.graphics.circle('line', cx, cy, radius)
  love.graphics.circle('fill', cx, cy, radius * 0.16)

  if motion == 'compress' then
    draw_arrow(rect.x + 18, cy, cx - 16, cy, 14)
    draw_arrow(rect.x + rect.w - 18, cy, cx + 16, cy, 14)
  elseif motion == 'expand' then
    draw_arrow(cx - 16, cy, rect.x + 18, cy, 14)
    draw_arrow(cx + 16, cy, rect.x + rect.w - 18, cy, 14)
  elseif motion == 'hold' then
    love.graphics.circle('line', cx, cy, radius * 0.58)
    love.graphics.line(rect.x + 20, cy - 18, rect.x + 20, cy + 18)
    love.graphics.line(rect.x + rect.w - 20, cy - 18, rect.x + rect.w - 20, cy + 18)
    love.graphics.line(rect.x + 20, cy - 18, rect.x + 36, cy - 18)
    love.graphics.line(rect.x + 20, cy + 18, rect.x + 36, cy + 18)
    love.graphics.line(rect.x + rect.w - 20, cy - 18, rect.x + rect.w - 36, cy - 18)
    love.graphics.line(rect.x + rect.w - 20, cy + 18, rect.x + rect.w - 36, cy + 18)
  else
    love.graphics.line(rect.x + 24, cy, rect.x + rect.w - 24, cy)
    love.graphics.line(cx, rect.y + 24, cx, rect.y + rect.h - 24)
  end

  love.graphics.setLineWidth(1)
end

function Presentation.draw_enemy_stage(rect, state, accent_color)
  local aura = accent_color or Presentation.phase_color(state.phase)
  local base_y = rect.y + (rect.h * 0.8)
  local body_color = state.phase == 'victory' and { 0.22, 0.24, 0.29, 1 } or { 0.08, 0.1, 0.13, 1 }
  local eye_color = state.phase == 'victory' and { 0.64, 0.68, 0.72, 0.65 }
    or { 0.98, 0.42, 0.46, 1 }
  local cx = rect.x + (rect.w * 0.48)
  local body_w = rect.w * 0.28
  local body_h = rect.h * 0.18

  love.graphics.setScissor(rect.x, rect.y, rect.w, rect.h)

  set_color(aura, 0.16)
  love.graphics.ellipse(
    'fill',
    cx + (rect.w * 0.04),
    rect.y + (rect.h * 0.42),
    rect.w * 0.24,
    rect.h * 0.26
  )

  set_color({ 1, 1, 1, 1 }, 0.05)
  love.graphics.ellipse('fill', cx, rect.y + (rect.h * 0.5), rect.w * 0.26, rect.h * 0.3)

  set_color({ 0, 0, 0, 1 }, 0.28)
  love.graphics.ellipse('fill', cx, base_y + 8, rect.w * 0.22, rect.h * 0.05)

  set_color(body_color)
  love.graphics.setLineWidth(8)
  love.graphics.line(
    cx - (body_w * 0.6),
    base_y - 6,
    cx - (body_w * 1.25),
    base_y - 32,
    cx - (body_w * 1.55),
    base_y - 12
  )
  love.graphics.setLineWidth(1)
  love.graphics.ellipse('fill', cx, base_y - (body_h * 0.8), body_w, body_h)
  love.graphics.circle('fill', cx + (body_w * 0.45), base_y - (body_h * 1.65), body_h * 0.7)

  love.graphics.polygon(
    'fill',
    cx + (body_w * 0.18),
    base_y - (body_h * 2.05),
    cx + (body_w * 0.45),
    base_y - (body_h * 2.55),
    cx + (body_w * 0.62),
    base_y - (body_h * 1.95)
  )
  love.graphics.polygon(
    'fill',
    cx + (body_w * 0.62),
    base_y - (body_h * 2.02),
    cx + (body_w * 0.86),
    base_y - (body_h * 2.48),
    cx + (body_w * 0.98),
    base_y - (body_h * 1.88)
  )

  set_color(eye_color)
  love.graphics.circle('fill', cx + (body_w * 0.42), base_y - (body_h * 1.68), 4)
  love.graphics.circle('fill', cx + (body_w * 0.66), base_y - (body_h * 1.68), 4)

  love.graphics.setScissor()
end

function Presentation.draw_tension_scale(rect, calibration, sample_tension, current_motion)
  local track_x = rect.x + (rect.w * 0.58)
  local top = rect.y + 18
  local bottom = rect.y + rect.h - 20
  local track_height = bottom - top

  local function value_to_y(value)
    return bottom - (math.max(0, math.min(1, value)) * track_height)
  end

  set_color({ 1, 1, 1, 1 }, 0.92)
  love.graphics.print('Ring read', rect.x, rect.y)

  set_color({ 1, 1, 1, 1 }, 0.08)
  love.graphics.rectangle('fill', track_x - 8, top, 16, track_height, 8, 8)

  local hold_top = value_to_y(calibration.neutral + calibration.hold_tolerance)
  local hold_bottom = value_to_y(calibration.neutral - calibration.hold_tolerance)
  set_color(Presentation.motion_color('hold'), 0.18)
  love.graphics.rectangle('fill', track_x - 18, hold_top, 36, hold_bottom - hold_top, 10, 10)

  set_color({ 1, 1, 1, 1 }, 0.16)
  love.graphics.rectangle('line', track_x - 8, top, 16, track_height, 8, 8)

  for _, marker in ipairs({
    { label = 'Expand', value = calibration.expand, color = Presentation.motion_color('expand') },
    { label = 'Neutral', value = calibration.neutral, color = { 0.88, 0.9, 0.95, 1 } },
    {
      label = 'Compress',
      value = calibration.compress,
      color = Presentation.motion_color('compress'),
    },
  }) do
    local y = value_to_y(marker.value)
    set_color(marker.color, 0.94)
    love.graphics.line(track_x - 28, y, track_x + 28, y)
    love.graphics.print(marker.label, rect.x, y - 7)
  end

  if sample_tension ~= nil then
    local sample_y = value_to_y(sample_tension)
    local marker_color = Presentation.motion_color(current_motion)
    set_color(marker_color, 0.98)
    love.graphics.circle('fill', track_x, sample_y, 7)
    love.graphics.print(string.format('Sample %.2f', sample_tension), rect.x, bottom + 4)
  else
    set_color({ 1, 1, 1, 1 }, 0.72)
    love.graphics.print('Sample none', rect.x, bottom + 4)
  end
end

return Presentation
