-- Save files: plain Lua data (tables, strings, numbers, booleans) to text and back, without load().
--   ser.encode(t) -> string        ser.decode(s) -> t (or nil, error)
-- Tables are written as {k=v,...} with keys that are strings or integers; shared references are
-- written twice (the run state has none). Strings are quoted with \" \\ \n escapes.
local M = {}

local function enc(v, out)
  local t = type(v)
  if t == 'table' then
    out[#out + 1] = '{'
    local n = #v
    for i = 1, n do enc(v[i], out); out[#out + 1] = ',' end
    for k, x in pairs(v) do
      local kt = type(k)
      if not (kt == 'number' and math.type(k) == 'integer' and k >= 1 and k <= n) then
        if kt == 'string' then
          if k:match('^[%a_][%w_]*$') then out[#out + 1] = k else enc(k, out) end
        elseif kt == 'number' then
          out[#out + 1] = '['; enc(k, out); out[#out + 1] = ']'
        else
          error('bad key type ' .. kt)
        end
        out[#out + 1] = '='
        enc(x, out)
        out[#out + 1] = ','
      end
    end
    out[#out + 1] = '}'
  elseif t == 'string' then
    out[#out + 1] = '"' .. v:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\n', '\\n') .. '"'
  elseif t == 'number' then
    if math.type(v) == 'integer' then out[#out + 1] = string.format('%d', v)
    else out[#out + 1] = string.format('%.17g', v) end
  elseif t == 'boolean' then
    out[#out + 1] = v and 'T' or 'F'
  elseif t == 'nil' then
    out[#out + 1] = 'N'
  else
    error('cannot save a ' .. t)
  end
end

function M.encode(v)
  local out = {}
  enc(v, out)
  return table.concat(out)
end

function M.decode(s)
  local pos = 1
  local sub, byte, find = string.sub, string.byte, string.find
  local value

  local function str()
    local parts = {}
    pos = pos + 1
    while true do
      local a = find(s, '["\\]', pos)
      if not a then error('unclosed string') end
      parts[#parts + 1] = sub(s, pos, a - 1)
      if byte(s, a) == 34 then pos = a + 1; break end
      local e = sub(s, a + 1, a + 1)
      parts[#parts + 1] = (e == 'n') and '\n' or e
      pos = a + 2
    end
    return table.concat(parts)
  end

  local function num()
    local a, b = find(s, '^%-?[%d%.eE%+%-]+', pos)
    if not a then error('bad number at ' .. pos) end
    local t = sub(s, a, b)
    pos = b + 1
    return math.tointeger(tonumber(t)) or tonumber(t)
  end

  local function tbl()
    local t, n = {}, 0
    pos = pos + 1
    while true do
      local c = sub(s, pos, pos)
      if c == '}' then pos = pos + 1; return t end
      if c == '' then error('unclosed table') end
      local k = nil
      if c == '[' then
        pos = pos + 1
        k = value()
        pos = pos + 1          -- ]
        pos = pos + 1          -- =
      else
        local a, b = find(s, '^[%a_][%w_]*=', pos)
        if a then
          k = sub(s, a, b - 1); pos = b + 1
        elseif c == '"' then
          local save = pos
          local sv = str()
          if sub(s, pos, pos) == '=' then k = sv; pos = pos + 1 else pos = save end
        end
      end
      local v = value()
      if k == nil then n = n + 1; t[n] = v else t[k] = v end
      if sub(s, pos, pos) == ',' then pos = pos + 1 end
    end
  end

  value = function()
    local c = sub(s, pos, pos)
    if c == '{' then return tbl()
    elseif c == '"' then return str()
    elseif c == 'T' then pos = pos + 1; return true
    elseif c == 'F' then pos = pos + 1; return false
    elseif c == 'N' then pos = pos + 1; return nil
    else return num() end
  end

  local ok, r = pcall(value)
  if not ok then return nil, r end
  return r
end

return M
