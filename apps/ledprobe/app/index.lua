local lines = {}
local function add(s) lines[#lines + 1] = s end
local KEYS = { 'led', 'light', 'lamp', 'vib', 'haptic', 'buzz', 'beep', 'sound', 'gpio', 'pin', 'pwm', 'notify', 'blink', 'flash', 'indic' }
local function suspicious(n)
  n = tostring(n):lower()
  for _, k in ipairs(KEYS) do if n:find(k, 1, true) then return true end end
  return false
end

local function members(v)
  local t = type(v)
  local out = {}
  if t == 'table' then
    for k, x in pairs(v) do out[#out + 1] = { tostring(k), type(x), x } end
  elseif t == 'userdata' then
    local mt = getmetatable(v)
    local ix = mt and mt.__index
    if type(ix) == 'table' then
      for k, x in pairs(ix) do out[#out + 1] = { tostring(k), type(x), x } end
    end
  end
  table.sort(out, function(a, b) return a[1] < b[1] end)
  return out
end

local function walk(name, v, depth, seen)
  if seen[v] then return end
  if type(v) == 'table' or type(v) == 'userdata' then seen[v] = true end
  local ms = members(v)
  local parts = {}
  for _, m in ipairs(ms) do
    local mark = suspicious(m[1]) and '*' or ''
    parts[#parts + 1] = mark .. m[1] .. (m[2] == 'function' and '()' or '')
  end
  add(name .. ' (' .. type(v) .. ') ' .. table.concat(parts, ' '))
  if depth < 2 then
    for _, m in ipairs(ms) do
      if (m[2] == 'table' or m[2] == 'userdata') and m[1] ~= '_G' and m[1] ~= 'package' then
        walk(name .. '.' .. m[1], m[3], depth + 1, seen)
      end
    end
  end
end

local function pc(label, f)
  local ok, a, b, c = pcall(f)
  if ok and type(a) == 'table' then
    local p = {}
    for k, x in pairs(a) do p[#p + 1] = tostring(k) .. '=' .. tostring(x) end
    table.sort(p)
    add(label .. ' -> {' .. table.concat(p, ', ') .. '}')
  else
    add(label .. ' -> ' .. tostring(ok) .. ' ' .. tostring(a) .. ' ' .. tostring(b))
  end
end

local page = 1
local pages = {}
local built = false

local function build(ctx)
  built = true
  add('LED PROBE. * marks names like led/light/vib/sound.')
  add('api ' .. tostring(ctx.api and ctx.api.major) .. '.' .. tostring(ctx.api and ctx.api.minor))
  if ctx.device then
    for _, k in ipairs({ 'model', 'firmware' }) do add('device.' .. k .. ' = ' .. tostring(ctx.device[k])) end
  end
  if ctx.frontlight then
    pc('frontlight:get()', function() return ctx.frontlight:get() end)
    pc('frontlight.get()', function() return ctx.frontlight.get() end)
  else
    add('ctx.frontlight is nil')
  end
  pc('device:battery()', function() return ctx.device:battery() end)
  walk('ctx', ctx, 0, {})
  -- global scan
  local g = {}
  for k, v in pairs(_G) do
    g[#g + 1] = (suspicious(k) and '*' or '') .. tostring(k)
  end
  table.sort(g)
  add('_G: ' .. table.concat(g, ' '))
  local hits = {}
  local function scan(prefix, t, d, seen)
    if d > 3 or seen[t] then return end
    seen[t] = true
    for k, v in pairs(t) do
      local n = prefix .. tostring(k)
      if suspicious(k) then hits[#hits + 1] = n end
      if type(v) == 'table' and k ~= '_G' then scan(n .. '.', v, d + 1, seen) end
    end
  end
  scan('ctx.', ctx, 0, {})
  scan('_G.', _G, 0, {})
  add('NAME HITS: ' .. (#hits > 0 and table.concat(hits, ' ') or 'none'))
end

local function paginate(g, f)
  pages = {}
  local cur = {}
  local used = 0
  local maxh = 700
  for _, s in ipairs(lines) do
    local n = 1
    local w = 0
    -- rough wrap estimate: 52 chars per line at small font
    n = math.max(1, math.ceil(#s / 50))
    if used + n * 20 > maxh then pages[#pages + 1] = cur; cur = {}; used = 0 end
    cur[#cur + 1] = s
    used = used + n * 20 + 6
  end
  if #cur > 0 then pages[#pages + 1] = cur end
end

function on_draw(ctx, g)
  if not built then
    local ok, err = pcall(build, ctx)
    if not ok then add('ERROR ' .. tostring(err)) end
    paginate(g)
  end
  g:clear(0)
  local f = ctx.fonts.small
  local y = 8
  g:text(8, y, 'Page ' .. page .. '/' .. #pages .. '  tap right = next, left = back', { font = f })
  y = y + 26
  for _, s in ipairs(pages[page] or {}) do
    g:text_box(8, y, 464, 200, s, { font = f })
    local n = math.max(1, math.ceil(#s / 50))
    y = y + n * 20 + 6
  end
end

local CTX
function on_input(c, e)
  if type(e) ~= 'table' then return false end
  if e.type == 'key' then
    if e.key == 'back' then return false end
    local ph = e.phase or e.state
    if ph ~= nil and ph ~= 'down' and ph ~= 'press' and ph ~= 'pressed' then return true end
    if e.key == 'down' or e.key == 'right' then page = math.min(#pages, page + 1)
    elseif e.key == 'up' or e.key == 'left' then page = math.max(1, page - 1) end
    pcall(function() c:invalidate() end)
    return true
  end
  if e.type == 'pointer' and e.phase == 'up' then
    if e.x < 160 then page = math.max(1, page - 1) else page = math.min(#pages, page + 1) end
    pcall(function() c:invalidate() end)
    return true
  end
  return true
end
