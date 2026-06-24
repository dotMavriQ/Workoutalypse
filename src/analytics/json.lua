local Json = {}

local function escape_string(value)
  return value
    :gsub('\\', '\\\\')
    :gsub('"', '\\"')
    :gsub('\n', '\\n')
    :gsub('\r', '\\r')
    :gsub('\t', '\\t')
end

local function is_array(value)
  local count = 0

  for key in pairs(value) do
    if type(key) ~= 'number' or key < 1 or key % 1 ~= 0 then
      return false
    end

    count = count + 1
  end

  for index = 1, count do
    if value[index] == nil then
      return false
    end
  end

  return true
end

local function sorted_keys(value)
  local keys = {}

  for key in pairs(value) do
    keys[#keys + 1] = key
  end

  table.sort(keys, function(left, right)
    return tostring(left) < tostring(right)
  end)

  return keys
end

function Json.encode(value)
  local kind = type(value)

  if kind == 'nil' then
    return 'null'
  end

  if kind == 'boolean' or kind == 'number' then
    return tostring(value)
  end

  if kind == 'string' then
    return '"' .. escape_string(value) .. '"'
  end

  if kind ~= 'table' then
    error('Unsupported JSON type: ' .. kind)
  end

  if is_array(value) then
    local items = {}

    for index = 1, #value do
      items[#items + 1] = Json.encode(value[index])
    end

    return '[' .. table.concat(items, ',') .. ']'
  end

  local items = {}

  for _, key in ipairs(sorted_keys(value)) do
    items[#items + 1] = Json.encode(tostring(key)) .. ':' .. Json.encode(value[key])
  end

  return '{' .. table.concat(items, ',') .. '}'
end

return Json
