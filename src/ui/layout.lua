local Layout = {}

local function rect(x, y, w, h)
  return {
    x = x,
    y = y,
    w = w,
    h = h,
  }
end

local function inset(source, inset_x, inset_y)
  local horizontal = inset_x or 0
  local vertical = inset_y or horizontal

  return rect(
    source.x + horizontal,
    source.y + vertical,
    source.w - (horizontal * 2),
    source.h - (vertical * 2)
  )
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
  local enemy = rect(margin, margin, width - (margin * 2), top_height)
  local vitals = rect(margin, height - bottom_height - margin, vitals_width, bottom_height)
  local commands = rect(
    width - command_width - margin,
    height - bottom_height - margin,
    command_width,
    bottom_height
  )
  local prompt = rect(
    margin + math.floor((width - (margin * 2)) * 0.16),
    middle_y,
    math.floor((width - (margin * 2)) * 0.68),
    middle_height
  )
  local log = rect(
    margin,
    height - bottom_height - log_height - gutter - margin,
    width - (margin * 2),
    log_height
  )
  local enemy_inner = inset(enemy, 24, 18)
  local enemy_stage_width = math.floor(enemy_inner.w * 0.34)
  local enemy_stage = rect(enemy_inner.x, enemy_inner.y, enemy_stage_width, enemy_inner.h)
  local enemy_read = rect(
    enemy_stage.x + enemy_stage.w + gutter,
    enemy_inner.y,
    enemy_inner.w - enemy_stage.w - gutter,
    enemy_inner.h
  )
  local vitals_scale_width = math.max(96, math.floor(vitals.w * 0.3))
  local vitals_scale = rect(
    vitals.x + vitals.w - vitals_scale_width - 20,
    vitals.y + 54,
    vitals_scale_width,
    vitals.h - 76
  )
  local vitals_read =
    rect(vitals.x + 20, vitals.y + 60, vitals.w - vitals_scale_width - 56, vitals.h - 80)
  local prompt_icon_top = math.max(24, math.floor(prompt.h * 0.16))
  local prompt_icon_size =
    math.max(30, math.min(math.floor(prompt.w * 0.18), math.floor(prompt.h * 0.24)))
  local prompt_icon = rect(
    prompt.x + math.floor((prompt.w - prompt_icon_size) * 0.5),
    prompt.y + prompt_icon_top,
    prompt_icon_size,
    prompt_icon_size
  )
  local prompt_body_y = prompt_icon.y + prompt_icon.h + 16
  local prompt_body =
    rect(prompt.x + 24, prompt_body_y, prompt.w - 48, prompt.h - (prompt_body_y - prompt.y) - 20)
  local log_body = inset(log, 20, 18)

  return {
    enemy = enemy,
    enemy_stage = enemy_stage,
    enemy_read = enemy_read,
    vitals = vitals,
    vitals_read = vitals_read,
    vitals_scale = vitals_scale,
    commands = commands,
    prompt = prompt,
    prompt_icon = prompt_icon,
    prompt_body = prompt_body,
    log = log,
    log_body = log_body,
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
