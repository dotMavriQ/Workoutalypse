local TextLayout = require('src.ui.text_layout')

local Presentation = {}
local FONT_PATH = 'assets/fonts/VT323-Regular.ttf'
local assets = nil

Presentation.palette = {
  ink = { 0.08, 0.1, 0.14, 1 },
  paper = { 0.97, 0.95, 0.89, 1 },
  text = { 0.95, 0.95, 0.92, 1 },
  text_soft = { 0.82, 0.85, 0.91, 1 },
  text_dim = { 0.71, 0.75, 0.82, 1 },
  shadow = { 0, 0, 0, 1 },
  border_outer = { 0.96, 0.95, 0.88, 1 },
  border_inner = { 0.46, 0.67, 0.91, 1 },
  fill_deep = { 0.09, 0.12, 0.2, 0.96 },
  fill_mid = { 0.11, 0.14, 0.24, 0.96 },
}

Presentation.styles = {
  shell_header = {
    accent = { 0.74, 0.67, 0.94, 1 },
    border = { 0.92, 0.92, 0.96, 0.96 },
    fill = { 0.1, 0.12, 0.2, 0.97 },
    highlight = { 0.24, 0.31, 0.46, 0.4 },
  },
  shell_main = {
    accent = { 0.49, 0.72, 0.95, 1 },
    border = { 0.92, 0.92, 0.96, 0.96 },
    fill = { 0.08, 0.11, 0.18, 0.97 },
    highlight = { 0.22, 0.28, 0.42, 0.4 },
  },
  shell_side = {
    accent = { 0.52, 0.82, 0.68, 1 },
    border = { 0.92, 0.92, 0.96, 0.96 },
    fill = { 0.08, 0.11, 0.18, 0.97 },
    highlight = { 0.22, 0.28, 0.42, 0.4 },
  },
  shell_footer = {
    accent = { 0.98, 0.83, 0.48, 1 },
    border = { 0.92, 0.92, 0.96, 0.96 },
    fill = { 0.08, 0.11, 0.18, 0.97 },
    highlight = { 0.22, 0.28, 0.42, 0.4 },
  },
  enemy = {
    accent = { 0.94, 0.49, 0.53, 1 },
    border = { 0.92, 0.92, 0.96, 0.96 },
    fill = { 0.1, 0.12, 0.2, 0.97 },
    highlight = { 0.24, 0.31, 0.46, 0.4 },
  },
  vitals = {
    accent = { 0.49, 0.87, 0.63, 1 },
    border = { 0.92, 0.92, 0.96, 0.96 },
    fill = { 0.1, 0.12, 0.2, 0.97 },
    highlight = { 0.24, 0.31, 0.46, 0.4 },
  },
  commands = {
    accent = { 0.49, 0.72, 0.95, 1 },
    border = { 0.92, 0.92, 0.96, 0.96 },
    fill = { 0.1, 0.12, 0.2, 0.97 },
    highlight = { 0.24, 0.31, 0.46, 0.4 },
  },
  prompt = {
    accent = { 0.98, 0.83, 0.48, 1 },
    border = { 0.92, 0.92, 0.96, 0.96 },
    fill = { 0.1, 0.12, 0.2, 0.97 },
    highlight = { 0.24, 0.31, 0.46, 0.4 },
  },
  log = {
    accent = { 0.74, 0.67, 0.94, 1 },
    border = { 0.92, 0.92, 0.96, 0.96 },
    fill = { 0.08, 0.11, 0.18, 0.97 },
    highlight = { 0.22, 0.28, 0.42, 0.4 },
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

local function build_font(size)
  local font = love.graphics.newFont(FONT_PATH, size)
  font:setFilter('nearest', 'nearest')
  return font
end

function Presentation.assets()
  if assets ~= nil then
    return assets
  end

  assets = {
    fonts = {
      logo = build_font(64),
      title = build_font(40),
      subtitle = build_font(28),
      body = build_font(26),
      small = build_font(22),
      tiny = build_font(18),
      chip = build_font(22),
    },
  }

  return assets
end

function Presentation.font(role)
  return Presentation.assets().fonts[role or 'body']
end

function Presentation.set_font(role)
  love.graphics.setFont(Presentation.font(role))
end

function Presentation.line_height(role, extra)
  return Presentation.font(role):getHeight() + (extra or 4)
end

function Presentation.set_text_color(kind, alpha_scale)
  local palette = Presentation.palette
  local color = palette[kind or 'text'] or palette.text
  set_color(color, alpha_scale)
end

function Presentation.print_text(text, x, y, role, kind)
  Presentation.set_font(role)
  Presentation.set_text_color(kind)
  love.graphics.print(text, x, y)
end

function Presentation.printf_text(text, x, y, width, align, role, kind)
  Presentation.set_font(role)
  Presentation.set_text_color(kind)
  love.graphics.printf(text, x, y, width, align or 'left')
end

function Presentation.draw_box_lines(x, y, width, height, lines, options)
  local config = options or {}
  local role = config.role or 'body'
  local kind = config.kind or 'text'
  local align = config.align or 'left'
  local extra_spacing = config.extra_spacing or 4
  local line_height = Presentation.line_height(role, extra_spacing)
  local max_lines = math.max(1, math.floor(height / line_height))
  local font = Presentation.font(role)
  local fitted = TextLayout.fit_lines(lines, width, max_lines, function(text)
    return font:getWidth(text)
  end)

  for index, line in ipairs(fitted) do
    Presentation.printf_text(line, x, y + ((index - 1) * line_height), width, align, role, kind)
  end

  return fitted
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

  love.graphics.setLineWidth(1)
end

function Presentation.draw_panel(rect, style)
  local panel_style = style or Presentation.styles.shell_main
  local radius = 8

  set_color(Presentation.palette.shadow, 0.28)
  love.graphics.rectangle('fill', rect.x + 6, rect.y + 8, rect.w, rect.h, radius, radius)

  set_color(panel_style.fill)
  love.graphics.rectangle('fill', rect.x, rect.y, rect.w, rect.h, radius, radius)

  set_color(panel_style.highlight)
  love.graphics.rectangle(
    'fill',
    rect.x + 4,
    rect.y + 4,
    rect.w - 8,
    rect.h - 8,
    radius - 2,
    radius - 2
  )

  for stripe = 0, math.floor((rect.h - 12) / 10) do
    local y = rect.y + 8 + (stripe * 10)
    set_color(panel_style.accent, stripe % 2 == 0 and 0.06 or 0.03)
    love.graphics.rectangle('fill', rect.x + 8, y, rect.w - 16, 4)
  end

  set_color(Presentation.palette.border_outer)
  love.graphics.setLineWidth(4)
  love.graphics.rectangle('line', rect.x + 1, rect.y + 1, rect.w - 2, rect.h - 2, radius, radius)

  set_color(Presentation.palette.border_inner)
  love.graphics.setLineWidth(2)
  love.graphics.rectangle(
    'line',
    rect.x + 7,
    rect.y + 7,
    rect.w - 14,
    rect.h - 14,
    radius - 4,
    radius - 4
  )

  set_color(panel_style.accent)
  love.graphics.setLineWidth(1)
  love.graphics.rectangle(
    'line',
    rect.x + 11,
    rect.y + 11,
    rect.w - 22,
    rect.h - 22,
    radius - 6,
    radius - 6
  )
  love.graphics.setLineWidth(1)
end

function Presentation.draw_meter(x, y, width, height, ratio, fill_color, label)
  set_color(Presentation.palette.shadow, 0.18)
  love.graphics.rectangle('fill', x + 4, y + 6, width, height, 12, 12)

  set_color({ 0.14, 0.17, 0.28, 1 }, 0.95)
  love.graphics.rectangle('fill', x, y, width, height, 12, 12)

  set_color(fill_color, 0.96)
  love.graphics.rectangle('fill', x, y, math.floor(width * ratio), height, 12, 12)

  set_color(Presentation.palette.border_outer, 0.4)
  love.graphics.rectangle('line', x, y, width, height, 12, 12)

  Presentation.print_text(label, x + 12, y + 6, 'small', 'paper')
end

function Presentation.draw_chip(x, y, text, color)
  local width = math.max(108, 22 + (#text * 10))

  set_color(Presentation.palette.shadow, 0.18)
  love.graphics.rectangle('fill', x + 4, y + 4, width, 32, 10, 10)

  set_color(color, 0.96)
  love.graphics.rectangle('fill', x, y, width, 32, 10, 10)

  Presentation.printf_text(text, x, y + 5, width, 'center', 'chip', 'ink')

  set_color(Presentation.palette.border_outer, 0.42)
  love.graphics.rectangle('line', x, y, width, 32, 10, 10)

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

  Presentation.print_text('Ring read', rect.x, rect.y, 'small', 'paper')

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
    Presentation.print_text(marker.label, rect.x, y - 8, 'tiny', 'text_soft')
  end

  if sample_tension ~= nil then
    local sample_y = value_to_y(sample_tension)
    local marker_color = Presentation.motion_color(current_motion)
    set_color(marker_color, 0.98)
    love.graphics.circle('fill', track_x, sample_y, 7)
    Presentation.print_text(
      string.format('Sample %.2f', sample_tension),
      rect.x,
      bottom + 4,
      'tiny',
      'paper'
    )
  else
    Presentation.print_text('Sample none', rect.x, bottom + 4, 'tiny', 'text_dim')
  end
end

return Presentation
