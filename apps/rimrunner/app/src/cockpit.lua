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

local function box(gg, x, y, w, h, warn) gg:rect(x, y, w, h, { line_width = warn and 4 or 2 }) end

local function hud_hauler(gg, S, R, it, bar)
  local blocks = {
    { k = 3, w = 40 + 8 + TW(it[3].txt) },
    { k = 4, w = 40 + 8 + TW(it[4].txt) },
    { k = 2, w = 14 + 8 + TW(it[2].txt, 'medium') + 16, f = 'medium' },
    { k = 5, w = 14 + 6 + TW(it[5].txt) + 14 },
    { k = 1, w = 14 + 6 + TW(it[1].txt) + 14 },
    { k = 6, w = 5 * 11 + 4 },
  }
  local tot = 0
  for _k, b in ipairs(blocks) do tot = tot + b.w end
  local gap = math.max(2, (W - 24 - tot) // (#blocks - 1))
  local x = 8
  for _k, b in ipairs(blocks) do
    local i = it[b.k]
    if b.k == 3 or b.k == 4 then
      C.dial(gg, x + 20, 31, 20, i.frac, i.warn)
      T(gg, x + 44, 20, i.txt)
      bar[b.k] = { x, b.w, 6, 50 }
    elseif b.k == 6 then
      C.pips(gg, x + 2, 16, S.morale or 3, 11, 4)
      C.lamp(gg, x + 8, 42, S.owed > 0); T(gg, x + 18, 33, 'W', 'small')
      bar[6] = { x, b.w, 6, 50 }
    else
      box(gg, x, 10, b.w, 42, i.warn)
      C.icon(gg, i.icon, x + 7, 24)
      if b.f then T(gg, x + 28, 20, i.txt, 'medium') else T(gg, x + 27, 21, i.txt) end
      bar[b.k] = { x, b.w, 6, 50 }
    end
    x = x + b.w + gap
  end
end

local function hud_skiff(gg, S, R, it, bar)
  local function seg(y, i, k)
    C.icon(gg, i.icon, 8, y)
    local n = fl(10 * math.max(0, math.min(1, i.frac)))
    for s = 0, 9 do
      gg:rect(30 + s * 13, y, 11, 14, { line_width = 2 })
      if s < n then gg:rect(32 + s * 13, y + 2, 7, 10, { fill = true }) end
    end
    if i.warn then gg:rect(27, y - 3, 137, 20, { line_width = 2 }) end
    bar[k] = { 4, 164, y - 3, 22 }
  end
  seg(8, it[3], 3); seg(28, it[4], 4)
  C.pips(gg, 30, 47, S.morale or 3, 13, 4)
  C.lamp(gg, 120, 52, S.owed > 0)
  C.icon(gg, 4, 8, 46)
  gg:rect(176, 6, 292, 52, { line_width = 2 })
  gg:line(300, 6, 300, 58, { line_width = 1 }); gg:line(386, 6, 386, 58, { line_width = 1 })
  C.icon(gg, 2, 184, 12); T(gg, 184, 30, it[2].txt, 'medium'); bar[2] = { 176, 124, 6, 52 }
  C.icon(gg, 5, 308, 12); T(gg, 308, 30, it[5].txt, 'small'); bar[5] = { 300, 86, 6, 52 }
  C.icon(gg, 1, 394, 12); T(gg, 394, 30, it[1].txt, 'small'); bar[1] = { 386, 82, 6, 52 }
  if it[2].warn then gg:rect(179, 9, 118, 46, { line_width = 3 }) end
  bar[3][4] = 20
end

local function hud_courier(gg, S, R, it, bar)
  local order = { 1, 2, 3, 4, 5, 6 }
  for n, k in ipairs(order) do
    local x = 8 + (n - 1) * 77
    gg:polygon({ x, 6, x + 72 - 10, 6, x + 72, 16, x + 72, 58, x, 58 }, { line_width = it[k] and it[k].warn and 4 or 3 })
    if k == 6 then
      C.pips(gg, x + 6, 14, S.morale or 3, 12, 4)
      gg:rect(x + 6, 42, 60, 10, { line_width = 2 }); local w = fl(52 * (S.morale or 3) / 5)
      if w > 0 then gg:rect(x + 9, 45, w, 4, { fill = true }) end
      bar[6] = { x, 72, 6, 52 }
    else
      local i = it[k]
      C.icon(gg, i.icon, x + 6, 12)
      T(gg, x + 24, 10, i.txt, (k == 2 and #i.txt <= 4) and 'medium' or 'small')
      gg:rect(x + 6, 42, 60, 10, { line_width = 2 })
      local w = fl(52 * math.max(0, math.min(1, i.frac or 0)))
      if w > 0 then gg:rect(x + 9, 45, w, 4, { fill = true }) end
      bar[k] = { x, 72, 6, 52 }
    end
  end
end

local function clamp01(v) return math.max(0, math.min(1, v or 0)) end

local function hud_tramp(gg, S, R, it, bar)
  local function seg(x, i, k)
    C.icon(gg, i.icon, x, 8)
    local n = fl(14 * clamp01(i.frac))
    for q = 0, 13 do
      gg:rect(x + 20 + q * 13, 7, 11, 16, { line_width = 2 })
      if q < n then gg:rect(x + 22 + q * 13, 9, 7, 12, { fill = true }) end
    end
    if i.warn then gg:rect(x + 17, 4, 187, 22, { line_width = 2 }) end
    bar[k] = { x, 204, 4, 24 }
  end
  seg(8, it[3], 3); seg(246, it[4], 4)
  gg:rect(8, 32, 460, 26, { line_width = 2 })
  gg:line(150, 32, 150, 58, { line_width = 1 }); gg:line(270, 32, 270, 58, { line_width = 1 }); gg:line(370, 32, 370, 58, { line_width = 1 })
  C.icon(gg, 2, 14, 38); T(gg, 34, 35, it[2].txt, 'small')
  C.icon(gg, 5, 158, 38); T(gg, 178, 35, it[5].txt, 'small')
  C.icon(gg, 1, 278, 38); T(gg, 298, 35, it[1].txt, 'small')
  C.pips(gg, 380, 41, S.morale or 3, 12, 4); C.lamp(gg, 452, 45, S.owed > 0)
  if it[2].warn then gg:rect(11, 35, 136, 20, { line_width = 2 }) end
  bar[2] = { 8, 142, 32, 26 }; bar[5] = { 150, 120, 32, 26 }; bar[1] = { 270, 100, 32, 26 }
end

local function hud_gun(gg, S, R, it, bar)
  local blocks = {
    { k = 3, w = 20 + TW(it[3].txt) }, { k = 4, w = 20 + TW(it[4].txt) }, { k = 5, w = 20 + TW(it[5].txt) },
    { k = 2, w = 14 + 8 + TW(it[2].txt, 'medium') + 16 }, { k = 1, w = 14 + 6 + TW(it[1].txt) + 14 }, { k = 6, w = 5 * 11 + 4 },
  }
  local tot = 0
  for _k, b in ipairs(blocks) do tot = tot + b.w end
  local gap = math.max(2, (W - 24 - tot) // (#blocks - 1))
  local x = 8
  for _k, b in ipairs(blocks) do
    local i = it[b.k]
    if b.k == 3 or b.k == 4 or b.k == 5 then
      C.icon(gg, i.icon, x, 6)
      gg:rect(x + 1, 24, 12, 33, { line_width = 2 })
      local h = fl(29 * clamp01(i.frac))
      if h > 0 then gg:rect(x + 3, 26 + 29 - h, 8, h, { fill = true }) end
      T(gg, x + 18, 24, i.txt)
      if i.warn then gg:rect(x - 3, 3, b.w + 6, 56, { line_width = 2 }) end
      bar[b.k] = { x, b.w, 4, 56 }
    elseif b.k == 6 then
      C.pips(gg, x + 2, 16, S.morale or 3, 11, 4)
      C.lamp(gg, x + 8, 42, S.owed > 0)
      bar[6] = { x, b.w, 4, 56 }
    else
      gg:rect(x, 10, b.w, 42, { line_width = i.warn and 4 or 2 })
      C.icon(gg, i.icon, x + 7, 24)
      if b.k == 2 then T(gg, x + 28, 20, i.txt, 'medium') else T(gg, x + 27, 21, i.txt) end
      bar[b.k] = { x, b.w, 4, 56 }
    end
    x = x + b.w + gap
  end
end

local function hud_barge(gg, S, R, it, bar)
  C.dial(gg, 32, 32, 24, it[3].frac, it[3].warn)
  T(gg, 62, 22, it[3].txt)
  C.dial(gg, 444, 32, 24, it[4].frac, it[4].warn)
  T(gg, 444 - 24 - 8 - TW(it[4].txt), 22, it[4].txt)
  gg:rect(116, 6, 232, 52, { line_width = 2 })
  gg:line(116, 32, 348, 32, { line_width = 1 }); gg:line(232, 6, 232, 58, { line_width = 1 })
  C.icon(gg, 2, 124, 12); T(gg, 144, 8, it[2].txt)
  C.icon(gg, 1, 240, 12); T(gg, 260, 8, it[1].txt)
  C.icon(gg, 5, 124, 38); T(gg, 144, 34, it[5].txt)
  C.pips(gg, 244, 40, S.morale or 3, 11, 4); C.lamp(gg, 322, 46, S.owed > 0)
  if it[2].warn then gg:rect(119, 8, 110, 22, { line_width = 2 }) end
  bar[3] = { 8, 100, 6, 52 }; bar[4] = { 348, 120, 6, 52 }
  bar[2] = { 116, 116, 6, 26 }; bar[1] = { 232, 116, 6, 26 }; bar[5] = { 116, 116, 32, 26 }
end

-- draws the indicator strip, the title row and the rule. Fills S.bar with hit boxes {x, w, y, h}.
function C.hud(gg, S, R, title, sub, menu)
  local sh = C.pick(S.seed)
  local fm, hm = R.fuel_max(S), R.hull_max(S)
  local it = {
    { icon = 1, txt = S.day .. '/' .. R.DAYS, frac = S.day / R.DAYS },
    { icon = 2, txt = tostring(S.cr), frac = math.min(1, S.cr / 1500), warn = S.owed > 0 },
    { icon = 3, txt = tostring(S.fuel), frac = S.fuel / math.max(1, fm), warn = S.fuel * 4 < fm },
    { icon = 4, txt = tostring(S.hull), frac = S.hull / math.max(1, hm), warn = S.hull * 3 <= hm },
    { icon = 5, txt = R.hold_used(S) .. '/' .. R.hold_cap(S), frac = R.hold_used(S) / math.max(1, R.hold_cap(S)) },
  }
  local bar = {}
  local HUDS = { hud_hauler, hud_skiff, hud_courier, hud_tramp, hud_gun, hud_barge }
  HUDS[sh](gg, S, R, it, bar)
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
    ship = { 12, 644, 84, 56 }, fly = { 104, 658, 364, 92 }, menu = { 12, 706, 84, 44 } },
  { market = { 12, 556, 156, 50 }, dock = { 12, 612, 156, 40 }, fly = { 12, 658, 156, 80 }, cantina = { 12, 744, 156, 40 },
    crew = { 176, 556, 140, 50 }, ship = { 324, 556, 144, 50 }, menu = { 324, 610, 144, 34 } },
  { market = { 12, 556, 290, 50 }, dock = { 12, 612, 142, 44 }, cantina = { 160, 612, 142, 44 }, crew = { 12, 662, 142, 44 },
    ship = { 160, 662, 142, 44 }, fly = { 316, 556, 152, 150 }, menu = { 316, 748, 152, 36 } },
  { market = { 12, 556, 180, 56 }, dock = { 200, 556, 130, 56 }, cantina = { 338, 556, 130, 56 }, crew = { 12, 620, 130, 56 },
    ship = { 150, 620, 130, 56 }, fly = { 288, 620, 180, 56 }, menu = { 344, 740, 124, 46 } },
  { fly = { 12, 556, 230, 110 }, market = { 250, 556, 218, 52 }, dock = { 250, 614, 106, 52 }, cantina = { 362, 614, 106, 52 },
    crew = { 12, 674, 110, 44 }, ship = { 130, 674, 112, 44 }, menu = { 250, 674, 188, 40 } },
  { dock = { 12, 556, 100, 44 }, crew = { 118, 556, 100, 44 }, ship = { 224, 556, 100, 44 }, cantina = { 330, 556, 138, 44 },
    market = { 12, 606, 200, 84 }, fly = { 220, 606, 248, 84 }, menu = { 330, 706, 138, 56 } },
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
  local lowf = S.fuel * 4 < 40
  if sh == 1 then
    for i = 0, 3 do C.toggle(gg, 112 + i * 30, 758, i % 2 == 0) end
    C.lamp(gg, 280, 772, S.owed > 0); C.lamp(gg, 310, 772, false); C.lamp(gg, 340, 772, true)
    C.vents(gg, 372, 762, 90, 2, 10)
  elseif sh == 2 then
    C.scope(gg, 322, 706, 56, S.seed, S.day)
    for i = 0, 2 do C.lamp(gg, 430, 650 + i * 24, i == 0 and S.owed > 0 or i == 2) end
    C.toggle(gg, 412, 738, true); C.toggle(gg, 440, 738, false)
    C.vents(gg, 178, 620, 60, 3, 12)
  elseif sh == 3 then
    for i = 0, 4 do C.toggle(gg, 22 + i * 34, 724, i ~= 2) end
    C.lamp(gg, 220, 740, S.owed > 0); C.lamp(gg, 250, 740, true); C.lamp(gg, 280, 740, false)
    C.vents(gg, 12, 762, 150, 2, 12); C.vents(gg, 316, 722, 150, 1, 12)
  elseif sh == 4 then
    C.scope(gg, 80, 742, 46, S.seed, S.day)
    for i = 0, 4 do C.toggle(gg, 150 + i * 34, 700, i % 2 == 1) end
    C.vents(gg, 150, 748, 170, 3, 12)
    C.lamp(gg, 360, 716, S.owed > 0); C.lamp(gg, 390, 716, true); C.lamp(gg, 420, 716, false)
  elseif sh == 5 then
    C.scope(gg, 396, 754, 36, S.seed, S.day)
    for i = 0, 4 do C.toggle(gg, 14 + i * 34, 730, i ~= 3) end
    C.vents(gg, 14, 770, 220, 2, 10)
    for i = 0, 2 do C.lamp(gg, 450, 700 + i * 24, i == 0 and S.owed > 0 or i == 1) end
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
