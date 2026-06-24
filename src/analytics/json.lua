local Json = {}
Json.null = {}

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

local function decode_error(index, message)
  error(string.format('Invalid JSON at character %d: %s', index, message))
end

local function skip_whitespace(source, index)
  while index <= #source do
    local char = source:sub(index, index)

    if char ~= ' ' and char ~= '\n' and char ~= '\r' and char ~= '\t' then
      break
    end

    index = index + 1
  end

  return index
end

local parse_value

local function parse_string(source, index)
  index = index + 1

  local chunks = {}

  while index <= #source do
    local char = source:sub(index, index)

    if char == '"' then
      return table.concat(chunks), index + 1
    end

    if char == '\\' then
      local escaped = source:sub(index + 1, index + 1)

      if escaped == '"' or escaped == '\\' or escaped == '/' then
        chunks[#chunks + 1] = escaped
        index = index + 2
      elseif escaped == 'b' then
        chunks[#chunks + 1] = '\b'
        index = index + 2
      elseif escaped == 'f' then
        chunks[#chunks + 1] = '\f'
        index = index + 2
      elseif escaped == 'n' then
        chunks[#chunks + 1] = '\n'
        index = index + 2
      elseif escaped == 'r' then
        chunks[#chunks + 1] = '\r'
        index = index + 2
      elseif escaped == 't' then
        chunks[#chunks + 1] = '\t'
        index = index + 2
      else
        decode_error(index, 'unsupported escape sequence')
      end
    else
      chunks[#chunks + 1] = char
      index = index + 1
    end
  end

  decode_error(index, 'unterminated string')
end

local function parse_number(source, index)
  local fragment = source:sub(index)
  local candidate = fragment:match('^-?%d+%.?%d*[eE]?[+-]?%d*')

  if not candidate then
    decode_error(index, 'invalid number')
  end

  local value = tonumber(candidate)

  if value == nil then
    decode_error(index, 'invalid numeric value')
  end

  return value, index + #candidate
end

local function parse_literal(source, index, literal, value)
  if source:sub(index, index + #literal - 1) ~= literal then
    decode_error(index, 'invalid literal')
  end

  return value, index + #literal
end

local function parse_array(source, index)
  local result = {}
  index = index + 1
  index = skip_whitespace(source, index)

  if source:sub(index, index) == ']' then
    return result, index + 1
  end

  while index <= #source do
    local value
    value, index = parse_value(source, index)
    result[#result + 1] = value
    index = skip_whitespace(source, index)

    local char = source:sub(index, index)

    if char == ']' then
      return result, index + 1
    end

    if char ~= ',' then
      decode_error(index, 'expected array separator')
    end

    index = skip_whitespace(source, index + 1)
  end

  decode_error(index, 'unterminated array')
end

local function parse_object(source, index)
  local result = {}
  index = index + 1
  index = skip_whitespace(source, index)

  if source:sub(index, index) == '}' then
    return result, index + 1
  end

  while index <= #source do
    if source:sub(index, index) ~= '"' then
      decode_error(index, 'object keys must be strings')
    end

    local key
    key, index = parse_string(source, index)
    index = skip_whitespace(source, index)

    if source:sub(index, index) ~= ':' then
      decode_error(index, 'expected key/value separator')
    end

    index = skip_whitespace(source, index + 1)

    local value
    value, index = parse_value(source, index)
    result[key] = value
    index = skip_whitespace(source, index)

    local char = source:sub(index, index)

    if char == '}' then
      return result, index + 1
    end

    if char ~= ',' then
      decode_error(index, 'expected object separator')
    end

    index = skip_whitespace(source, index + 1)
  end

  decode_error(index, 'unterminated object')
end

parse_value = function(source, index)
  index = skip_whitespace(source, index)

  local char = source:sub(index, index)

  if char == '"' then
    return parse_string(source, index)
  end

  if char == '{' then
    return parse_object(source, index)
  end

  if char == '[' then
    return parse_array(source, index)
  end

  if char == '-' or char:match('%d') then
    return parse_number(source, index)
  end

  if char == 't' then
    return parse_literal(source, index, 'true', true)
  end

  if char == 'f' then
    return parse_literal(source, index, 'false', false)
  end

  if char == 'n' then
    return parse_literal(source, index, 'null', Json.null)
  end

  decode_error(index, 'unexpected token')
end

function Json.decode(source)
  assert(type(source) == 'string', 'JSON source must be a string')

  local value, index = parse_value(source, 1)
  index = skip_whitespace(source, index)

  if index <= #source then
    decode_error(index, 'unexpected trailing content')
  end

  return value
end

return Json
