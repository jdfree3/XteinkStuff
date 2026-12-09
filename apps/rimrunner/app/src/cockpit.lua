-- Cockpit layer for Rim Runner: three ship interiors (Hauler, Skiff, Courier) chosen from the run seed.
-- Each ship has its own indicator strip along the top, its own key layouts and its own console decoration.
-- All hatching is drawn at an angle. Text is never white (the device cannot draw it).

local G = require('gen')
local A = require('art')

local C = {}
local W, H = kit.W, kit.H
local WHITE = { fill = true, color = 0 }

C.NAMES = { 'Hauler', 'Skiff', 'Courier', 'Tramp', 'Gunboat', 'Barge' }
function C.pick(seed) return G.stream(seed or 1, 6100).int(#C.NAMES) + 1 end

local function fl(n) return math.floor(n + 0.5) end
local function T(gg, x, y, s, f) gg:text(x, y, s, { font = kit.font(f or 'small') }) end
local function TW(s, f) return kit.width(kit.font(f or 'small'), s) end
local function TC(gg, cx, y, s, f) T(gg, cx - TW(s, f) // 2, y, s, f) end
local function R4(r) return r[1], r[2], r[3], r[4] end

------------------------------------------------------------------ small parts

-- diagonal hatching clipped to a rectangle (always at an angle)
function C.hatch(gg, x, y, w, h, step, lw)
  step = step or 10
  for k = -h, w, step do
    local x0, y0, x1, y1 = x + k, y + h, x + k + h, y
    if x0 < x then y0 = y0 - (x - x0); x0 = x end
    if x1 > x + w then y1 = y1 + (x1 - (x + w)); x1 = x + w end
    if x0 < x1 then gg:line(x0, y0, x1, y1, { line_width = lw or 1 }) end
  end
end

function C.toggle(gg, x, y, on)
  gg:rect(x, y, 14, 30, { line_width = 2 })
  local ky = on and y + 6 or y + 24
  gg:line(x + 7, y + 15, x + 7, ky, { line_width = 4 })
  gg:circle(x + 7, ky, 4, { fill = true })
end

function C.lamp(gg, x, y, on)
  gg:circle(x, y, 7, { line_width = 2 })
  if on then gg:circle(x, y, 4, { fill = true }) end
end

-- slashes, so a vent reads as an angled grille
function C.vents(gg, x, y, w, n, gap)
  for i = 0, n - 1 do
    for j = 0, w // 10 - 1 do
      gg:line(x + j * 10, y + i * gap + 8, x + j * 10 + 7, y + i * gap, { line_width = 2 })
    end
  end
end

function C.icon(gg, kind, x, y)
  if kind == 1 then
    gg:circle(x + 7, y + 7, 4, { line_width = 2 })
    gg:line(x + 7, y, x + 7, y + 2); gg:line(x + 7, y + 12, x + 7, y + 14); gg:line(x, y + 7, x + 2, y + 7); gg:line(x + 12, y + 7, x + 14, y + 7)
  elseif kind == 2 then
    gg:circle(x + 7, y + 7, 7, { line_width = 2 }); gg:circle(x + 7, y + 7, 2, { fill = true })
  elseif kind == 3 then
    gg:polygon({ x + 7, y, x + 13, y + 9, x + 10, y + 14, x + 4, y + 14, x + 1, y + 9 }, { line_width = 2 })
  elseif kind == 4 then
    gg:polygon({ x + 1, y, x + 13, y, x + 13, y + 8, x + 7, y + 14, x + 1, y + 8 }, { line_width = 2 })
  else
    gg:rect(x, y, 14, 14, { line_width = 2 }); gg:line(x, y, x + 14, y + 14); gg:line(x + 14, y, x, y + 14)
  end
end

function C.pips(gg, x, y, n, sp, r)
  sp = sp or 12; r = r or 4
  for i = 1, 5 do
    local cx = x + (i - 1) * sp + r
    gg:circle(cx, y + r, r, { line_width = 2 })
    if i <= n then gg:circle(cx, y + r, math.max(1, r - 3), { fill = true }) end
  end
end

function C.dial(gg, cx, cy, r, frac, warn)
  gg:circle(cx, cy, r, { line_width = warn and 4 or 3 })
  for i = 0, 6 do
    local a = math.rad(200 - 220 * i / 6)
    gg:line(fl(cx + (r - 3) * math.cos(a)), fl(cy - (r - 3) * math.sin(a)), fl(cx + (r - 8) * math.cos(a)), fl(cy - (r - 8) * math.sin(a)), { line_width = 1 })
  end
  frac = math.max(0, math.min(1, frac))
  local a = math.rad(200 - 220 * frac)
  gg:line(cx, cy, fl(cx + (r - 6) * math.cos(a)), fl(cy - (r - 6) * math.sin(a)), { line_width = 2 })
  gg:circle(cx, cy, 3, { fill = true })
end

function C.scope(gg, cx, cy, r, seed, t)
  gg:circle(cx, cy, r, { line_width = 3 })
  gg:circle(cx, cy, r * 2 // 3, { line_width = 1 }); gg:circle(cx, cy, r // 3, { line_width = 1 })
  local d = fl(r * 0.707)
  gg:line(cx - d, cy + d, cx + d, cy - d, { line_width = 1 }); gg:line(cx - d, cy - d, cx + d, cy + d, { line_width = 1 })
  local g = G.stream(seed or 1, 6200 + (t or 0))
  for _i = 1, 4 do
    local a = math.rad(g.int(360)); local rr = 8 + g.int(r - 16)
    gg:circle(fl(cx + rr * math.cos(a)), fl(cy - rr * math.sin(a)), 2 + g.int(3), { fill = true })
  end
  local sw = math.rad(30 + g.int(60))
  gg:line(cx, cy, fl(cx + (r - 4) * math.cos(sw)), fl(cy - (r - 4) * math.sin(sw)), { line_width = 2 })
  gg:circle(cx, cy, 4, WHITE); gg:circle(cx, cy, 4, { line_width = 2 })
end

function C.stars(gg, x, y, w, h, n, seed, white)
  local g = G.stream(seed or 1, 6300)
  for _i = 1, n do gg:rect(x + 6 + g.int(math.max(1, w - 12)), y + 6 + g.int(math.max(1, h - 12)), 2, 2, white and { fill = true, color = 0 } or { fill = true }) end
end

------------------------------------------------------------------ keys

-- A key. o.hatch puts angled hatching behind a label plate, o.lit draws a second inner border,
-- o.on == false draws it dim. Style depends on the ship.
function C.key(gg, sh, x, y, w, h, label, on, o)
  o = o or {}
  local dim = on == false
  local lw = dim and 1 or (o.lit and 4 or (sh == 2 and 2 or 3))
  if sh == 3 then
    local c = math.min(12, h // 3)
    gg:polygon({ x, y, x + w - c, y, x + w, y + c, x + w, y + h, x, y + h }, { line_width = lw })
  else
    gg:rect(x, y, w, h, { line_width = lw })
  end
  local big = o.big or (h >= 70 and w >= 120)
  local fname = o.f or (big and 'large' or ((w >= 100 and h >= 40) and 'medium' or 'small'))
  local s = tostring(label)
  if dim and w >= 150 then s = '(' .. s .. ')' end
  local f = kit.font(fname)
  while #s > 1 and kit.width(f, s) > w - 12 do
    if fname == 'large' then fname = 'medium' elseif fname == 'medium' then fname = 'small' else s = kit.drop_last(s) end
    f = kit.font(fname)
  end
  local tw, lh = kit.width(f, s), kit.line_h(fname)
  local tx, ty = x + (w - tw) // 2, y + (h - lh) // 2
  if o.hatch and not dim then
    C.hatch(gg, x + 3, y + 3, w - 6, h - 6, 9, 1)
    gg:rect(tx - 6, ty - 1, tw + 12, lh + 2, WHITE)
    gg:rect(tx - 6, ty - 1, tw + 12, lh + 2, { line_width = 1 })
  end
  gg:text(tx, ty, s, { font = f })
  if dim then return end
  if o.lit then
    gg:rect(x + 6, y + 6, w - 12, h - 12, { line_width = 2 })
  elseif sh == 1 and h >= 50 and w >= 100 and not o.hatch then
    gg:rect(x + 4, y + 4, w - 8, h - 8, { line_width = 1 })
  elseif sh == 2 and h >= 36 then
    gg:rect(x + 3, y + h - 7, w - 6, 4, { fill = true })
  end
  if w >= 100 and h >= 50 then A.bolts(gg, x, y, w, h, 7, 2) end
end

------------------------------------------------------------------ chrome and frames

-- outer console frame, chamfered differently per ship
function C.chrome(gg, sh)
  local a, b = 2, 2
  local x1, y1 = W - 2, H - 2
  local CHM = { { 10, 16 }, { 10, 0 }, { 0, 26 }, { 10, 10 }, { 0, 18 }, { 10, 30 } }
  local t, bt = CHM[sh][1], CHM[sh][2]
  gg:polygon({ a + t, b, x1 - t, b, x1, b + t, x1, y1 - bt, x1 - bt, y1, a + bt, y1, a, y1 - bt, a, b + t }, { line_width = 3 })
end

local function cut(gg, x, y, w, h, which, c)
  local p
  if which == 'tl' then p = { x, y, x + c, y, x, y + c }; gg:polygon(p, WHITE); gg:line(x + c, y, x, y + c, { line_width = 4 })
  elseif which == 'tr' then p = { x + w, y, x + w - c, y, x + w, y + c }; gg:polygon(p, WHITE); gg:line(x + w - c, y, x + w, y + c, { line_width = 4 })
  elseif which == 'bl' then p = { x, y + h, x, y + h - c, x + c, y + h }; gg:polygon(p, WHITE); gg:line(x, y + h - c, x + c, y + h, { line_width = 4 })
  else p = { x + w, y + h, x + w, y + h - c, x + w - c, y + h }; gg:polygon(p, WHITE); gg:line(x + w, y + h - c, x + w - c, y + h, { line_width = 4 }) end
end
local function pillar(gg, px, y, h)
  gg:rect(px - 7, y, 14, h, WHITE)
  gg:rect(px - 7, y, 14, h, { line_width = 3 })
  C.hatch(gg, px - 7, y, 14, h, 8, 1)
end

-- cut the corners of a picture window, so it matches the canopy of the ship
function C.window(gg, sh, x, y, w, h)
  if sh == 1 then cut(gg, x, y, w, h, 'bl', 28); cut(gg, x, y, w, h, 'br', 28)
  elseif sh == 2 then cut(gg, x, y, w, h, 'tl', 56); cut(gg, x, y, w, h, 'tr', 56); gg:line(x + 56, y, x + w - 56, y, { line_width = 4 })
  elseif sh == 3 then pillar(gg, x + w // 2, y, h)
  elseif sh == 4 then for _k, wc in ipairs({ 'tl', 'tr', 'bl', 'br' }) do cut(gg, x, y, w, h, wc, 24) end
  elseif sh == 5 then cut(gg, x, y, w, h, 'tl', 50); cut(gg, x, y, w, h, 'br', 60)
  else pillar(gg, x + w * 3 // 10, y, h); cut(gg, x, y, w, h, 'tl', 20); cut(gg, x, y, w, h, 'tr', 20) end
end

------------------------------------------------------------------ indicator strip

-- the indicator strip: six cells, each a word on top and an instrument below.
-- every ship draws the same readings with its own instruments and frames.

local function clamp01(v) return math.max(0, math.min(1, v or 0)) end
local GH = 21 -- instrument height inside a row

-- fuel and hull instruments; each draws inside x, y, w and GH high
local function g_dial(gg, x, y, w, i)
  local r = math.min(w // 2, GH) - 1
  local cx, cy = x + w // 2, y + GH
  local pts = {}
  for a = 0, 10 do local t = math.pi * a / 10; pts[#pts + 1] = fl(cx - r * math.cos(t)); pts[#pts + 1] = fl(cy - r * math.sin(t)) end
  gg:polyline(pts, { line_width = 2 })
  gg:line(cx - r, cy, cx + r, cy, { line_width = 2 })
  for a = 1, 3 do local t = math.pi * a / 4; gg:line(fl(cx - r * math.cos(t)), fl(cy - r * math.sin(t)), fl(cx - (r - 5) * math.cos(t)), fl(cy - (r - 5) * math.sin(t)), { line_width = 1 }) end
  local t = math.pi * clamp01(i.frac)
  gg:line(cx, cy, fl(cx - (r - 3) * math.cos(t)), fl(cy - (r - 3) * math.sin(t)), { line_width = 3 })
  gg:circle(cx, cy - 1, 3, { fill = true })
end
local function g_signal(gg, x, y, w, i)
  local n = 6
  local bw = math.max(4, w // n)
  local on = math.ceil(n * clamp01(i.frac))
  for k = 1, n do
    local h = 5 + (k - 1) * (GH - 6) // (n - 1)
    local bx = x + (k - 1) * bw
    gg:rect(bx, y + GH - h, bw - 2, h, k <= on and { fill = true } or { line_width = 1 })
  end
end
local function g_tank(gg, x, y, w, i)
  local ty, h = y + 4, GH - 6
  local c = h // 2
  gg:polygon({ x + c, ty, x + w - c, ty, x + w, ty + c, x + w - c, ty + h, x + c, ty + h, x, ty + c }, { line_width = 2 })
  local inner = w - 2 * c
  local fw = fl(inner * clamp01(i.frac))
  if fw > 0 then gg:rect(x + c, ty + 3, fw, h - 5, { fill = true }) end
  if fw < inner - 3 then C.hatch(gg, x + c + fw + 1, ty + 3, inner - fw - 1, h - 5, 5, 1) end
end
local function g_tube(gg, x, y, w, i)
  local cy = y + GH // 2 + 1
  gg:circle(x + 7, cy, 7, { fill = true })
  gg:rect(x + 12, cy - 4, w - 12, 9, { line_width = 2 })
  local fw = fl((w - 16) * clamp01(i.frac))
  if fw > 0 then gg:rect(x + 12, cy - 2, fw + 2, 5, { fill = true }) end
  for k = 1, 3 do local tx = x + 12 + (w - 12) * k // 4; gg:line(tx, cy - 8, tx, cy - 4, { line_width = 1 }) end
end
local function g_plates(gg, x, y, w, i)
  local mx = math.max(1, i.max or 10)
  local pw = math.max(4, w // mx)
  local n = fl(mx * clamp01(i.frac))
  for k = 0, mx - 1 do
    local px = x + k * pw
    if px + pw > x + w + 2 then break end
    local pts = { px, y + GH - 1, px + pw - 4, y + GH - 1, px + pw - 1, y + 5, px + 3, y + 5 }
    gg:polygon(pts, k < n and { fill = true } or { line_width = 1 })
  end
end

-- credits
local function odo_digits(v) return math.max(4, #v) end
local function g_odo(gg, x, y, w, i)
  local v = i.val
  local n = odo_digits(v)
  local dw = 13
  local pad = string.rep('0', n - #v) .. v
  gg:rect(x - 1, y - 1, n * dw + 2, GH + 2, { line_width = 2 })
  for k = 1, n do
    local dx = x + (k - 1) * dw
    if k > 1 then gg:line(dx, y, dx, y + GH, { line_width = 1 }) end
    TC(gg, dx + dw // 2, y, pad:sub(k, k))
  end
end
local function g_coins(gg, x, y, w, i)
  local cx = x + w // 2 - 8
  for k = 0, 2 do
    local cy = y + GH - 6 - k * 5
    gg:rect(cx, cy, 16, 5, { fill = true, color = 0 }); gg:rect(cx, cy, 16, 5, { line_width = 2 })
  end
end

-- hold: a crate that fills from the bottom
local function g_crates(gg, x, y, w, i)
  local s = GH - 3
  local cx, cy = x + (w - s) // 2, y + 2
  local fh = fl((s - 3) * clamp01(i.frac))
  if fh > 0 then gg:rect(cx + 2, cy + s - 1 - fh, s - 3, fh, { fill = true }) end
  gg:rect(cx, cy, s, s, { line_width = 2 })
  gg:line(cx, cy + s, cx + s, cy, { line_width = 2 })
end

-- day: this week as seven boxes, or the season as a ruler
local function g_week(gg, x, y, w, i)
  local d = i.day
  local s0 = ((d - 1) // 7) * 7 + 1
  local bw = math.max(5, (w - 10) // 7)
  local by = y + 4
  for k = 0, 6 do
    local dd, bx = s0 + k, x + k * bw
    gg:rect(bx, by, bw - 1, GH - 7, { line_width = dd == d and 3 or 1 })
    if dd < d then gg:line(bx + 1, by + GH - 9, bx + bw - 3, by + 1, { line_width = 1 }) end
  end
  local cx = x + 7 * bw + 5
  gg:circle(cx, by + (GH - 7) // 2, 4, { line_width = 2 })
end
local function g_ruler(gg, x, y, w, i)
  local ly = y + GH - 3
  gg:line(x, ly, x + w, ly, { line_width = 1 })
  for k = 0, i.days, 7 do local tx = x + w * k // i.days; gg:line(tx, ly, tx, ly - 5, { line_width = 1 }) end
  local px = x + w * math.min(i.day, i.days) // i.days
  gg:line(x, ly, px, ly, { line_width = 4 })
  gg:polygon({ px, ly - 3, px - 5, ly - 11, px + 5, ly - 11 }, { fill = true })
end

-- morale
local function g_lamps(gg, x, y, w, i)
  local sp = math.min(13, w // 5)
  local x0 = x + (w - 5 * sp) // 2
  for k = 1, 5 do
    local cx, cy = x0 + (k - 1) * sp + sp // 2, y + GH // 2 + 1
    gg:circle(cx, cy, 5, { line_width = 2 })
    if k <= i.m then gg:circle(cx, cy, 3, { fill = true }) end
  end
end

local GAUGES = { dial = { g_dial, 44 }, signal = { g_signal, 42 }, tank = { g_tank, 56 }, tube = { g_tube, 54 }, plates = { g_plates, 54 },
  odo = { g_odo, 0 }, coins = { g_coins, 0 }, crates = { g_crates, 0 }, week = { g_week, 70 }, ruler = { g_ruler, 56 }, lamps = { g_lamps, 58 } }

-- frames around a cell
local function f_cell(gg, kind, x, y, w, h, warn)
  local lw = warn and 3 or 2
  if kind == 'bolt' then
    gg:rect(x, y, w, h, { line_width = lw })
    gg:circle(x + 4, y + 4, 1, { fill = true }); gg:circle(x + w - 5, y + 4, 1, { fill = true })
  elseif kind == 'tab' then
    gg:polygon({ x, y, x + w - 9, y, x + w, y + 9, x + w, y + h, x, y + h }, { line_width = lw })
  elseif kind == 'bracket' then
    local c = 8
    gg:polyline({ x, y + c, x, y, x + c, y }, { line_width = lw }); gg:polyline({ x + w - c, y, x + w, y, x + w, y + c }, { line_width = lw })
    gg:polyline({ x, y + h - c, x, y + h, x + c, y + h }, { line_width = lw }); gg:polyline({ x + w - c, y + h, x + w, y + h, x + w, y + h - c }, { line_width = lw })
  elseif kind == 'plate' then
    gg:rect(x, y, w, h, { line_width = lw })
    C.hatch(gg, x + 2, y + 2, 5, h - 4, 5, 1)
  elseif warn then
    gg:rect(x + 2, y + 2, w - 4, h - 4, { line_width = 2 })
  end
end

-- each ship: the order of the readings, the instrument for each, and its frame
-- readings: 1 day, 2 credits, 3 fuel, 4 hull, 5 hold, 6 morale
C.STRIP = {
  { frame = 'bolt', cells = { { 3, 'dial' }, { 4, 'dial' }, { 2, 'odo' }, { 5, 'crates' }, { 1, 'week' }, { 6, 'lamps' } } },
  { frame = 'panel', cells = { { 3, 'signal' }, { 4, 'plates' }, { 2, 'coins' }, { 5, 'crates' }, { 1, 'ruler' }, { 6, 'lamps' } } },
  { frame = 'tab', cells = { { 1, 'week' }, { 2, 'odo' }, { 3, 'tank' }, { 4, 'plates' }, { 5, 'crates' }, { 6, 'lamps' } } },
  { frame = 'deck', cells = { { 2, 'coins' }, { 5, 'crates' }, { 3, 'tank' }, { 4, 'plates' }, { 1, 'ruler' }, { 6, 'lamps' } } },
  { frame = 'bracket', cells = { { 3, 'tube' }, { 4, 'tube' }, { 5, 'crates' }, { 2, 'odo' }, { 1, 'ruler' }, { 6, 'lamps' } } },
  { frame = 'plate', cells = { { 3, 'dial' }, { 2, 'coins' }, { 1, 'week' }, { 5, 'crates' }, { 6, 'lamps' }, { 4, 'dial' } } },
}

-- two rows of three cells: a word, an instrument, a number
local GMIN = { dial = 34, signal = 30, tank = 40, tube = 40, plates = 40, odo = 0, coins = 18, crates = 20, week = 44, ruler = 36, lamps = 58 }
local function val_of(k, kind, i)
  if k == 6 or kind == 'odo' then return '' end
  return i.val
end
local function need(k, kind, i)
  local v = val_of(k, kind, i)
  local g = kind == 'odo' and (odo_digits(i.val) * 13 + 2) or GMIN[kind]
  return TW(i.lab) + 6 + g + (v ~= '' and (6 + TW(v)) or 0)
end

local function strip(gg, S, it, bar, sh)
  local st = C.STRIP[sh]
  local X0, X1 = 8, W - 8
  local ROWS = { 5, 32 }
  local RH = 26
  if st.frame == 'panel' or st.frame == 'deck' then
    gg:rect(X0, ROWS[1], X1 - X0, 2 * RH + 1, { line_width = 2 })
    if st.frame == 'deck' then gg:rect(X0 + 3, ROWS[1] + 3, X1 - X0 - 6, 2 * RH - 5, { line_width = 1 }) end
    gg:line(X0, ROWS[2], X1, ROWS[2], { line_width = 1 })
  end
  for r = 1, 2 do
    local y = ROWS[r]
    local cs, tot = {}, 0
    for n = 1, 3 do
      local c = st.cells[(r - 1) * 3 + n]
      local nd = need(c[1], c[2], it[c[1]]) + 12
      cs[n] = { k = c[1], kind = c[2], w = nd }
      tot = tot + nd
    end
    local sep = (st.frame == 'panel' or st.frame == 'deck') and 0 or 4
    local extra = math.max(0, X1 - X0 - tot - 2 * sep)
    local x = X0
    for n, c in ipairs(cs) do
      local i = it[c.k]
      local w = (n == 3) and (X1 - x) or (c.w + extra // 3)
      local fw = (n == 3) and w or (w - sep)
      if st.frame == 'panel' or st.frame == 'deck' then
        if n > 1 then
          if st.frame == 'deck' then for yy = y + 4, y + RH - 6, 6 do gg:line(x, yy, x, yy + 3, { line_width = 1 }) end
          else gg:line(x, y, x, y + RH, { line_width = 1 }) end
        end
        if i.warn then gg:rect(x + 3, y + 3, fw - 6, RH - 5, { line_width = 2 }) end
      else
        f_cell(gg, st.frame, x, y, fw, RH - (r == 1 and 1 or 0), i.warn)
      end
      local px = x + 6 + (st.frame == 'plate' and 6 or 0)
      T(gg, px, y + 2, i.lab)
      local v = val_of(c.k, c.kind, i)
      local vx = x + fw - 6 - TW(v)
      if v ~= '' then T(gg, vx, y + 2, v) end
      local gx = px + TW(i.lab) + 6
      local gw = (v ~= '' and (vx - 6) or (x + fw - 6)) - gx
      if c.kind == 'odo' then gw = math.min(gw, odo_digits(i.val) * 13 + 2) end
      GAUGES[c.kind][1](gg, gx, y + 2, gw, i)
      bar[c.k] = { x, fw, y, RH }
      x = x + w
    end
  end
end

-- draws the indicator strip, the title row and the rule. Fills S.bar with hit boxes {x, w, y, h}.
function C.hud(gg, S, R, title, sub, menu)
  local sh = C.pick(S.seed)
  local fm, hm = R.fuel_max(S), R.hull_max(S)
  local it = {
    { lab = 'Day', val = S.day .. '/' .. R.DAYS, frac = S.day / R.DAYS, day = S.day, days = R.DAYS },
    { lab = 'Credits', val = tostring(S.cr), frac = math.min(1, S.cr / 1500), warn = S.owed > 0 },
    { lab = 'Fuel', val = tostring(S.fuel), frac = S.fuel / math.max(1, fm), warn = S.fuel * 4 < fm },
    { lab = 'Hull', val = tostring(S.hull), frac = S.hull / math.max(1, hm), warn = S.hull * 3 <= hm, max = hm },
    { lab = 'Hold', val = R.hold_used(S) .. '/' .. R.hold_cap(S), frac = R.hold_used(S) / math.max(1, R.hold_cap(S)) },
    { lab = 'Morale', val = '', m = S.morale or 3 },
  }
  local bar = {}
  strip(gg, S, it, bar, sh)
  S.bar = bar
  -- title row and rule
  if title then T(gg, 12, 62, title, 'small') end
  if title and sub then
    local left = 12 + TW(title) + 16
    local right = menu and (menu[1] - 8) or (W - 12)
    local room = right - left
    local s = tostring(sub)
    while #s > 1 and TW(s) > room do s = kit.drop_last(s) end
    if #s > 1 then T(gg, right - TW(s), 62, s, 'small') end
  end
  local ry = title and 86 or 66
  gg:line(0, ry, W, ry, { line_width = 2 })
  gg:line(0, ry + 4, W, ry + 4, { line_width = 1 })
  gg:polygon({ W // 2 - 8, ry + 2, W // 2, ry - 4, W // 2 + 8, ry + 2, W // 2, ry + 8 }, { fill = true })
end

------------------------------------------------------------------ layouts

C.PORT = {
  { market = { 12, 556, 200, 80 }, dock = { 220, 556, 248, 46 }, cantina = { 220, 608, 122, 44 }, crew = { 348, 608, 120, 44 },
    ship = { 12, 644, 84, 56 }, fly = { 104, 658, 364, 92 }, menu = { 12, 706, 84, 44 }, pay = { 268, 756, 200, 34 } },
  { market = { 12, 556, 156, 50 }, dock = { 12, 612, 156, 40 }, fly = { 12, 658, 156, 80 }, cantina = { 12, 744, 156, 40 },
    crew = { 176, 556, 140, 50 }, ship = { 324, 556, 144, 50 }, menu = { 324, 610, 144, 34 }, pay = { 176, 610, 140, 34 } },
  { market = { 12, 556, 290, 50 }, dock = { 12, 612, 142, 44 }, cantina = { 160, 612, 142, 44 }, crew = { 12, 662, 142, 44 },
    ship = { 160, 662, 142, 44 }, fly = { 316, 556, 152, 150 }, menu = { 316, 748, 152, 36 }, pay = { 12, 712, 290, 40 } },
  { market = { 12, 556, 180, 56 }, dock = { 200, 556, 130, 56 }, cantina = { 338, 556, 130, 56 }, crew = { 12, 620, 130, 56 },
    ship = { 150, 620, 130, 56 }, fly = { 288, 620, 180, 56 }, menu = { 344, 740, 124, 46 }, pay = { 344, 686, 124, 46 } },
  { fly = { 12, 556, 230, 110 }, market = { 250, 556, 218, 52 }, dock = { 250, 614, 106, 52 }, cantina = { 362, 614, 106, 52 },
    crew = { 12, 674, 110, 44 }, ship = { 130, 674, 112, 44 }, menu = { 250, 674, 106, 40 }, pay = { 362, 674, 106, 40 } },
  { dock = { 12, 556, 100, 44 }, crew = { 118, 556, 100, 44 }, ship = { 224, 556, 100, 44 }, cantina = { 330, 556, 138, 44 },
    market = { 12, 606, 200, 84 }, fly = { 220, 606, 248, 84 }, menu = { 330, 750, 138, 36 }, pay = { 330, 704, 138, 40 } },
}
C.DOCK = {
  { f10 = { 12, 290, 224, 70 }, fill = { 244, 290, 224, 70 }, r1 = { 12, 370, 224, 70 }, rall = { 244, 370, 224, 70 } },
  { f10 = { 12, 290, 150, 70 }, fill = { 170, 290, 298, 70 }, r1 = { 12, 370, 298, 70 }, rall = { 318, 370, 150, 70 } },
  { f10 = { 12, 290, 296, 70 }, fill = { 316, 290, 152, 70 }, r1 = { 12, 370, 152, 70 }, rall = { 172, 370, 296, 70 } },
  { f10 = { 12, 290, 96, 70 }, fill = { 114, 290, 118, 70 }, r1 = { 238, 290, 100, 70 }, rall = { 344, 290, 124, 70 } },
  { f10 = { 12, 290, 148, 70 }, fill = { 12, 370, 148, 70 }, r1 = { 320, 290, 148, 70 }, rall = { 320, 370, 148, 70 } },
  { f10 = { 12, 290, 200, 70 }, fill = { 220, 290, 248, 70 }, r1 = { 12, 370, 248, 70 }, rall = { 268, 370, 200, 70 } },
}
C.MKT = {
  { lx = 12, lw = 456, buy = { { 12, 566, 148, 56 }, { 166, 566, 148, 56 }, { 320, 566, 148, 56 } },
    sell = { { 12, 630, 148, 56 }, { 166, 630, 148, 56 }, { 320, 630, 148, 56 } }, back = { 358, 698, 110, 56 }, hag = { 12, 698, 336, 56 } },
  { lx = 12, lw = 340, buy = { { 360, 128, 108, 50 }, { 360, 184, 108, 50 }, { 360, 240, 108, 50 } },
    sell = { { 360, 304, 108, 50 }, { 360, 360, 108, 50 }, { 360, 416, 108, 50 } }, back = { 358, 698, 110, 56 }, hag = { 12, 698, 336, 56 }, panel = { 12, 566, 456, 124 } },
  { lx = 124, lw = 344, buy = { { 12, 128, 104, 50 }, { 12, 184, 104, 50 }, { 12, 240, 104, 50 } },
    sell = { { 12, 304, 104, 50 }, { 12, 360, 104, 50 }, { 12, 416, 104, 50 } }, back = { 364, 698, 104, 56 }, hag = { 12, 698, 342, 56 }, panel = { 12, 566, 456, 124 } },
  { lx = 12, lw = 456, buy = { { 12, 566, 120, 56 }, { 138, 566, 170, 56 }, { 314, 566, 154, 56 } },
    sell = { { 12, 630, 154, 56 }, { 172, 630, 170, 56 }, { 348, 630, 120, 56 } }, back = { 318, 698, 150, 56 }, hag = { 12, 698, 296, 56 } },
  { lx = 12, lw = 340, sell = { { 360, 128, 108, 50 }, { 360, 184, 108, 50 }, { 360, 240, 108, 50 } },
    buy = { { 360, 304, 108, 50 }, { 360, 360, 108, 50 }, { 360, 416, 108, 50 } }, back = { 358, 698, 110, 56 }, hag = { 12, 698, 336, 56 }, panel = { 12, 566, 456, 124 } },
  { lx = 124, lw = 344, sell = { { 12, 128, 104, 50 }, { 12, 184, 104, 50 }, { 12, 240, 104, 50 } },
    buy = { { 12, 304, 104, 50 }, { 12, 360, 104, 50 }, { 12, 416, 104, 50 } }, back = { 358, 698, 110, 56 }, hag = { 12, 698, 336, 56 }, panel = { 12, 566, 456, 124 } },
}
C.HOME = {
  { new = { 12, 330, 290, 100 }, cont = { 310, 330, 158, 100 } },
  { new = { 12, 330, 170, 130 }, cont = { 12, 466, 170, 70 } },
  { new = { 298, 330, 170, 130 }, cont = { 298, 466, 170, 70 } },
  { new = { 12, 330, 456, 90 }, cont = { 12, 426, 456, 56 } },
  { new = { 12, 330, 180, 150 }, cont = { 200, 330, 268, 150 } },
  { new = { 150, 330, 318, 110 }, cont = { 12, 330, 130, 110 } },
}
-- bottom bars: proportions differ by cockpit, order never does. Main action on the left, Back on the right.
local function pair(mw) return { main = { 12, 730, mw, 54 }, back = { 12 + mw + 10, 730, 456 - mw - 10, 54 } } end
local function triple(mw, aw)
  local bw = 456 - mw - aw - 20
  return { main = { 12, 730, mw, 54 }, aux = { 12 + mw + 10, 730, aw, 54 }, back = { 468 - bw, 730, bw, 54 } }
end
C.BARS = {
  pair = { pair(336), pair(336), pair(298), pair(300), pair(358), pair(248) },
  triple = { triple(190, 136), triple(190, 136), triple(190, 126), triple(200, 120), triple(210, 116), triple(230, 102) },
  single = { { main = { 12, 730, 456, 54 } }, { main = { 12, 730, 456, 54 } }, { main = { 12, 730, 456, 54 } },
             { main = { 12, 730, 456, 54 } }, { main = { 12, 730, 456, 54 } }, { main = { 12, 730, 456, 54 } } },
}
function C.bar(sh, kind) return C.BARS[kind][sh] end
function C.hit(x, y, r) return x >= r[1] and x < r[1] + r[3] and y >= r[2] and y < r[2] + r[4] end

------------------------------------------------------------------ decoration

-- console decoration for the port screen, in the free space around the keys
function C.port_decor(gg, sh, S)
  if sh == 1 then
    for i = 0, 3 do C.toggle(gg, 112 + i * 30, 758, i % 2 == 0) end
    C.lamp(gg, 248, 772, S.owed > 0)
  elseif sh == 2 then
    C.scope(gg, 322, 706, 56, S.seed, S.day)
    for i = 0, 2 do C.lamp(gg, 430, 650 + i * 24, i == 0 and S.owed > 0 or i == 2) end
    C.toggle(gg, 412, 738, true); C.toggle(gg, 440, 738, false)
    C.vents(gg, 178, 660, 60, 3, 12)
  elseif sh == 3 then
    C.lamp(gg, 220, 772, S.owed > 0); C.lamp(gg, 250, 772, true); C.lamp(gg, 280, 772, false)
    C.vents(gg, 12, 762, 150, 2, 12); C.vents(gg, 316, 722, 150, 1, 12)
  elseif sh == 4 then
    C.scope(gg, 80, 742, 46, S.seed, S.day)
    for i = 0, 4 do C.toggle(gg, 150 + i * 34, 700, i % 2 == 1) end
    C.vents(gg, 150, 748, 170, 3, 12)
  elseif sh == 5 then
    C.scope(gg, 396, 754, 36, S.seed, S.day)
    for i = 0, 4 do C.toggle(gg, 14 + i * 34, 730, i ~= 3) end
    C.vents(gg, 14, 770, 220, 2, 10)
    C.lamp(gg, 290, 740, S.owed > 0); C.lamp(gg, 316, 740, true)
  else
    C.scope(gg, 70, 746, 42, S.seed, S.day)
    for i = 0, 5 do C.toggle(gg, 130 + i * 32, 704, i % 3 ~= 0) end
    C.vents(gg, 130, 748, 180, 3, 12)
  end
end

-- instrument panel in the free band of the market on the side-key ships
function C.market_panel(gg, sh, S, r)
  local x, y, w, h = R4(r)
  gg:rect(x, y, w, h, { line_width = 2 }); A.bolts(gg, x, y, w, h, 7, 2)
  if sh == 2 or sh == 5 then
    C.scope(gg, x + 70, y + 62, 50, S.seed, S.loc)
    for i = 0, 3 do C.toggle(gg, x + 160 + i * 30, y + 20, i % 2 == 0) end
    C.vents(gg, x + 160, y + 70, 150, 3, 12)
    C.lamp(gg, x + 360, y + 30, S.owed > 0); C.lamp(gg, x + 390, y + 30, true); C.lamp(gg, x + 420, y + 30, false)
    C.hatch(gg, x + 330, y + 66, 110, 44, 9, 1)
  else
    C.hatch(gg, x + 14, y + 14, 130, 96, 10, 1)
    gg:rect(x + 14, y + 14, 130, 96, { line_width = 1 })
    for i = 0, 4 do C.toggle(gg, x + 170 + i * 34, y + 20, i ~= 1) end
    C.vents(gg, x + 170, y + 66, 170, 3, 12)
    C.scope(gg, x + 392, y + 62, 46, S.seed, S.loc)
  end
end

function C.dock_decor(gg, sh, S)
  if sh == 4 then
    C.vents(gg, 12, 376, 220, 4, 12)
    for i = 0, 3 do C.toggle(gg, 270 + i * 40, 380, i % 2 == 0) end
    C.lamp(gg, 440, 396, S.owed > 0); C.lamp(gg, 440, 424, true)
  elseif sh == 5 then
    C.scope(gg, 240, 365, 58, S.seed, S.loc)
  end
  if sh == 1 then return end
  gg:rect(12, 534, 456, 176, { line_width = 2 })
  A.bolts(gg, 12, 534, 456, 176, 7, 2)
  if sh % 2 == 0 then
    C.scope(gg, 110, 622, 66, S.seed, S.loc)
    for i = 0, 5 do C.toggle(gg, 220 + i * 34, 552, i % 2 == 0) end
    C.vents(gg, 220, 606, 220, 4, 12)
  else
    C.scope(gg, 370, 622, 66, S.seed, S.loc)
    for i = 0, 5 do C.toggle(gg, 40 + i * 34, 552, i % 3 ~= 1) end
    C.vents(gg, 40, 606, 220, 4, 12)
  end
end

------------------------------------------------------------------ main menu

local function win(gg, p) gg:polygon(p, { fill = true }); gg:polygon(p, { line_width = 4 }) end

function C.home_scene(gg, sh, S, shape, have)
  local ys, yh = 14, 280
  if sh == 1 then
    win(gg, { 14, ys, 466, ys, 448, ys + yh, 32, ys + yh })
    gg:polygon({ 24, ys + 8, 456, ys + 8, 440, ys + yh - 8, 40, ys + yh - 8 }, { line_width = 1 })
  elseif sh == 2 then
    local pts = {}
    for k = 0, 12 do
      local a = math.rad(180 - 180 * k / 12)
      pts[#pts + 1] = fl(240 + 228 * math.cos(a)); pts[#pts + 1] = fl(ys + 120 - 112 * math.sin(a))
    end
    pts[#pts + 1] = 468; pts[#pts + 1] = ys + yh; pts[#pts + 1] = 12; pts[#pts + 1] = ys + yh
    win(gg, pts)
  elseif sh == 4 then
    win(gg, { 40, ys, 440, ys, 468, ys + 40, 468, ys + yh - 40, 440, ys + yh, 40, ys + yh, 12, ys + yh - 40, 12, ys + 40 })
  elseif sh == 5 then
    win(gg, { 70, ys, 410, ys, 468, ys + yh, 12, ys + yh })
    gg:polygon({ 80, ys + 8, 400, ys + 8, 452, ys + yh - 8, 28, ys + yh - 8 }, { line_width = 1 })
  elseif sh == 6 then
    win(gg, { 12, ys + 36, 90, ys, 390, ys, 468, ys + 36, 468, ys + yh, 12, ys + yh })
    pillar(gg, 150, ys + 8, yh - 8)
  else
    win(gg, { 12, ys, 228, ys, 218, ys + yh, 22, ys + yh })
    win(gg, { 252, ys, 468, ys, 458, ys + yh, 262, ys + yh })
    C.hatch(gg, 226, ys, 28, yh, 9, 1)
  end
  C.stars(gg, 40, ys + 10, 400, 150, 30, S.seed, true)
  if shape then A.ship_fit(gg, 70, ys + 30, 340, 140, shape, have or { [S.starter or 1] = true }) end
  gg:rect(60, ys + 196, 360, 62, WHITE)
  gg:rect(60, ys + 196, 360, 62, { line_width = 3 })
  gg:rect(66, ys + 202, 348, 50, { line_width = 1 })
  TC(gg, 240, ys + 204, 'Rim Runner', 'large')
  TC(gg, 240, ys + 232, 'A frontier trading game', 'small')
end

function C.home_decor(gg, sh, S)
  if sh == 1 then
    for i = 0, 5 do C.toggle(gg, 24 + i * 32, 700, i % 2 == 1) end
    C.dial(gg, 300, 728, 36, 0.7); C.dial(gg, 390, 728, 36, 0.4)
    C.lamp(gg, 22, 770, true); C.lamp(gg, 52, 770, false); C.lamp(gg, 82, 770, true)
    C.vents(gg, 120, 756, 120, 3, 10)
    gg:rect(12, 586, 456, 90, { line_width = 2 }); A.bolts(gg, 12, 586, 456, 90, 7, 2); C.hatch(gg, 16, 590, 448, 82, 12, 1)
  elseif sh == 2 then
    C.scope(gg, 340, 430, 110, S.seed, 1)
    C.vents(gg, 194, 340, 50, 3, 14)
    for i = 0, 5 do C.toggle(gg, 200 + i * 40, 640, i % 2 == 0) end
    C.lamp(gg, 24, 760, true); C.lamp(gg, 54, 760, false)
  elseif sh == 3 then
    C.scope(gg, 140, 430, 110, S.seed, 2)
    C.vents(gg, 250, 340, 40, 3, 14)
    for i = 0, 5 do C.toggle(gg, 24 + i * 40, 640, i % 3 == 0) end
    C.lamp(gg, 440, 760, true); C.lamp(gg, 410, 760, false)
  elseif sh == 4 then
    C.scope(gg, 110, 690, 80, S.seed, 3)
    for i = 0, 5 do C.toggle(gg, 240 + i * 36, 640, i % 2 == 0) end
    C.vents(gg, 240, 700, 220, 4, 12)
    C.lamp(gg, 24, 780, true)
  elseif sh == 5 then
    C.dial(gg, 100, 690, 60, 0.6); C.dial(gg, 250, 690, 60, 0.3)
    for i = 0, 3 do C.toggle(gg, 350 + i * 30, 650, i % 2 == 1) end
    C.vents(gg, 350, 700, 110, 4, 12)
  else
    gg:rect(12, 630, 200, 130, { line_width = 2 }); A.bolts(gg, 12, 630, 200, 130, 7, 2); C.hatch(gg, 16, 634, 192, 122, 11, 1)
    C.scope(gg, 340, 690, 70, S.seed, 4)
    C.lamp(gg, 230, 780, true); C.lamp(gg, 260, 780, false)
  end
end

------------------------------------------------------------------ readouts

-- a monitor panel for text: double border, corner screws
function C.readout(gg, x, y, w, h)
  gg:rect(x, y, w, h, { line_width = 3 })
  gg:rect(x + 5, y + 5, w - 10, h - 10, { line_width = 1 })
  A.bolt(gg, x + 11, y + 11, 2); A.bolt(gg, x + w - 11, y + 11, 2)
  A.bolt(gg, x + 11, y + h - 11, 2); A.bolt(gg, x + w - 11, y + h - 11, 2)
end

-- nameplate for screens that have no indicator strip
function C.plate(gg, title, sub)
  gg:polygon({ 20, 8, 460, 8, 472, 20, 472, 76, 8, 76, 8, 20 }, { line_width = 3 })
  gg:polygon({ 22, 13, 458, 13, 467, 22, 467, 71, 13, 71, 13, 22 }, { line_width = 1 })
  T(gg, 24, 16, kit.short(title, 24), 'large')
  if sub then T(gg, 24, 50, kit.short(sub, 44), 'small') end
  gg:line(0, 86, W, 86, { line_width = 2 })
  gg:line(0, 90, W, 90, { line_width = 1 })
  gg:polygon({ W // 2 - 8, 88, W // 2, 82, W // 2 + 8, 88, W // 2, 94 }, { fill = true })
end

-- the story monitor: heavy bezel, inner screen, title bar and a status footer
function C.story_frame(gg, title, page, pages)
  gg:rect(8, 8, W - 16, 708, { line_width = 4 })
  gg:rect(18, 18, W - 36, 688, { line_width = 2 })
  A.bolt(gg, 15, 15, 3); A.bolt(gg, W - 15, 15, 3); A.bolt(gg, 15, 709, 3); A.bolt(gg, W - 15, 709, 3)
  T(gg, 32, 26, kit.short(title, 24), 'large')
  C.hatch(gg, W - 66, 22, 40, 34, 7, 1)
  gg:line(24, 64, W - 24, 64, { line_width = 2 })
  gg:line(24, 68, W - 24, 68, { line_width = 1 })
  gg:polygon({ W // 2 - 7, 66, W // 2, 60, W // 2 + 7, 66, W // 2, 72 }, { fill = true })
  gg:line(24, 668, W - 24, 668, { line_width = 1 })
  T(gg, 32, 674, '>', 'small')
  local pg = 'Page ' .. page .. ' of ' .. pages
  T(gg, W - 32 - TW(pg), 674, pg, 'small')
  for i = 1, pages do C.lamp(gg, 60 + (i - 1) * 20, 685, i == page) end
end

return C
