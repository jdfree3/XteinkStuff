-- Save files: plain Lua data (tables, strings, numbers, booleans) to text and back, without load().
--   ser.encode(t) -> string        ser.decode(s) -> t (or nil, error)
-- Tables are written as {k=v,...} with keys that are strings or integers; shared references are
-- written twice (the run state has none). Strings are quoted with \" \\ \n escapes.
local M = {}

-- keys and strings come from a small set, so their written form is kept (0.5.0)
local KEY, STR, held = {}, {}, 0
local function quote(v)
  local q = '"' .. v:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\n', '\\n') .. '"'
  if held > 600 then STR, held = {}, 0 end
  STR[v] = q; held = held + 1
  return q
end
-- tables that never change once made (the map) are written once: M.freeze(t)
local FROZEN = setmetatable({}, { __mode = 'k' })
function M.freeze(t) if t and FROZEN[t] == nil then FROZEN[t] = true end end
local out, n
local function enc(v)
  local t = type(v)
  if t == 'table' then
    local fz = FROZEN[v]
    if fz and fz ~= true then n = n + 1; out[n] = fz return end
    local n0 = n
    n = n + 1; out[n] = '{'
    local len = #v
    for i = 1, len do enc(v[i]); n = n + 1; out[n] = ',' end
    for k, x in next, v do
      if type(k) == 'string' then
        local ks = KEY[k]
        if not ks then ks = (k:match('^[%a_][%w_]*$') and k or quote(k)) .. '='; KEY[k] = ks end
        n = n + 1; out[n] = ks
        enc(x); n = n + 1; out[n] = ','
      elseif not (math.type(k) == 'integer' and k >= 1 and k <= len) then
        if type(k) ~= 'number' then error('bad key type ' .. type(k)) end
        n = n + 1; out[n] = '['; enc(k); n = n + 1; out[n] = ']='
        enc(x); n = n + 1; out[n] = ','
      end
    end
    n = n + 1; out[n] = '}'
    if fz then FROZEN[v] = table.concat(out, '', n0 + 1, n) end
  elseif t == 'string' then n = n + 1; out[n] = STR[v] or quote(v)
  elseif t == 'number' then n = n + 1; out[n] = math.type(v) == 'integer' and v or string.format('%.17g', v)
  elseif t == 'boolean' then n = n + 1; out[n] = v and 'T' or 'F'
  elseif t == 'nil' then n = n + 1; out[n] = 'N'
  else error('cannot save a ' .. t) end
end

function M.encode(v)
  out, n = {}, 0
  local ok, e = pcall(enc, v)
  local s = ok and table.concat(out) or nil
  out = nil
  if not ok then error(e, 0) end
  return s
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
