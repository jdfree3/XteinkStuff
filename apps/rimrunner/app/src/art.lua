-- Native vector art for Rim Runner: portraits assembled from parts, ships, map. Everything is
-- drawn with polygons, polylines and circles, so any generated crew member or hull has art and no
-- image files are decoded (PNG decode closed the app on the device in earlier probes).
local A = {}
local SP = require('sprites')
A.SP = SP
local WHITE = { fill = true, color = 0 }
local BLACK = { fill = true }

local function mk(x0, y0, s)
  return function(px, py) return math.floor(x0 + px * s + 0.5), math.floor(y0 + py * s + 0.5) end
end
local function pts(T, l)
  local o = {}
  for i = 1, #l, 2 do local x, y = T(l[i], l[i + 1]); o[#o + 1] = x; o[#o + 1] = y end
  return o
end
-- INV: drawing on a black field (space). Lines become thin white quads, fills swap.
local INV = false
local function wq(gg, x1, y1, x2, y2, w)
  local dx, dy = x2 - x1, y2 - y1
  local len = math.max(1, math.sqrt(dx * dx + dy * dy))
  local h = w / 2
  local ox, oy = -dy / len * h, dx / len * h
  local function f(v) return math.floor(v + 0.5) end
  gg:polygon({ f(x1 + ox), f(y1 + oy), f(x2 + ox), f(y2 + oy), f(x2 - ox), f(y2 - oy), f(x1 - ox), f(y1 - oy) }, WHITE)
end
local function wpoly(gg, p, lw, close)
  local n = #p // 2
  for i = 1, (close and n or n - 1) do
    local j = i % n + 1
    wq(gg, p[2 * i - 1], p[2 * i], p[2 * j - 1], p[2 * j], lw)
  end
end
local function wring(gg, cx, cy, r, th)
  gg:circle(cx, cy, r, WHITE)
  gg:circle(cx, cy, math.max(1, r - th), BLACK)
end
local function shape(gg, T, l, lw)
  local p = pts(T, l)
  if INV then gg:polygon(p, BLACK); wpoly(gg, p, lw + 1, true) return end
  gg:polygon(p, WHITE); gg:polygon(p, { line_width = lw })
end
local function solid(gg, T, l) gg:polygon(pts(T, l), INV and WHITE or BLACK) end
local function stroke(gg, T, l, lw)
  if INV then wpoly(gg, pts(T, l), lw >= 2 and lw + 1 or 1, false) return end
  gg:polyline(pts(T, l), { line_width = lw })
end
-- a structural bar (mast, barrel, rail) that reads on white hull and on black space:
-- a white body with a black edge, or a black core on a white halo when small
local function bar(gg, T, x1, y1, x2, y2, w)
  local ax, ay = T(x1, y1)
  local bx, by = T(x2, y2)
  local sc = (T(100, 0) - T(0, 0)) / 100
  local W = w * sc
  if W >= 4 then
    local dx, dy = bx - ax, by - ay
    local len = math.max(1, math.sqrt(dx * dx + dy * dy))
    local ox, oy = -dy / len * W / 2, dx / len * W / 2
    local function f(v) return math.floor(v + 0.5) end
    local p = { f(ax + ox), f(ay + oy), f(bx + ox), f(by + oy), f(bx - ox), f(by - oy), f(ax - ox), f(ay - oy) }
    gg:polygon(p, WHITE); gg:polygon(p, { line_width = 1 })
  else
    wq(gg, ax, ay, bx, by, math.max(3, math.floor(W + 2.5)))
    gg:line(ax, ay, bx, by, { line_width = 1 })
  end
end
local function dot(gg, T, x, y, r, fill)
  local px, py = T(x, y)
  local rr = math.max(1, math.floor(r * (T(1, 0) - T(0, 0)) + 0.5))
  if INV then
    if fill then gg:circle(px, py, rr, WHITE) else wring(gg, px, py, rr, 1) end
    return
  end
  if not fill then gg:circle(px, py, rr, WHITE) end
  gg:circle(px, py, rr, fill and BLACK or { line_width = 1 })
end
local function hatch(gg, T, x1, y1, x2, y2, step)
  local l, up = {}, true
  local x = x1
  while x <= x2 do
    l[#l + 1] = x; l[#l + 1] = up and y1 or y2
    l[#l + 1] = x + step; l[#l + 1] = up and y2 or y1
    x = x + step * 2
  end
  if #l >= 4 then stroke(gg, T, l, 1) end
end

-- shade a convex polygon (art coordinates) with parallel lines. dir 1 '/', 2 '\\', 3 vertical, 4 horizontal
local DIRS = { { 1, 1 }, { 1, -1 }, { 1, 0 }, { 0, 1 } }
local function hatch_poly(gg, T, poly, dir, step, cmin, cmax)
  local a, b = DIRS[dir][1], DIRS[dir][2]
  local n = #poly // 2
  local lo, hi = 1e9, -1e9
  for i = 1, n do
    local c = a * poly[2 * i - 1] + b * poly[2 * i]
    if c < lo then lo = c end
    if c > hi then hi = c end
  end
  if cmin and cmin > lo then lo = cmin end
  if cmax and cmax < hi then hi = cmax end
  local c = lo + step / 2
  while c < hi do
    local tmin, tmax, x1, y1, x2, y2
    for i = 1, n do
      local j = i % n + 1
      local px, py, qx, qy = poly[2 * i - 1], poly[2 * i], poly[2 * j - 1], poly[2 * j]
      local fp, fq = a * px + b * py - c, a * qx + b * qy - c
      if fp * fq <= 0 and fp ~= fq then
        local t = fp / (fp - fq)
        local x, y = px + t * (qx - px), py + t * (qy - py)
        local u = -b * x + a * y
        if not tmin or u < tmin then tmin, x1, y1 = u, x, y end
        if not tmax or u > tmax then tmax, x2, y2 = u, x, y end
      end
    end
    if tmin and tmax and tmax - tmin > 1 then
      local ax, ay = T(x1, y1)
      local bx, by = T(x2, y2)
      if INV then wq(gg, ax, ay, bx, by, 1) else gg:line(ax, ay, bx, by, { line_width = 1 }) end
    end
    c = c + step
  end
end
A.hatch_poly = hatch_poly

local FACE = {
  { 70, 44, 86, 50, 92, 66, 90, 84, 80, 98, 70, 102, 60, 98, 50, 84, 48, 66, 54, 50 },
  { 70, 46, 88, 52, 96, 70, 88, 92, 70, 102, 52, 92, 44, 70, 52, 52 },
  { 50, 46, 90, 46, 92, 86, 82, 100, 58, 100, 48, 86 },
  { 70, 38, 86, 46, 90, 70, 84, 98, 70, 108, 56, 98, 50, 70, 54, 46 },
  { 46, 52, 94, 52, 98, 76, 84, 98, 56, 98, 42, 76 },
  { 46, 48, 94, 48, 90, 76, 70, 106, 50, 76 },
}
local COAT = { 20, 140, 28, 112, 54, 104, 86, 104, 112, 112, 120, 140 }

local function draw_coat(gg, T, i, lw, hs)
  shape(gg, T, COAT, lw)
  if hs and i ~= 4 and i ~= 6 then hatch_poly(gg, T, COAT, 1, hs) end
  if i == 1 then stroke(gg, T, { 54, 104, 70, 130, 86, 104 }, lw)
  elseif i == 2 then stroke(gg, T, { 70, 106, 70, 140 }, lw); dot(gg, T, 64, 118, 2, true); dot(gg, T, 64, 130, 2, true)
  elseif i == 3 then shape(gg, T, { 54, 104, 40, 126, 62, 122, 70, 108 }, lw); shape(gg, T, { 86, 104, 100, 126, 78, 122, 70, 108 }, lw)
  elseif i == 4 then stroke(gg, T, { 70, 108, 70, 140 }, lw); hatch(gg, T, 30, 120, 52, 138, 5); hatch(gg, T, 88, 120, 110, 138, 5)
  elseif i == 5 then shape(gg, T, { 50, 104, 54, 90, 86, 90, 90, 104, 70, 112 }, lw)
  else stroke(gg, T, { 40, 112, 70, 124, 100, 112 }, lw); hatch(gg, T, 36, 126, 104, 138, 6) end
end

-- white strands on black hair
local function hi(gg, T, l) wpoly(gg, pts(T, l), 1, false) end

local function draw_hair(gg, T, i, lw)
  if i == 1 then
    solid(gg, T, { 44, 72, 43, 50, 52, 38, 70, 31, 88, 38, 97, 50, 96, 72, 90, 58, 86, 52, 70, 48, 54, 52, 50, 58 })
    hi(gg, T, { 54, 44, 60, 38, 70, 35 }); hi(gg, T, { 74, 35, 84, 38, 91, 46 }); hi(gg, T, { 64, 48, 68, 41 })
  elseif i == 2 then
    solid(gg, T, { 44, 74, 42, 50, 50, 38, 68, 30, 86, 34, 98, 48, 96, 74, 90, 60, 82, 50, 66, 46, 60, 52, 56, 60, 50, 60 })
    solid(gg, T, { 56, 58, 60, 47, 72, 43, 82, 49, 72, 50, 64, 53, 60, 58 })
    hi(gg, T, { 50, 44, 58, 36, 68, 33 }); hi(gg, T, { 74, 33, 86, 38, 92, 46 }); hi(gg, T, { 64, 49, 72, 46 })
  elseif i == 3 then
    solid(gg, T, { 40, 108, 38, 58, 48, 38, 70, 30, 92, 38, 102, 58, 100, 108, 94, 104, 92, 72, 90, 52, 80, 46, 70, 54, 60, 46, 50, 52, 48, 72, 46, 104 })
    hi(gg, T, { 46, 62, 44, 92 }); hi(gg, T, { 94, 62, 96, 92 }); hi(gg, T, { 52, 42, 46, 58 }); hi(gg, T, { 88, 42, 94, 58 }); hi(gg, T, { 70, 34, 70, 46 })
  elseif i == 4 then
    shape(gg, T, { 20, 62, 32, 55, 54, 52, 86, 52, 108, 55, 120, 62, 112, 67, 90, 63, 50, 63, 28, 67 }, lw)
    solid(gg, T, { 50, 54, 52, 34, 60, 27, 70, 25, 80, 27, 88, 34, 90, 54 })
    hi(gg, T, { 60, 29, 70, 36, 80, 29 }); hi(gg, T, { 56, 34, 58, 44 })
    shape(gg, T, { 50, 45, 90, 45, 90, 54, 50, 54 }, lw); stroke(gg, T, { 50, 49, 90, 49 }, 1)
    hatch_poly(gg, T, { 48, 63, 92, 63, 90, 71, 50, 71 }, 1, 3)
  elseif i == 5 then
    shape(gg, T, { 40, 58, 50, 52, 90, 52, 100, 58, 96, 63, 44, 63 }, lw)
    solid(gg, T, { 51, 54, 51, 40, 57, 30, 70, 26, 83, 30, 89, 40, 89, 54 })
    hi(gg, T, { 59, 34, 66, 30 })
    shape(gg, T, { 51, 46, 89, 46, 89, 54, 51, 54 }, lw)
    hatch_poly(gg, T, { 48, 63, 92, 63, 90, 69, 50, 69 }, 1, 3)
  else
    solid(gg, T, { 46, 74, 47, 56, 51, 56, 51, 70 }); solid(gg, T, { 94, 74, 93, 56, 89, 56, 89, 70 })
    solid(gg, T, { 48, 58, 48, 42, 56, 32, 70, 28, 84, 32, 92, 42, 92, 58 })
    hi(gg, T, { 54, 40, 62, 33 }); do local bx, by = T(70, 27); gg:circle(bx, by, 2, WHITE) end
    shape(gg, T, { 46, 54, 94, 54, 94, 60, 46, 60 }, lw)
    shape(gg, T, { 90, 56, 118, 58, 110, 64, 88, 62 }, lw); hatch_poly(gg, T, { 90, 56, 118, 58, 110, 64, 88, 62 }, 1, 3)
  end
end

local function draw_beard(gg, T, i, lw)
  if i == 2 then for k = 0, 4 do local x = 58 + k * 6; stroke(gg, T, { x, 90, x + 1, 94 }, 1) end
  elseif i == 3 then solid(gg, T, { 58, 87, 70, 82, 82, 87, 78, 91, 70, 88, 62, 91 })
  elseif i == 4 then solid(gg, T, { 50, 76, 47, 94, 60, 108, 80, 108, 93, 94, 90, 76, 82, 90, 70, 94, 58, 90 }); hi(gg, T, { 58, 98, 62, 104 }); hi(gg, T, { 70, 99, 70, 106 }); hi(gg, T, { 82, 98, 78, 104 })
  elseif i == 5 then solid(gg, T, { 63, 95, 77, 95, 73, 108, 67, 108 })
  elseif i == 6 then solid(gg, T, { 47, 60, 53, 60, 56, 90, 50, 88 }); solid(gg, T, { 93, 60, 87, 60, 84, 90, 90, 88 }) end
end

local function draw_eyes(gg, T, e, m, lw, part)
  if part ~= 'mouth' then
  for _k, sx in ipairs({ -1, 1 }) do
    local cx = 70 + sx * 13
    if e == 1 then dot(gg, T, cx, 72, 2.4, true)
    elseif e == 2 then stroke(gg, T, { cx - 5, 72, cx + 5, 72 }, lw)
    else dot(gg, T, cx, 72, 4.5, false); dot(gg, T, cx, 72, 1.6, true) end
    stroke(gg, T, { cx - 7, 65, cx + 7, 64 + (sx > 0 and 1 or 0) }, lw)
  end
  stroke(gg, T, { 70, 74, 68, 85, 73, 86 }, 1)
  end
  if part == 'eyes' then return end
  if m == 1 then stroke(gg, T, { 63, 94, 77, 94 }, lw)
  elseif m == 2 then stroke(gg, T, { 62, 93, 70, 96, 78, 92 }, lw)
  else stroke(gg, T, { 63, 95, 70, 92, 77, 95 }, lw) end
end

local function draw_prop(gg, T, i, lw)
  if i == 2 then
    dot(gg, T, 60, 58, 6, false); dot(gg, T, 80, 58, 6, false); stroke(gg, T, { 66, 58, 74, 58 }, lw)
    stroke(gg, T, { 48, 56, 54, 58 }, 1); stroke(gg, T, { 86, 58, 92, 56 }, 1)
  elseif i == 3 then shape(gg, T, { 52, 102, 70, 119, 88, 102, 84, 96, 56, 96 }, lw); hatch(gg, T, 58, 100, 82, 110, 4)
  elseif i == 4 then stroke(gg, T, { 76, 94, 99, 99 }, math.max(2, lw + 1)); dot(gg, T, 101, 99, 2.2, true)
  elseif i == 5 then stroke(gg, T, { 38, 106, 112, 140 }, math.max(2, lw + 1)); for k = 0, 3 do dot(gg, T, 52 + k * 14, 112 + k * 6, 2.2, false) end
  elseif i == 6 then solid(gg, T, { 54, 66, 66, 66, 66, 78, 54, 78 }); stroke(gg, T, { 46, 58, 94, 70 }, 1) end
end

-- a soft gray backdrop: fine angled lines, white where the figure is drawn over it
function A.dither(gg, x, y, size, step)
  local c = step
  while c < size do
    gg:line(x + c, y, x, y + c, { line_width = 1 })
    c = c + step
  end
  while c < 2 * size do
    gg:line(x + size, y + c - size, x + c - size, y + size, { line_width = 1 })
    c = c + step
  end
end

-- a whole portrait in a size x size box with its top left at x, y
local NECK = { 62, 98, 78, 98, 80, 110, 70, 112, 60, 110 }
function A.portrait(gg, x, y, size, L)
  -- the fallback knows the first six of everything
  local function six(v) return v and v > 6 and (v - 1) % 6 + 1 or v end
  L = { face = L.face, hair = six(L.hair), beard = six(L.beard), coat = six(L.coat), prop = six(L.prop), eyes = L.eyes, mouth = L.mouth }
  local s = size / 140
  local T = mk(x, y, s)
  local lw = size >= 100 and 2 or 1
  local shade = size >= 60
  draw_coat(gg, T, L.coat, lw, shade and math.max(7, math.floor(7 * 112 / size + 0.5)) or nil)
  shape(gg, T, NECK, lw)
  if shade then hatch_poly(gg, T, NECK, 2, 4) end
  shape(gg, T, { 47, 66, 41, 70, 41, 79, 47, 83 }, lw); shape(gg, T, { 93, 66, 99, 70, 99, 79, 93, 83 }, lw)
  shape(gg, T, FACE[L.face], lw)
  if shade then hatch_poly(gg, T, FACE[L.face], 1, math.max(5, math.floor(5 * 112 / size + 0.5)), 166) end
  draw_eyes(gg, T, L.eyes, L.mouth, lw)
  draw_beard(gg, T, L.beard, lw)
  draw_hair(gg, T, L.hair, lw)
  draw_prop(gg, T, L.prop, lw)
end

-- one part on its own, for the creator tiles (the part fills the tile)
local WIN = { face = { 40, 36, 60, 76 }, hair = { 22, 20, 96, 88 }, beard = { 38, 28, 66, 94 }, coat = { 18, 88, 104, 54 }, prop = { 38, 28, 66, 94 } }
function A.part(gg, kind, idx, x, y, w, h)
  local win = WIN[kind]
  local s = math.min(w / win[3], h / win[4])
  local T = mk(x + (w - win[3] * s) / 2 - win[1] * s, y + (h - win[4] * s) / 2 - win[2] * s, s)
  local lw = 1
  if kind == 'face' then shape(gg, T, FACE[idx], lw)
  elseif kind == 'hair' then draw_hair(gg, T, idx, lw)
  elseif kind == 'beard' then
    if idx == 1 then local cx, cy = x + w // 2, y + h // 2; gg:line(cx - 8, cy - 8, cx + 8, cy + 8); gg:line(cx + 8, cy - 8, cx - 8, cy + 8)
    else shape(gg, T, FACE[3], lw); draw_beard(gg, T, idx, lw) end
  elseif kind == 'coat' then draw_coat(gg, T, idx, lw)
  else
    if idx == 1 then local cx, cy = x + w // 2, y + h // 2; gg:line(cx - 8, cy - 8, cx + 8, cy + 8); gg:line(cx + 8, cy - 8, cx - 8, cy + 8)
    else shape(gg, T, FACE[1], lw); draw_prop(gg, T, idx, lw) end
  end
end


-- one portrait layer on its own 140 by 140 canvas, for the art templates
function A.layer(gg, kind, idx)
  local T = mk(0, 0, 1)
  local lw = 2
  if kind == 'coat' then draw_coat(gg, T, idx, lw, 7)
  elseif kind == 'face' then
    shape(gg, T, NECK, lw); hatch_poly(gg, T, NECK, 2, 4)
    shape(gg, T, { 47, 66, 41, 70, 41, 79, 47, 83 }, lw); shape(gg, T, { 93, 66, 99, 70, 99, 79, 93, 83 }, lw)
    shape(gg, T, FACE[idx], lw); hatch_poly(gg, T, FACE[idx], 1, 5, 166)
  elseif kind == 'eyes' then draw_eyes(gg, T, idx, 1, lw, 'eyes')
  elseif kind == 'mouth' then draw_eyes(gg, T, 1, idx, lw, 'mouth')
  elseif kind == 'beard' then draw_beard(gg, T, idx, lw)
  elseif kind == 'hair' then draw_hair(gg, T, idx, lw)
  elseif kind == 'prop' then draw_prop(gg, T, idx, lw) end
end

------------------------------------------------------------------ ship

-- slots: 1 engine, 2 cargo, 3 weapons. have = { [slot] = true } for the filled ones.
local SH = { { len = 1.0, fin = 1.0 }, { len = 0.86, fin = 1.25 }, { len = 1.12, fin = 0.8 } }
-- Sci fi Western trim: rivets, corner brackets, a sheriff star rule and barbed wire
local function ipt(v) return math.floor(v + 0.5) end

function A.bolt(gg, cx, cy, r)
  r = r or 2
  if r <= 2 then gg:circle(cx, cy, r, { fill = true }) return end
  gg:circle(cx, cy, r, { line_width = 1 })
  gg:line(cx - r + 2, cy + r - 2, cx + r - 2, cy - r + 2, { line_width = 1 })
end

function A.bolts(gg, x, y, w, h, inset, r)
  inset = inset or 7
  A.bolt(gg, x + inset, y + inset, r); A.bolt(gg, x + w - inset, y + inset, r)
  A.bolt(gg, x + inset, y + h - inset, r); A.bolt(gg, x + w - inset, y + h - inset, r)
end

function A.brackets(gg, x, y, w, h, inset, len)
  inset = inset or 6
  len = len or 16
  local x0, y0, x1, y1 = x + inset, y + inset, x + w - inset, y + h - inset
  gg:polyline({ x0, y0 + len, x0, y0, x0 + len, y0 }, { line_width = 2 })
  gg:polyline({ x1 - len, y0, x1, y0, x1, y0 + len }, { line_width = 2 })
  gg:polyline({ x0, y1 - len, x0, y1, x0 + len, y1 }, { line_width = 2 })
  gg:polyline({ x1 - len, y1, x1, y1, x1, y1 - len }, { line_width = 2 })
end

function A.star(gg, cx, cy, R, r)
  local pts = {}
  for k = 0, 9 do
    local ang = math.rad(-90 + 36 * k)
    local rr = (k % 2 == 0) and R or r
    pts[#pts + 1] = ipt(cx + rr * math.cos(ang)); pts[#pts + 1] = ipt(cy + rr * math.sin(ang))
  end
  gg:polygon(pts, { fill = true })
end

-- a double rail with a sheriff star in the middle and diamonds at the ends
function A.rule(gg, x, y, w)
  gg:line(x, y, x + w, y, { line_width = 2 })
  gg:line(x, y - 5, x + w, y - 5, { line_width = 1 })
  local cx = x + w // 2
  gg:circle(cx, y - 2, 11, { fill = true, color = 0 })
  A.star(gg, cx, y - 3, 9, 4)
  gg:polygon({ x + 12, y - 8, x + 18, y - 2, x + 12, y + 3, x + 6, y - 2 }, { fill = true })
  gg:polygon({ x + w - 12, y - 8, x + w - 6, y - 2, x + w - 12, y + 3, x + w - 18, y - 2 }, { fill = true })
end

-- a strand of barbed wire: a wavy line with a crossed barb every few posts
function A.barbed(gg, x, y, w)
  local pts = {}
  local n = w // 12
  for k = 0, n do pts[#pts + 1] = x + k * 12; pts[#pts + 1] = y + ((k % 2 == 0) and -3 or 3) end
  gg:polyline(pts, { line_width = 1 })
  for k = 2, n - 1, 3 do
    local bx = x + k * 12
    gg:line(bx - 4, y - 5, bx + 4, y + 5, { line_width = 1 })
    gg:line(bx - 4, y + 5, bx + 4, y - 5, { line_width = 1 })
  end
  A.bolt(gg, x + 3, y, 3); A.bolt(gg, x + w - 3, y, 3)
end

-- morale pips: filled circles for what is there, rings for what is missing
function A.pips(gg, x, y, n)
  for i = 1, 5 do
    local cx = x + (i - 1) * 24 + 9
    gg:circle(cx, y + 9, 9, { line_width = 2 })
    if i <= n then gg:circle(cx, y + 9, 5, { fill = true }) end
  end
end

-- a have entry is true (model 1, Mk I) or { v, m }: model and mark
local function hv(have, i)
  local e = have and have[i]
  if not e then return nil end
  if e == true then return 1, 1 end
  return e[1], e[2]
end
A.hv = hv

local function ship_draw(gg, x, y, w, shape_i, have)
  local sh = SH[shape_i] or SH[1]
  local s = w / 400
  local T = mk(x, y, s)
  local L = math.floor(250 * sh.len)
  local lw = s >= 0.6 and 2 or 1
  local fine = s >= 0.6
  local X2 = 88 + L
  local ev, em = hv(have, 1)
  local cv, cm = hv(have, 2)
  local wv, wm = hv(have, 3)
  local sv, sm = hv(have, 4)
  local qv, qm = hv(have, 5)
  local bv, bm = hv(have, 6)
  -- engine: crude built in thrusters, or a drive
  if ev == 1 and em >= 3 then
    local st = { 44, 66, 44, 40, 58, 40, 58, 66 }
    shape(gg, T, st, lw); if fine then hatch_poly(gg, T, st, 2, 4) end
    shape(gg, T, { 40, 40, 62, 40, 62, 34, 40, 34 }, lw)
  end
  local bell = { 30, 70, 6, 56, 6, 122, 30, 108 }
  shape(gg, T, bell, lw)
  if fine then hatch_poly(gg, T, bell, 2, 5) end
  shape(gg, T, { 30, 66, 90, 66, 90, 112, 30, 112 }, lw)
  if fine then hatch_poly(gg, T, { 30, 90, 90, 90, 90, 112, 30, 112 }, 1, 5) end
  if ev == 1 then
    for k = 0, 2 do stroke(gg, T, { 64 + k * 8, 70, 64 + k * 8, 88 }, 1) end
    stroke(gg, T, { 4, 50, 0, 44 }, 1)
    if em >= 2 then stroke(gg, T, { 14, 61, 14, 117 }, 2); stroke(gg, T, { 22, 65, 22, 113 }, 2) end
  elseif ev == 2 then
    dot(gg, T, 14, 89, 16, false); dot(gg, T, 14, 89, 7, true)
    if em >= 2 then dot(gg, T, 14, 89, 11, false); dot(gg, T, 14, 89, 5, true) end
    if em >= 3 then for k = 0, 2 do solid(gg, T, { 40 + k * 14, 68, 46 + k * 14, 68, 46 + k * 14, 88, 40 + k * 14, 88 }) end end
  end
  -- fin first, so the spine sits on top of it
  local fh = math.floor(34 * sh.fin)
  local fin = { 110, 62, 140, 62 - fh, 190, 62 - fh, 200, 62 }
  shape(gg, T, fin, lw)
  if fine then hatch_poly(gg, T, fin, 2, 5) end
  -- spine with shading toward the keel and a row of windows
  shape(gg, T, { 88, 62, X2, 62, X2, 116, 88, 116 }, lw)
  stroke(gg, T, { 88, 90, X2, 90 }, 1)
  for k = 1, 4 do local xx = 88 + math.floor(L * k / 5); stroke(gg, T, { xx, 62, xx, 116 }, 1) end
  if fine then hatch(gg, T, 90, 99, X2 - 2, 115, 7) end
  for k = 0, 4 do
    local xc = 88 + L * (k + 0.5) / 5
    solid(gg, T, { xc - 7, 68, xc + 7, 68, xc + 7, 75, xc - 7, 75 })
  end
  -- armor plating: overlapping plates along the keel, more of them each mark
  if sv == 1 then
    for k = 0, sm do
      local px = 96 + k * 46
      if px + 44 > X2 then break end
      local pl = { px, 93, px + 44, 93, px + 40, 114, px + 4, 114 }
      shape(gg, T, pl, lw); if fine then hatch_poly(gg, T, pl, 2, 4) end
      dot(gg, T, px + 8, 98, 2, true); dot(gg, T, px + 36, 98, 2, true)
    end
  end
  -- bridge
  local br = { X2, 66, X2 + 34, 78, X2 + 52, 90, X2 + 34, 106, X2, 112 }
  shape(gg, T, br, lw)
  stroke(gg, T, { X2 + 14, 78, X2 + 38, 90 }, 1)
  if fine then hatch_poly(gg, T, { X2, 92, X2 + 50, 92, X2 + 34, 106, X2, 112 }, 1, 4) end
  -- cargo: tank pods slung under the spine, or a smuggler belly hold
  if cv == 1 then
    for k = 0, 1 + cm do
      local px = 104 + k * 46
      if px + 40 > X2 then break end
      local pod = { px, 120, px + 40, 120, px + 40, 158, px, 158 }
      shape(gg, T, pod, lw)
      stroke(gg, T, { px + 13, 122, px + 13, 156 }, 1); stroke(gg, T, { px + 27, 122, px + 27, 156 }, 1)
      if fine then hatch_poly(gg, T, pod, 1, 6) end
      if cm >= 2 then stroke(gg, T, { px - 2, 139, px + 42, 139 }, 2) end
    end
    if cm >= 3 then bar(gg, T, 104, 118, math.min(X2 - 4, 104 + 46 * 4), 118, 4) end
  elseif cv == 2 then
    local hx = math.min(X2 - 20, 104 + 50 + 30 * cm)
    local hold = { 100, 116, hx, 116, hx - 14, 140, 114, 140 }
    shape(gg, T, hold, lw)
    if fine then hatch_poly(gg, T, hold, 1, 5) end
    stroke(gg, T, { 120, 128, hx - 20, 128 }, 1)
    if cm >= 2 then dot(gg, T, (100 + hx) // 2, 128, 4, false) end
    if cm >= 3 and fine then hatch_poly(gg, T, hold, 2, 5) end
  else
    for k = 0, 2 do stroke(gg, T, { 108 + k * 52, 118, 108 + k * 52 + 42, 118 }, 1) end
  end
  -- quarters: a raised deck behind the fin; the mess hall has a galley chimney
  if qv then
    local q0 = 206
    local q1 = math.min(X2 - 26, q0 + (qv == 1 and (40 + 16 * qm) or 50))
    local qd = { q0, 62, q0 + 6, 46, q1 - 4, 46, q1, 62 }
    shape(gg, T, qd, lw)
    if fine then hatch_poly(gg, T, { q0 + 2, 56, q1 - 1, 56, q1, 62, q0, 62 }, 1, 4) end
    if qv == 1 then
      for xx = q0 + 12, q1 - 10, 12 do dot(gg, T, xx, 52, 2, true) end
      if qm >= 3 then stroke(gg, T, { q0 + 6, 46, q1 - 4, 46 }, 3) end
    else
      for xx = q0 + 14, q1 - 12, 18 do solid(gg, T, { xx - 4, 49, xx + 4, 49, xx + 4, 55, xx - 4, 55 }) end
      local function chim(cx) local c = { cx, 46, cx, 32, cx + 8, 32, cx + 8, 46 }; shape(gg, T, c, lw); solid(gg, T, { cx - 1, 32, cx + 9, 32, cx + 9, 29, cx - 1, 29 }) end
      chim(q1 - 18)
      if qm >= 2 then stroke(gg, T, { q0 + 4, 50, q1 - 2, 50 }, 1) end
      if qm >= 3 then chim(q0 + 10) end
    end
  end
  -- deflector mesh: a mast and dish just aft of the bridge
  if sv == 2 then
    local mx = X2 - 12
    bar(gg, T, mx, 62, mx, 40, 5)
    local dish = { mx - 18, 30, mx + 18, 30, mx + 8, 42, mx - 8, 42 }
    shape(gg, T, dish, lw)
    if fine then hatch_poly(gg, T, dish, 2, 3) end
    dot(gg, T, mx, 26, 4, false)
    if sm >= 2 then dot(gg, T, mx, 26, 8, false); dot(gg, T, mx, 26, 4, true) end
    if sm >= 3 then
      bar(gg, T, mx - 36, 62, mx - 36, 46, 4)
      shape(gg, T, { mx - 46, 40, mx - 26, 40, mx - 31, 47, mx - 41, 47 }, lw)
    end
  end
  -- bridge module: the canopy, cracked, then patched, then reframed; or an antenna array
  if bv == 1 then
    local cn = { X2 + 4, 68, X2 + 14, 58, X2 + 28, 60, X2 + 34, 76 }
    shape(gg, T, cn, lw)
    solid(gg, T, { X2 + 12, 64, X2 + 24, 63, X2 + 28, 72, X2 + 10, 70 })
    if bm == 1 then stroke(gg, T, { X2 + 14, 60, X2 + 18, 66, X2 + 16, 70 }, 1)
    elseif bm == 2 then stroke(gg, T, { X2 + 12, 58, X2 + 22, 66 }, 3); stroke(gg, T, { X2 + 22, 58, X2 + 12, 66 }, 3)
    else
      bar(gg, T, X2 + 20, 58, X2 + 26, 36, 3); bar(gg, T, X2 + 20, 44, X2 + 30, 44, 3)
      stroke(gg, T, { X2 + 14, 58, X2 + 18, 72 }, 2); stroke(gg, T, { X2 + 28, 60, X2 + 24, 72 }, 2)
    end
  elseif bv == 2 then
    local ax = X2 + 16
    bar(gg, T, ax, 70, ax, 28, 4)
    local function dish(dy, r)
      local d = { ax - r, dy, ax + r, dy, ax + r // 2, dy + 6, ax - r // 2, dy + 6 }
      shape(gg, T, d, lw)
    end
    dish(34, 12)
    if bm >= 2 then dish(48, 9) end
    if bm >= 3 then bar(gg, T, ax + 18, 76, ax + 18, 46, 4); dish(44, 8); dot(gg, T, ax, 26, 3, false) end
  end
  -- weapons: an ion cannon turret, or a rail gun on a low mount
  if wv == 1 then
    local tu = { 150, 44, 176, 44, 176, 62, 150, 62 }
    shape(gg, T, tu, lw)
    if fine then hatch_poly(gg, T, tu, 2, 4) end
    bar(gg, T, 176, 50, 206, 44, 5)
    if wm >= 2 then solid(gg, T, { 184, 45, 190, 44, 191, 51, 185, 52 }); solid(gg, T, { 194, 43, 200, 42, 201, 49, 195, 50 }) end
    if wm >= 3 then bar(gg, T, 176, 57, 206, 51, 5) end
  elseif wv == 2 then
    local mt = { 144, 62, 148, 48, 182, 48, 186, 62 }
    shape(gg, T, mt, lw)
    if fine then hatch_poly(gg, T, mt, 1, 4) end
    local rl = 30 + 10 * wm
    if wm >= 2 then bar(gg, T, 182 + rl // 2, 47, 182 + rl // 2, 57, 3) end
    bar(gg, T, 182, 51, 182 + rl, 47, 4); bar(gg, T, 182, 57, 182 + rl, 53, 4)
    if wm >= 3 then for k = 0, 1 do solid(gg, T, { 128 + k * 8, 62, 128 + k * 8, 52, 134 + k * 8, 52, 134 + k * 8, 62 }) end end
  end
end

function A.ship(gg, x, y, w, shape_i, have)
  ship_draw(gg, x, y, w, shape_i, have)
end

-- the bounding box of a ship in art units
function A.ship_box(shape_i, have)
  local sh = SH[shape_i] or SH[1]
  local maxx = 88 + math.floor(250 * sh.len) + 52
  local miny = 62 - math.floor(34 * sh.fin)
  local function up(v) if v < miny then miny = v end end
  local ev, em = hv(have, 1)
  if ev == 1 and em >= 3 then up(34) end
  if hv(have, 3) then up(42) end
  local qv, qm = hv(have, 5)
  if qv == 1 then up(46) elseif qv == 2 then up(28) end
  local sv, sm = hv(have, 4)
  if sv == 2 then up(sm >= 2 and 16 or 20) end
  local bv = hv(have, 6)
  if bv == 1 then up(36) elseif bv == 2 then up(22) end
  local cv = hv(have, 2)
  return 0, miny - 2, maxx + 2, cv == 1 and 160 or (cv == 2 and 142 or 124)
end

-- draw a ship scaled to sit wholly inside the box, centred. Returns drawn width and the x it used.
function A.ship_fit(gg, x, y, w, h, shape_i, have, ax)
  local x0, y0, x1, y1 = A.ship_box(shape_i, have)
  local bw, bh = x1 - x0, y1 - y0
  local s = math.min(w / bw, h / bh)
  local dw = math.floor(bw * s)
  local ox = ax or (x + (w - dw) // 2)
  local oy = y + (h - math.floor(bh * s)) // 2
  ship_draw(gg, ox - x0 * s, oy - y0 * s, s * 400, shape_i, have)
  return dw, ox
end

A.wq, A.wring = wq, wring

-- a thin white frame inside a black panel
function A.frame(gg, x, y, w, h) wpoly(gg, { x + 4, y + 4, x + w - 4, y + 4, x + w - 4, y + h - 4, x + 4, y + h - 4 }, 1, true) end

-- a black field with white stars, for ships set against space
function A.space(gg, x, y, w, h, n, seed)
  gg:rect(x, y, w, h, BLACK)
  local rnd = (function() local v = ((seed or 1) % 30000) + 29; return function(m) v = (v * 171 + 11) % 30269; return v % m end end)()
  for _i = 1, n do gg:rect(x + 6 + rnd(math.max(1, w - 12)), y + 6 + rnd(math.max(1, h - 12)), 2, 2, WHITE) end
end

------------------------------------------------------------------ port scenes

local function lcg(seed)
  local v = (seed % 30000) + 17
  return function(n) v = (v * 171 + 11) % 30269; return v % n end
end


local function ring_sector(gg, T, cx, cy, r0, r1, a0, a1, step)
  local q = { cx + r0 * math.cos(a0), cy + r0 * math.sin(a0), cx + r1 * math.cos(a0), cy + r1 * math.sin(a0),
              cx + r1 * math.cos(a1), cy + r1 * math.sin(a1), cx + r0 * math.cos(a1), cy + r0 * math.sin(a1) }
  shape(gg, T, q, 1)
  hatch_poly(gg, T, q, 1, step)
end

-- a banner for a port inside a w x h frame at x, y. Hub: an orbital station with a docked ship.
-- Town: domes and low buildings on a landing field. Rock: an asteroid with a mining derrick.
function A.place_name(p)
  if p.extra == 1 then return 'gate' elseif p.extra == 2 then return 'settlement' elseif p.extra == 3 then return 'cache' end
  return p.kind .. '_' .. math.max(1, math.min(3, p.faction or 1))
end
function A.port(gg, x, y, w, h, kind, seed, shape_i, have, name)
  if name and w == 456 and SP.place(gg, x, y, name, h, shape_i or 1, have) then return end
  have = have or { true }
  local rnd = lcg(seed or 1)
  gg:rect(x, y, w, h, BLACK)
  local T = mk(x, y, 1)
  for _i = 1, 18 do gg:rect(x + 8 + rnd(w - 16), y + 8 + rnd(math.floor(h * 0.5)), 2, 2, WHITE) end
  local gy = h - 30
  if kind == 'hub' then
    local cx, cy, r1 = w * 0.36, h * 0.4, math.min(h * 0.34, 62)
    gg:circle(x + math.floor(cx), y + math.floor(cy), r1, WHITE)
    gg:circle(x + math.floor(cx), y + math.floor(cy), r1, { line_width = 3 })
    gg:circle(x + math.floor(cx), y + math.floor(cy), r1 - 14, { line_width = 2 })
    for k = 0, 3 do
      local a0 = math.pi * 0.25 + k * math.pi * 0.5
      ring_sector(gg, T, cx, cy, r1 - 14, r1, a0 - 0.5, a0 + 0.5, 4)
    end
    for k = 0, 7 do
      local an = k * math.pi / 4 + math.pi / 8
      stroke(gg, T, { cx, cy, cx + (r1 - 14) * math.cos(an), cy + (r1 - 14) * math.sin(an) }, 1)
    end
    gg:circle(x + math.floor(cx), y + math.floor(cy), 14, BLACK)
    for _i, sd in ipairs({ -1, 1 }) do
      local ax0, ax1 = cx + sd * r1, cx + sd * (r1 + 70)
      local arm = { math.min(ax0, ax1), cy - 7, math.max(ax0, ax1), cy - 7, math.max(ax0, ax1), cy + 7, math.min(ax0, ax1), cy + 7 }
      shape(gg, T, arm, 2); hatch_poly(gg, T, arm, 1, 4)
      local pnl = { ax1 - 8, cy - 34, ax1 + 8, cy - 34, ax1 + 8, cy + 34, ax1 - 8, cy + 34 }
      if sd > 0 then pnl = { ax1 - 8, cy - 34, ax1 + 8, cy - 34, ax1 + 8, cy + 34, ax1 - 8, cy + 34 } end
      shape(gg, T, pnl, 2); hatch_poly(gg, T, pnl, 2, 5)
    end
    A.ship_fit(gg, x + w - 214, y + h - 80, 170, 52, shape_i or 1, have)
  elseif kind == 'town' then
    local px = 12
    for i = 1, 4 do
      local bw, bh = 30 + rnd(22), 22 + rnd(24)
      if px + bw > w * 0.5 then break end
      shape(gg, T, { px, gy - bh, px + bw, gy - bh, px + bw, gy, px, gy }, 2)
      shape(gg, T, { px - 3, gy - bh, px + bw / 2, gy - bh - 12, px + bw + 3, gy - bh }, 2)
      gg:rect(x + px + 6, y + gy - bh + 9, 5, 6, { fill = true })
      px = px + bw + 8
    end
    for _i, d in ipairs({ { w * 0.62, 34 }, { w * 0.82, 50 } }) do
      local dome = {}
      for k = 0, 10 do local an = math.pi * k / 10; dome[#dome + 1] = d[1] - d[2] * math.cos(an); dome[#dome + 1] = gy - d[2] * math.sin(an) end
      shape(gg, T, dome, 2)
      hatch_poly(gg, T, dome, 1, 5)
      stroke(gg, T, { d[1], gy - d[2], d[1], gy - d[2] - 14 }, 1)
    end
    A.ship_fit(gg, x + 64, y + 10, 180, 56, shape_i or 1, have)
  else
    local rock = {}
    for k = 0, 13 do
      local an = math.pi * 2 * k / 14
      local rr = 1 + (rnd(12) - 6) / 100
      rock[#rock + 1] = w * 0.5 + w * 0.4 * rr * math.cos(an)
      rock[#rock + 1] = h * 0.66 + h * 0.26 * rr * math.sin(an)
    end
    shape(gg, T, rock, 2)
    hatch_poly(gg, T, { w * 0.5, h * 0.62, w * 0.88, h * 0.62, w * 0.8, h * 0.9, w * 0.5, h * 0.92 }, 1, 5)
    for _i = 1, 3 do gg:circle(math.floor(x + w * 0.2 + rnd(math.floor(w * 0.45))), math.floor(y + h * 0.62 + rnd(math.floor(h * 0.14))), 4 + rnd(7), { line_width = 1 }) end
    -- derrick: a lattice tower on top of the rock with a crane arm and a hanging load
    local bx, top = w * 0.5, h * 0.12
    local base = h * 0.42
    shape(gg, T, { bx - 22, base, bx - 6, top, bx + 6, top, bx + 22, base }, 2)
    stroke(gg, T, { bx - 18, base - 14, bx + 10, top + 22 }, 1)
    stroke(gg, T, { bx + 18, base - 14, bx - 10, top + 22 }, 1)
    stroke(gg, T, { bx - 12, base - 46, bx + 12, base - 46 }, 1)
    wpoly(gg, pts(T, { bx - 6, top, bx - 70, top + 16 }), 3, false)
    wpoly(gg, pts(T, { bx - 70, top + 16, bx - 70, top + 40 }), 2, false)
    shape(gg, T, { bx - 78, top + 40, bx - 62, top + 40, bx - 62, top + 54, bx - 78, top + 54 }, 2)
    -- ore cart and rail
    wpoly(gg, pts(T, { bx + 30, base + 6, bx + 120, base + 6 }), 2, false)
    local cart = { bx + 56, base - 14, bx + 92, base - 14, bx + 86, base + 2, bx + 62, base + 2 }
    shape(gg, T, cart, 2); hatch_poly(gg, T, cart, 1, 4)
    A.ship_fit(gg, x + w - 166, y + 28, 130, 56, shape_i or 1, have)
  end
  if kind == 'town' then gg:rect(x, y + gy, w, h - gy, WHITE); gg:line(x, y + gy, x + w, y + gy, { line_width = 2 }) end
end

------------------------------------------------------------------ event icons

function A.event_icon(gg, x, y, w, h, kind, shape_i, have, seed)
  if w == 456 and SP.meeting(gg, x, y, h, kind, kind == 'patrol' and 2 or 1, shape_i or 1, have or { true }, seed) then A.frame(gg, x, y, w, h); return end
  gg:rect(x, y, w, h, BLACK)
  local T = mk(x, y, 1)
  for k = 1, 16 do gg:rect(x + 8 + (k * 97 + (shape_i or 1) * 31) % (w - 16), y + 8 + (k * 53) % (h - 16), 2, 2, WHITE) end
  A.ship_fit(gg, x + 14, y + 16, 180, h - 32, shape_i or 1, have or { true })
  if kind == 'storm' then
    for k = 1, 4 do wring(gg, x + w - 90, y + h // 2, 14 * k, k % 2 == 1 and 2 or 1) end
    wpoly(gg, pts(T, { w - 100, h * 0.15, w - 112, h * 0.48, w - 92, h * 0.5, w - 106, h * 0.85 }), 3, false)
  elseif kind == 'raid' then
    local rw = { w - 150, h * 0.5, w - 100, h * 0.3, w - 30, h * 0.4, w - 30, h * 0.6, w - 100, h * 0.7 }
    shape(gg, T, rw, 2)
    hatch_poly(gg, T, rw, 2, 5)
    for k = 0, 2 do stroke(gg, T, { 190 + k * 36, h * 0.5 - 3, 206 + k * 36, h * 0.5 - 3 }, 2) end
  elseif kind == 'patrol' then
    local cu = { w - 150, h * 0.5, w - 90, h * 0.28, w - 24, h * 0.34, w - 24, h * 0.66, w - 90, h * 0.72 }
    local beam = { w - 150, h * 0.5, 175, h * 0.3, 175, h * 0.7 }
    hatch_poly(gg, T, beam, 1, 5)
    shape(gg, T, cu, 2)
    hatch_poly(gg, T, cu, 2, 5)
  else
    local a = { w - 140, h * 0.45, w - 90, h * 0.32, w - 70, h * 0.5, w - 110, h * 0.62 }
    local b = { w - 66, h * 0.58, w - 30, h * 0.5, w - 22, h * 0.7, w - 58, h * 0.74 }
    shape(gg, T, a, 2); hatch_poly(gg, T, a, 1, 4)
    shape(gg, T, b, 2); hatch_poly(gg, T, b, 2, 4)
    for k = 1, 5 do gg:rect(x + w - 150 + k * 22, math.floor(y + h * 0.2) + (k % 2) * 40, 3, 3, WHITE) end
  end
  wpoly(gg, { x + 4, y + 4, x + w - 4, y + 4, x + w - 4, y + h - 4, x + 4, y + h - 4 }, 1, true)
end

------------------------------------------------------------------ map

local function overlap(a, b) return a[1] < b[1] + b[3] and b[1] < a[1] + a[3] and a[2] < b[2] + b[4] and b[2] < a[2] + a[4] end

-- o: showall, font, loc (current system), sel (selected system), edge sel highlight
local WH = { fill = true, color = 0 }
local function wline(gg, x1, y1, x2, y2, w)
  local dx, dy = x2 - x1, y2 - y1
  local len = math.max(1, math.sqrt(dx * dx + dy * dy))
  local h = w / 2
  local ox, oy = -dy / len * h, dx / len * h
  local function f(v) return math.floor(v + 0.5) end
  gg:polygon({ f(x1 + ox), f(y1 + oy), f(x2 + ox), f(y2 + oy), f(x2 - ox), f(y2 - oy), f(x1 - ox), f(y1 - oy) }, WH)
end
local function ring(gg, cx, cy, r, th)
  gg:circle(cx, cy, r, WH)
  gg:circle(cx, cy, r - th, { fill = true })
end

local draw_map
-- the map zooms to fit what is known: the view scales and centres the known and rumored systems
local function map_view(m, o)
  local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
  for i, p in ipairs(m.sys) do
    if o.showall or m.known[i] or (o.rumor and o.rumor[i]) then
      x0, y0, x1, y1 = math.min(x0, p.x), math.min(y0, p.y), math.max(x1, p.x), math.max(y1, p.y)
    end
  end
  if x0 > x1 then return { s = 1, tx = 0, ty = 0 } end
  local bw, bh = math.max(1, x1 - x0), math.max(1, y1 - y0)
  local sc = math.min((436 - 210) / bw, (380 - 90) / bh, 2.2)
  if sc < 1 then sc = 1 end
  return { s = sc, tx = math.floor(218 - (x0 + x1) / 2 * sc), ty = math.floor(192 - (y0 + y1) / 2 * sc) }
end
-- screen point of system i, for taps: map origin plus the view
function A.map_pt(m, i, x, y)
  local v = m.view or { s = 1, tx = 0, ty = 0 }
  local p = m.sys[i]
  return x + v.tx + math.floor(p.x * v.s), y + v.ty + math.floor(p.y * v.s)
end

function A.map(gg, x, y, m, o)
  o = o or {}
  local v = map_view(m, o)
  m.view = v
  local sys = {}
  for i, p in ipairs(m.sys) do
    sys[i] = setmetatable({ x = v.tx + math.floor(p.x * v.s), y = v.ty + math.floor(p.y * v.s) }, { __index = p })
  end
  draw_map(gg, x, y, { sys = sys, edges = m.edges, known = m.known }, o)
end

-- the mark for a port that takes note payments: a black diamond
function A.paymark(gg, x, y)
  gg:polygon({ x, y - 6, x + 6, y, x, y + 6, x - 6, y }, { fill = true })
end

function draw_map(gg, x, y, m, o)
  o = o or {}
  local font = o.font
  gg:rect(x, y, 436, 380, { fill = true })
  local showall = o.showall
  for _i, e in ipairs(m.edges) do
    local a, b = m.sys[e.a], m.sys[e.b]
    if showall or (m.known[e.a] and m.known[e.b]) then
      local x1, y1, x2, y2 = x + a.x, y + a.y, x + b.x, y + b.y
      if e.type == 'raider' then
        local dx, dy = x2 - x1, y2 - y1
        local n = math.max(4, math.floor(math.sqrt(dx * dx + dy * dy) / 12))
        for k = 0, n - 1, 2 do
          wline(gg, x1 + dx * k // n, y1 + dy * k // n, x1 + dx * (k + 1) // n, y1 + dy * (k + 1) // n, 2)
        end
      else
        wline(gg, x1, y1, x2, y2, e.type == 'patrol' and 4 or 2)
      end
      if o.loc and o.sel and ((e.a == o.loc and e.b == o.sel) or (e.b == o.loc and e.a == o.sel)) then
        local dx, dy = x2 - x1, y2 - y1
        local len = math.max(1, math.sqrt(dx * dx + dy * dy))
        local ox, oy = math.floor(-dy / len * 5 + 0.5), math.floor(dx / len * 5 + 0.5)
        wline(gg, x1 + ox, y1 + oy, x2 + ox, y2 + oy, 2)
        wline(gg, x1 - ox, y1 - oy, x2 - ox, y2 - oy, 2)
      end
      if e.storm then ring(gg, (x1 + x2) // 2, (y1 + y2) // 2, 10, 3) end
    end
  end
  local boxes = {}
  local function rad(p) return p.kind == 'hub' and 11 or (p.kind == 'town' and 8 or 5) end
  for i, p in ipairs(m.sys) do
    local r = rad(p)
    boxes[#boxes + 1] = { x + p.x - r - 6, y + p.y - r - 6, 2 * r + 12, 2 * r + 12 }
  end
  for i, p in ipairs(m.sys) do
    local known = m.known[i]
    local cx, cy = x + p.x, y + p.y
    if known or showall then
      local r = rad(p)
      if p.kind == 'hub' then ring(gg, cx, cy, r + 5, 2) end
      if i == o.sel then ring(gg, cx, cy, r + 10, 3) end
      ring(gg, cx, cy, r, 2)
      if o.pay and (p.kind == 'hub' or p.faction == 1) then
        local mx, my = cx + r + 6, cy + r + 6
        if p.kind == 'hub' then mx, my = mx + 4, my + 4 end
        gg:polygon({ mx, my - 7, mx + 7, my, mx, my + 7, mx - 7, my }, WH)
        gg:polygon({ mx, my - 4, mx + 4, my, mx, my + 4, mx - 4, my }, { fill = true })
      end
      if i == o.loc then
        gg:circle(cx, cy, r - 4, WH)
        gg:polygon({ cx, cy - r - 5, cx - 6, cy - r - 17, cx + 6, cy - r - 17 }, WH)
      end
    elseif o.rumor and o.rumor[i] then
      -- a rumored system: a broken ring, named with a question mark
      for k = 0, 5 do
        local a0 = k * 1.047
        wq(gg, cx + math.floor(math.cos(a0) * 8), cy + math.floor(math.sin(a0) * 8), cx + math.floor(math.cos(a0 + 0.6) * 8), cy + math.floor(math.sin(a0 + 0.6) * 8), 2)
      end
      if i == o.sel then ring(gg, cx, cy, 16, 3) end
    elseif cx > x + 3 and cx < x + 433 and cy > y + 3 and cy < y + 377 then
      gg:circle(cx, cy, 2, WH)
    end
    if known and o.visited and o.visited[i] and i ~= o.loc then gg:circle(cx, cy, 2, WH) end
  end
  -- labels: score many candidate spots (nodes, other labels, lanes, map edge) and take the best
  local order = {}
  for i, p in ipairs(m.sys) do if m.known[i] or (o.rumor and o.rumor[i]) then order[#order + 1] = i end end
  local pri = function(i)
    if i == o.loc then return 0 elseif i == o.sel then return 1 end
    local k = m.sys[i].kind
    return k == 'hub' and 2 or (k == 'town' and 3 or 4)
  end
  table.sort(order, function(a, b) if pri(a) ~= pri(b) then return pri(a) < pri(b) end return a < b end)
  local lh = (kit and kit.line_h and kit.line_h('small')) or 20
  local segs = {}
  for _i, e in ipairs(m.edges) do
    if showall or (m.known[e.a] and m.known[e.b]) then
      local a, b = m.sys[e.a], m.sys[e.b]
      segs[#segs + 1] = { x + a.x, y + a.y, x + b.x, y + b.y }
    end
  end
  local function seg_hits(box, sg)
    local n = 8
    for t = 0, n do
      local px = sg[1] + (sg[3] - sg[1]) * t // n
      local py = sg[2] + (sg[4] - sg[2]) * t // n
      if px >= box[1] and px <= box[1] + box[3] and py >= box[2] and py <= box[2] + box[4] then return true end
    end
    return false
  end
  local function width_of(nm)
    return math.floor((kit and kit.width and font) and kit.width(font, nm) or #nm * 9)
  end
  local function best_spot(i, nm)
    local p = m.sys[i]
    local r = rad(p)
    local tw = width_of(nm)
    local cx, cy = x + p.x, y + p.y
    local up = r + 6 + (i == o.loc and 12 or 0)
    local dn = r + 6
    local spots = {
      { cx - tw // 2, cy + dn }, { cx - tw // 2, cy - up - lh },
      { cx + r + 7, cy - lh // 2 }, { cx - r - 7 - tw, cy - lh // 2 },
      { cx + r + 3, cy + dn - 4 }, { cx - r - 3 - tw, cy + dn - 4 },
      { cx + r + 3, cy - up - lh + 4 }, { cx - r - 3 - tw, cy - up - lh + 4 },
      { cx - tw // 2, cy + dn + lh - 2 }, { cx - tw // 2, cy - up - 2 * lh + 2 },
      { cx + r + 7, cy + 2 }, { cx - r - 7 - tw, cy + 2 },
      { cx + r + 7, cy - lh - 2 }, { cx - r - 7 - tw, cy - lh - 2 },
    }
    local bestsc, best = 1e9, nil
    for j, sp in ipairs(spots) do
      local bx = math.floor(sp[1])
      local by = math.floor(sp[2])
      -- a label above or below its port may slide sideways to stay on the map
      if j == 1 or j == 2 or j == 9 or j == 10 then bx = math.max(x + 3, math.min(bx, x + 433 - tw)) end
      local box = { bx - 2, by, tw + 4, lh }
      local sc = (j - 1) * 4
      if bx < x + 3 or bx + tw > x + 433 or by < y + 3 or by + lh > y + 377 then sc = sc + 2000 end
      for _q, b in ipairs(boxes) do
        if not (b[1] == cx - r - 6 and b[2] == cy - r - 6) and overlap(box, b) then sc = sc + 1000 end
      end
      for _q, sg in ipairs(segs) do
        if seg_hits(box, sg) then sc = sc + 60 end
      end
      if sc < bestsc then bestsc, best = sc, { bx, by, box } end
    end
    return bestsc, best
  end
  for _k, i in ipairs(order) do
    local nm = m.sys[i].name .. ((not m.known[i]) and ' ?' or '')
    local sc, pick = best_spot(i, nm)
    if sc >= 1000 then
      -- shorten the name and try again
      for _n, lim in ipairs({ 12, 10, 8, 7, 6, 5, 4 }) do
        local short = (kit and kit.short) and kit.short(nm, lim) or nm
        local sc2, pick2 = best_spot(i, short)
        if sc2 < sc then sc, pick, nm = sc2, pick2, short end
        if sc < 1000 then break end
      end
    end
    boxes[#boxes + 1] = pick[3]
    gg:rect(pick[3][1], pick[3][2], pick[3][3], pick[3][4], { fill = true, color = 0 })
    gg:text(pick[1], pick[2], nm, { font = font })
  end
end


------------------------------------------------------------------ ship to ship

-- enemy hulls, facing left, in a 200 by 100 box
local function enemy_draw(gg, x0, y0, s, idx)
  if SP.enemy(gg, x0 - 2, y0 + math.floor(50 * s) - (s < 0.8 and 28 or 60), idx, s < 0.8 and { w = 86, h = 57 } or nil) then return end
  local T = mk(x0, y0, s)
  local lw = 2
  if idx == 1 then
    local hull = { 0, 52, 26, 40, 60, 36, 80, 22, 104, 18, 98, 34, 150, 32, 172, 22, 196, 26, 186, 50, 196, 74, 172, 78, 150, 68, 98, 66, 104, 82, 80, 78, 60, 64, 26, 62 }
    shape(gg, T, hull, lw)
    local p1, p2 = { 120, 38, 142, 38, 142, 52, 120, 52 }, { 62, 46, 84, 46, 84, 58, 62, 58 }
    shape(gg, T, p1, 1); hatch_poly(gg, T, p1, 2, 4)
    shape(gg, T, p2, 1); hatch_poly(gg, T, p2, 1, 4)
    hatch_poly(gg, T, { 98, 66, 150, 68, 172, 78, 104, 82 }, 1, 5)
    solid(gg, T, { 28, 46, 46, 44, 46, 52, 30, 52 })
    stroke(gg, T, { 26, 40, 8, 34 }, 2); stroke(gg, T, { 26, 62, 8, 68 }, 2)
    for k = 0, 2 do dot(gg, T, 156 + k * 12, 60, 2, true) end
  elseif idx == 2 then
    local fa, fb = { 128, 30, 156, 10, 176, 10, 170, 32 }, { 128, 70, 156, 90, 176, 90, 170, 68 }
    shape(gg, T, fa, lw); hatch_poly(gg, T, fa, 1, 5)
    shape(gg, T, fb, lw); hatch_poly(gg, T, fb, 2, 5)
    local hull = { 0, 50, 50, 34, 140, 28, 194, 34, 194, 66, 140, 72, 50, 66 }
    shape(gg, T, hull, lw)
    solid(gg, T, { 70, 44, 160, 42, 160, 50, 70, 52 })
    solid(gg, T, { 22, 46, 42, 41, 42, 49, 24, 51 })
    hatch_poly(gg, T, { 50, 58, 194, 58, 194, 66, 140, 72, 50, 66 }, 2, 5)
    local bx, by = T(112, 30)
    gg:circle(bx, by, math.max(3, math.floor(6 * s)), WHITE); gg:circle(bx, by, math.max(3, math.floor(6 * s)), { line_width = 2 })
    A.star(gg, select(1, T(100, 62)), select(2, T(100, 62)), math.max(4, math.floor(7 * s)), math.max(2, math.floor(3 * s)))
  elseif idx == 3 then
    for k = 0, 2 do shape(gg, T, { 58 + k * 18, 22, 64 + k * 18, 6, 72 + k * 18, 22 }, 1) end
    local hull = { 0, 46, 28, 40, 48, 22, 104, 18, 124, 30, 196, 32, 196, 68, 124, 70, 104, 82, 48, 78, 28, 60, 0, 54 }
    shape(gg, T, hull, lw)
    hatch_poly(gg, T, hull, 1, 4)
    hatch_poly(gg, T, { 48, 22, 104, 18, 124, 30, 196, 32, 196, 68, 124, 70, 104, 82, 48, 78 }, 2, 6)
    local sig = { 84, 36, 98, 50, 84, 64, 70, 50 }
    shape(gg, T, sig, 2); solid(gg, T, { 84, 44, 90, 50, 84, 56, 78, 50 })
    stroke(gg, T, { 28, 40, 2, 34 }, 3); stroke(gg, T, { 28, 60, 2, 66 }, 3)
    solid(gg, T, { 10, 46, 24, 44, 24, 56, 10, 54 })
  else
    local tur = { 92, 20, 92, 6, 122, 6, 126, 20 }
    shape(gg, T, tur, lw); hatch_poly(gg, T, tur, 2, 4)
    stroke(gg, T, { 92, 12, 66, 12 }, 3)
    local hull = { 8, 32, 36, 18, 172, 18, 196, 32, 196, 68, 172, 82, 36, 82, 8, 68 }
    shape(gg, T, hull, lw)
    for k = 0, 2 do stroke(gg, T, { 64 + k * 40, 18, 64 + k * 40, 82 }, 1) end
    hatch_poly(gg, T, { 36, 62, 172, 62, 172, 82, 36, 82 }, 2, 5)
    solid(gg, T, { 16, 44, 36, 44, 36, 56, 16, 56 })
    for k = 0, 3 do dot(gg, T, 74 + k * 40, 26, 2, true) end
  end
end

local function burst(gg, cx, cy, R, n)
  n = n or 8
  local p, q = {}, {}
  for k = 0, 2 * n - 1 do
    local ang = math.pi * k / n + 0.3
    local r = (k % 2 == 0) and R or R * 0.45
    p[#p + 1] = ipt(cx + r * math.cos(ang)); p[#p + 1] = ipt(cy + r * math.sin(ang))
    q[#q + 1] = ipt(cx + r * 0.5 * math.cos(ang)); q[#q + 1] = ipt(cy + r * 0.5 * math.sin(ang))
  end
  gg:polygon(p, WHITE); gg:polygon(p, { line_width = 2 })
  gg:polygon(q, BLACK)
  gg:circle(cx, cy, math.max(2, R // 6), WHITE)
end
A.burst = burst

-- dashed white line, for tracers
local function dashed(gg, x1, y1, x2, y2, w, on, off)
  local dx, dy = x2 - x1, y2 - y1
  local len = math.sqrt(dx * dx + dy * dy)
  if len < 1 then return end
  local ux, uy = dx / len, dy / len
  local t = 0
  while t < len do
    local e = math.min(len, t + on)
    wq(gg, ipt(x1 + ux * t), ipt(y1 + uy * t), ipt(x1 + ux * e), ipt(y1 + uy * e), w)
    t = e + off
  end
end

-- dashed arc of an ellipse, angles in degrees, 0 pointing right
local function arc(gg, cx, cy, rx, ry, a0, a1, w, dashes)
  local n = dashes or 9
  local step = (a1 - a0) / n
  for k = 0, n - 1 do
    local s0, s1 = math.rad(a0 + k * step), math.rad(a0 + k * step + step * 0.62)
    wq(gg, ipt(cx + rx * math.cos(s0)), ipt(cy + ry * math.sin(s0)), ipt(cx + rx * math.cos(s1)), ipt(cy + ry * math.sin(s1)), w)
  end
end

local function cracks(gg, cx, cy, rx, ry, n, salt)
  local v = salt * 7 + 3
  local function r(m) v = (v * 171 + 11) % 30269; return v % m end
  for k = 1, n do
    local x, y = cx - rx + r(2 * rx), cy - ry + r(2 * ry)
    local l = { x, y }
    for j = 1, 3 do x = x + 6 + r(8); y = y + r(13) - 6; l[#l + 1] = x; l[#l + 1] = y end
    gg:polyline(l, { line_width = 2 })
  end
end

local function smoke(gg, x, y, dir)
  for k = 0, 2 do
    local r = 6 + k * 3
    local cx, cy = x + dir * k * 14, y - k * 12
    gg:circle(cx, cy, r, WHITE); gg:circle(cx, cy, r, { line_width = 1 })
    gg:line(cx - r // 2, cy + r // 3, cx + r // 3, cy - r // 2, { line_width = 1 })
  end
end

local function speed(gg, x, y, dir, n)
  for k = 0, (n or 4) - 1 do
    local yy = y - 30 + k * 20
    local x0 = x + dir * (4 + (k % 2) * 14)
    wq(gg, x0, yy, x0 + dir * (26 + (k % 3) * 10), yy, 2)
  end
end

local function waves(gg, cx, cy, dir)
  for k = 1, 3 do arc(gg, cx, cy, 10 + k * 12, 10 + k * 12, dir > 0 and -40 or 140, dir > 0 and 40 or 220, 2, 3) end
end

local function corners(gg, x0, y0, x1, y1, len)
  wpoly(gg, { x0, y0 + len, x0, y0, x0 + len, y0 }, 2, false)
  wpoly(gg, { x1 - len, y0, x1, y0, x1, y0 + len }, 2, false)
  wpoly(gg, { x0, y1 - len, x0, y1, x0 + len, y1 }, 2, false)
  wpoly(gg, { x1 - len, y1, x1, y1, x1, y1 - len }, 2, false)
end

-- white tag with black text; align 0 left, 1 centre, 2 right
local function tag(gg, x, y, s, align)
  if not s or s == '' then return end
  local f = kit.font('small')
  local tw = kit.width(f, s)
  local lx = align == 1 and x - (tw + 12) // 2 or (align == 2 and x - tw - 12 or x)
  gg:rect(lx, y, tw + 12, 24, WHITE); gg:rect(lx, y, tw + 12, 24, { line_width = 1 })
  gg:text(lx + 6, y + 2, s, { font = f })
end
A.tag = tag

local function hullbar(gg, x, y, w, v, mx, right)
  wpoly(gg, { x, y, x + w, y, x + w, y + 8, x, y + 8 }, 1, true)
  local f = mx > 0 and math.max(0, (w - 4) * v // mx) or 0
  if f > 0 then gg:rect(right and (x + w - 2 - f) or (x + 2), y + 2, f, 5, WHITE) end
end

-- the battle viewport. o: shape, have, en, ph, pmax, eh, emax, sh, es, fx, FX, done, pev, eev, brace,
-- charged, dis, tl, tr (status tags), sl, sr (bottom tags), fl, fr (effect tags), seed
function A.battle(gg, x, y, w, h, o)
  A.space(gg, x, y, w, h, 26, o.seed)
  local F, fx = o.FX, o.fx or { s = 0, k = 0 }
  local mine, theirs = fx.s == 1, fx.s == 2
  local cy = y + 112
  -- player ship
  local fled, lost, won, gone = o.done == 'fled', o.done == 'lose', o.done == 'win', o.done == 'draw'
  local pdy = (o.pev or 0) > 0 and -14 or 0
  local dw, ox
  if fled then
    ox = x + 16
    dw = SP.ship_small(gg, ox, y + 90, o.shape, o.have, { w = 88, h = 52 })
    if not dw then dw, ox = A.ship_fit(gg, x + 16, y + 96, 80, 40, o.shape, o.have) end
    for k = 0, 2 do wq(gg, ox + dw + 6, y + 104 + k * 12, x + 200 + k * 30, y + 104 + k * 12, 2) end
  else
    ox = x + 14
    dw = SP.ship_small(gg, ox, y + 51 + pdy, o.shape, o.have)
    if not dw then dw, ox = A.ship_fit(gg, x + 14, y + 56 + pdy, 190, 112, o.shape, o.have) end
  end
  local pcx, pcy = ox + dw // 2, cy + pdy
  local nose = ox + dw - 4
  if not fled then
    local fr = o.ph / math.max(1, o.pmax)
    if fr <= 0.67 then cracks(gg, pcx, pcy, dw // 3, 16, fr <= 0.34 and 4 or 2, 1) end
    if fr <= 0.34 then smoke(gg, ox + 24, pcy - 20, 1) end
    if pdy ~= 0 then speed(gg, ox - 4, pcy, -1, 4) end
    if (o.brace or 0) > 0 then corners(gg, ox - 8, pcy - 52, ox + dw + 8, pcy + 52, 14) end
    if o.dis and o.dis ~= '' then for k = 0, 1 do local sx = pcx - 20 + k * 34; gg:polyline({ sx, pcy - 8, sx + 6, pcy - 2, sx + 2, pcy + 2, sx + 9, pcy + 9 }, { line_width = 2 }) end end
  end
  -- enemy ship
  local es = 0.9
  local ex0, ey0 = x + w - 14 - 180, y + 67
  if (o.eev or 0) > 0 then ey0 = ey0 + 12 end
  if gone then es = 0.42; ex0, ey0 = x + w - 104, y + 92 end
  local ew, eh = math.floor(200 * es), math.floor(100 * es)
  local ecx, ecy = ex0 + ew // 2, ey0 + eh // 2
  local enose = ex0 + 4
  if won then
    for k = 1, 6 do
      local a = k * 1.05
      local px, py = ecx + math.floor(math.cos(a) * 66), ecy + math.floor(math.sin(a) * 34)
      gg:polygon({ px, py, px + 12, py - 6, px + 16, py + 6, px + 4, py + 10 }, WHITE)
      gg:polygon({ px, py, px + 12, py - 6, px + 16, py + 6, px + 4, py + 10 }, { line_width = 1 })
    end
    burst(gg, ecx - 30, ecy - 6, 30, 9); burst(gg, ecx + 26, ecy + 10, 24, 8); burst(gg, ecx, ecy - 14, 18, 7)
  else
    enemy_draw(gg, ex0, ey0, es, o.en)
    if gone then for k = 0, 2 do wq(gg, ex0 - 10 - k * 30, ey0 + 10 + k * 10, ex0 - 40 - k * 30, ey0 + 10 + k * 10, 2) end
    else
      local fr = o.eh / math.max(1, o.emax)
      if fr <= 0.67 then cracks(gg, ecx, ecy, ew // 3, 14, fr <= 0.34 and 4 or 2, o.en + 4) end
      if fr <= 0.34 then smoke(gg, ex0 + ew - 26, ecy - 20, -1) end
      if (o.eev or 0) > 0 then speed(gg, ex0 + ew + 4, ecy, 1, 3) end
      if o.charged then
        local nx = enose
        for k = 0, 3 do local a = math.rad(150 + k * 20); wq(gg, ipt(nx + math.cos(a) * 34), ipt(ecy + math.sin(a) * 34), ipt(nx + math.cos(a) * 14), ipt(ecy + math.sin(a) * 14), 2) end
        wring(gg, nx, ecy, 8, 2)
      end
    end
  end
  -- shields: dashed arcs on the side facing the other ship, more rings for more charge
  if not fled and not lost then
    local rx, ry = dw // 2 + 16, 60
    for k = 1, math.min(3, ((o.sh or 0) + 1) // 2) do arc(gg, pcx, pcy, rx + (k - 1) * 7, ry + (k - 1) * 7, -62, 62, k == 1 and 2 or 1, 8) end
    if mine and (fx.k == F.shield or fx.k == F.harden or fx.k == F.reflect) then arc(gg, pcx, pcy, rx, ry, 70, 290, 1, 14) end
    if mine and fx.k == F.harden then arc(gg, pcx, pcy, rx + 4, ry + 4, -62, 62, 4, 5) end
  end
  if not won and not gone then
    local rx, ry = ew // 2 + 14, 54
    for k = 1, math.min(3, ((o.es or 0) + 1) // 2) do arc(gg, ecx, ecy, rx + (k - 1) * 7, ry + (k - 1) * 7, 118, 242, k == 1 and 2 or 1, 8) end
  end
  -- what just happened
  local k = fx.k
  if (k == F.shot or k == F.broadside) and not fled then
    local gx, gy, tx, ty, srx
    if mine then gx, gy, tx, ty, srx = nose, pcy, ecx - 10, ecy, ecx - (ew // 2 + 14)
    else gx, gy, tx, ty, srx = enose, ecy, pcx + 10, pcy, pcx + dw // 2 + 16 end
    local wd = (fx.c == 1) and 4 or 2
    local offs = k == F.broadside and { -10, 10 } or { 0 }
    for _i, oy in ipairs(offs) do
      local ty2 = ty + oy
      if fx.h == 0 then
        local mx = mine and (x + w - 24) or (x + 24)
        dashed(gg, gx, gy + oy, mx, ty2 - 64, wd, 12, 7)
      elseif fx.d == 0 and fx.a > 0 then
        dashed(gg, gx, gy + oy, srx, ty2, wd, 12, 7)
      else
        dashed(gg, gx, gy + oy, tx, ty2, wd, 12, 7)
      end
    end
    burst(gg, gx, gy, 9, 6)
    if fx.h == 1 then
      if fx.d == 0 and fx.a > 0 then
        burst(gg, srx, ty, 12, 6)
        arc(gg, mine and ecx or pcx, mine and ecy or pcy, mine and (ew // 2 + 14) or (dw // 2 + 16), mine and 54 or 60, mine and 160 or -20, mine and 200 or 20, 4, 3)
      elseif not won and not lost then
        burst(gg, tx, ty, fx.c == 1 and 24 or 17, 8)
      end
    end
  elseif k == F.scan and mine then
    waves(gg, nose + 6, pcy, 1)
    if fx.h == 1 then corners(gg, ex0 - 6, ey0 - 6, ex0 + ew + 6, ey0 + eh + 6, 16) end
  elseif (k == F.talk or k == F.jam) and mine then waves(gg, nose + 6, pcy, 1)
  elseif k == F.stun and theirs and not won then
    for j = 0, 2 do local sx = ecx - 40 + j * 34; gg:polyline({ sx, ecy - 14, sx + 8, ecy - 4, sx + 2, ecy + 2, sx + 10, ecy + 12 }, { line_width = 2 }) end
  elseif k == F.stim and mine then
    local px, py = pcx, y + 52; wq(gg, px - 8, py, px + 8, py, 4); wq(gg, px, py - 8, px, py + 8, 4)
  elseif k == F.hail and theirs then waves(gg, enose - 6, ecy, -1)
  elseif (k == F.patch and mine) or (k == F.repair and theirs) then
    local cx2 = mine and pcx or ecx
    for j = 0, 1 do local px, py = cx2 - 30 + j * 50, y + 52 + j * 8; wq(gg, px - 8, py, px + 8, py, 4); wq(gg, px, py - 8, px, py + 8, 4) end
  elseif k == F.flee and mine and fx.h == 0 then speed(gg, ox - 4, pcy, -1, 4)
  elseif k == F.surr and mine then
    local fx0, fy0 = pcx, pcy - 46
    wq(gg, fx0, fy0, fx0, fy0 - 34, 2)
    gg:polygon({ fx0 + 1, fy0 - 34, fx0 + 26, fy0 - 28, fx0 + 1, fy0 - 20 }, WHITE)
  end
  if lost then
    burst(gg, pcx - 24, pcy, 28, 9); burst(gg, pcx + 22, pcy + 8, 20, 7); burst(gg, pcx, pcy - 16, 14, 6)
  end
  -- readouts on white tags
  tag(gg, x + 10, y + 10, o.tl, 0)
  tag(gg, x + w - 10, y + 10, o.tr, 2)
  hullbar(gg, x + 10, y + 40, 150, o.ph, o.pmax, false)
  hullbar(gg, x + w - 160, y + 40, 150, won and 0 or o.eh, o.emax, true)
  tag(gg, math.max(x + 70, math.min(x + w // 2 - 60, pcx)), y + 172, o.fl, 1)
  tag(gg, math.min(x + w - 70, math.max(x + w // 2 + 60, ecx)), y + 172, o.fr, 1)
  tag(gg, x + 10, y + h - 32, o.sl, 0)
  tag(gg, x + w - 10, y + h - 32, o.sr, 2)
  A.frame(gg, x, y, w, h)
end


A.enemy = enemy_draw
A.fxp = { burst = burst, dashed = dashed, arc = arc, cracks = cracks, smoke = smoke, speed = speed, waves = waves, corners = corners, wring = wring, wq = wq }

------------------------------------------------------------------ module close ups

-- a module drawn large in a 100 by 100 box, white on black, one design per model,
-- with each mark adding visible hardware. v 0 draws an empty mounting bracket.
function A.module(gg, x, y, size, slot, v, m)
  if size == 126 and SP.module(gg, x, y, slot, v, m) then return end
  local T = mk(x, y, size / 100)
  local lw = 2
  local function box(x0, y0, x1, y1) return { x0, y0, x1, y0, x1, y1, x0, y1 } end
  -- every module sits on the same deck bracket
  local deck = { 6, 88, 94, 88, 90, 96, 10, 96 }
  shape(gg, T, deck, lw); hatch_poly(gg, T, deck, 1, 3)
  for k = 0, 3 do dot(gg, T, 18 + k * 21, 92, 2, true) end
  if v == 0 then
    local br = { 24, 88, 24, 60, 32, 60, 32, 80, 68, 80, 68, 60, 76, 60, 76, 88 }
    shape(gg, T, br, lw)
    for k = 0, 2 do dot(gg, T, 36 + k * 14, 84, 2, false) end
    bar(gg, T, 40, 40, 60, 60, 3); bar(gg, T, 60, 40, 40, 60, 3)
    return
  end
  if slot == 1 and v == 1 then
    -- Stovepipe Drive: a firebox, a flared bell and a smokestack
    if m >= 3 then local s2 = box(48, 14, 58, 44); shape(gg, T, s2, lw); hatch_poly(gg, T, s2, 2, 4); shape(gg, T, box(45, 10, 61, 14), lw) end
    local st = box(28, 20, 40, 44); shape(gg, T, st, lw); hatch_poly(gg, T, st, 2, 4)
    shape(gg, T, box(25, 15, 43, 20), lw)
    local fb = box(14, 44, 66, 86); shape(gg, T, fb, lw); hatch_poly(gg, T, { 14, 70, 66, 70, 66, 86, 14, 86 }, 1, 4)
    solid(gg, T, box(24, 52, 40, 62))
    local bell = { 66, 50, 92, 36, 92, 86, 66, 78 }; shape(gg, T, bell, lw); hatch_poly(gg, T, bell, 2, 5)
    if m >= 2 then stroke(gg, T, { 74, 46, 74, 82 }, 3); stroke(gg, T, { 83, 41, 83, 84 }, 3) end
    if m >= 3 then dot(gg, T, 34, 9, 4, false); dot(gg, T, 40, 3, 3, false) end
  elseif slot == 1 then
    -- Ion Drive: a coil block feeding a ring nozzle
    if m >= 2 then wring(gg, select(1, T(66, 60)), select(2, T(66, 60)), math.floor(34 * size / 100), 2) end
    local blk = box(8, 42, 40, 86); shape(gg, T, blk, lw); hatch_poly(gg, T, blk, 1, 5)
    for k = 0, m - 1 do solid(gg, T, box(12 + k * 9, 46, 17 + k * 9, 82)) end
    shape(gg, T, box(38, 56, 48, 66), lw)
    dot(gg, T, 66, 60, 26, false); dot(gg, T, 66, 60, 16, true); dot(gg, T, 66, 60, 8, false)
    if m >= 3 then for k = 0, 3 do local a = k * math.pi / 2 + math.pi / 4; stroke(gg, T, { 66 + math.floor(math.cos(a) * 28), 60 + math.floor(math.sin(a) * 28), 66 + math.floor(math.cos(a) * 38), 60 + math.floor(math.sin(a) * 38) }, 3) end end
  elseif slot == 2 and v == 1 then
    -- Tank pods: one more pod with each mark, strapped, then piped together
    local n = 1 + m
    local pw = 80 // n
    for k = 0, n - 1 do
      local px = 10 + k * pw
      local pod = box(px + 2, 24, px + pw - 2, 86)
      shape(gg, T, pod, lw); hatch_poly(gg, T, pod, (k % 2) + 1, 5)
      shape(gg, T, box(px + 5, 18, px + pw - 5, 24), lw)
      if m >= 2 then stroke(gg, T, { px, 54, px + pw, 54 }, 3) end
    end
    if m >= 3 then for k = 0, n - 1 do bar(gg, T, 10 + k * pw + pw // 2, 12, 10 + k * pw + pw // 2, 18, 3) end; bar(gg, T, 12, 12, 88, 12, 5) end
  elseif slot == 2 then
    -- Smuggler hold: a plain crate with a false bottom
    local cr = box(14, 30, 86, 86); shape(gg, T, cr, lw)
    for k = 1, 3 do stroke(gg, T, { 14 + k * 18, 30, 14 + k * 18, 66 }, 1) end
    shape(gg, T, { 10, 30, 90, 30, 86, 22, 14, 22 }, lw)
    local fb = box(14, 66, 86, 86); hatch_poly(gg, T, fb, 2, 3)
    stroke(gg, T, { 14, 66, 86, 66 }, 2)
    if m >= 2 then shape(gg, T, box(44, 40, 56, 52), lw); dot(gg, T, 50, 38, 5, false); dot(gg, T, 50, 46, 2, true) end
    if m >= 3 then hatch_poly(gg, T, fb, 1, 3); for k = 0, 3 do dot(gg, T, 20 + k * 20, 34, 2, true) end end
  elseif slot == 3 and v == 1 then
    -- Ion Cannon: a domed turret, coils added at Mk II, twin barrels at Mk III
    shape(gg, T, { 18, 86, 22, 70, 62, 70, 66, 86 }, lw)
    local dome = { 24, 70, 28, 50, 40, 42, 52, 50, 56, 70 }; shape(gg, T, dome, lw); hatch_poly(gg, T, dome, 2, 4)
    if m >= 3 then bar(gg, T, 54, 64, 94, 54, 7) end
    bar(gg, T, 52, 56, 94, 44, 7)
    if m >= 2 then for k = 0, 1 do local bx = 66 + k * 12; solid(gg, T, { bx, 47, bx + 5, 46, bx + 6, 56 + (m >= 3 and 8 or 0), bx + 1, 57 + (m >= 3 and 8 or 0) }) end end
    dot(gg, T, 40, 58, 4, true)
  elseif slot == 3 then
    -- Rail Gun: a low wedge mount with long twin rails, braced, then capacitor fed
    shape(gg, T, { 10, 86, 14, 72, 56, 72, 60, 86 }, lw)
    local body = { 12, 72, 18, 58, 50, 58, 56, 72 }; shape(gg, T, body, lw); hatch_poly(gg, T, body, 1, 4)
    local rl = 28 + 6 * m
    if m >= 2 then for k = 1, 2 do local bx = 50 + rl * k // 3; bar(gg, T, bx, 54, bx, 66, 3) end end
    bar(gg, T, 50, 60, 50 + rl, 54, 4); bar(gg, T, 50, 68, 50 + rl, 62, 4)
    if m >= 3 then for k = 0, 2 do local c = box(16 + k * 12, 44, 24 + k * 12, 58); shape(gg, T, c, 1); solid(gg, T, box(16 + k * 12, 44, 24 + k * 12, 48)) end end
  elseif slot == 4 and v == 1 then
    -- Patchwork Plating: overlapping riveted plates, another layer each mark
    for k = 0, m do
      local py = 70 - k * 18
      local pl = { 14 + k * 6, py, 86 - k * 6, py, 82 - k * 6, py + 18, 18 + k * 6, py + 18 }
      shape(gg, T, pl, lw); hatch_poly(gg, T, pl, (k % 2) + 1, 4)
      dot(gg, T, 22 + k * 6, py + 5, 2, true); dot(gg, T, 78 - k * 6, py + 5, 2, true)
    end
    stroke(gg, T, { 30, 72, 40, 84 }, 3)
  elseif slot == 4 then
    -- Deflector Mesh: a meshed dish on a mast, emitter rings growing with the mark
    bar(gg, T, 50, 88, 50, 50, 6)
    shape(gg, T, box(40, 74, 60, 88), lw)
    local dish = { 14, 30, 86, 30, 70, 50, 30, 50 }
    shape(gg, T, dish, lw); hatch_poly(gg, T, dish, 1, 6); hatch_poly(gg, T, dish, 2, 6)
    bar(gg, T, 50, 30, 50, 18, 3)
    local cx, cy = T(50, 14)
    for k = m, 1, -1 do wring(gg, cx, cy, math.floor((4 + k * 6) * size / 100), 1) end
    dot(gg, T, 50, 14, 4, false)
  elseif slot == 5 and v == 1 then
    -- Six bunks: stacked bunks, more rows each mark, a reading lamp at Mk III
    shape(gg, T, box(14, 20, 86, 88), lw)
    local n = 1 + m
    local bh = 66 // n
    for k = 0, n - 1 do
      local by = 24 + k * bh
      local mat = box(18, by + bh - 12, 82, by + bh - 4)
      shape(gg, T, mat, 1); hatch_poly(gg, T, mat, 1, 3)
      shape(gg, T, box(20, by + bh - 18, 32, by + bh - 12), 1)
    end
    if m >= 3 then bar(gg, T, 76, 20, 76, 28, 2); dot(gg, T, 76, 31, 3, false) end
  elseif slot == 5 then
    -- Mess hall: a table with mugs and a galley stove, benches and a lamp later
    local st = box(72, 40, 90, 88); shape(gg, T, st, lw); hatch_poly(gg, T, st, 2, 4)
    shape(gg, T, box(77, 12, 85, 40), lw)
    shape(gg, T, box(8, 56, 68, 62), lw)
    stroke(gg, T, { 14, 62, 14, 88 }, 2); stroke(gg, T, { 62, 62, 62, 88 }, 2)
    for k = 0, m do shape(gg, T, box(14 + k * 14, 46, 22 + k * 14, 56), 1) end
    if m >= 2 then local b = box(10, 74, 66, 79); shape(gg, T, b, 1); hatch_poly(gg, T, b, 1, 3) end
    if m >= 3 then bar(gg, T, 38, 6, 38, 22, 2); dot(gg, T, 38, 26, 5, false) end
  elseif slot == 6 and v == 1 then
    -- Cracked canopy: cracked at Mk I, taped at Mk II, reframed with an antenna at Mk III
    shape(gg, T, box(10, 70, 90, 88), lw); hatch_poly(gg, T, box(10, 70, 90, 88), 1, 4)
    local dome = { 14, 70, 18, 50, 30, 36, 50, 30, 70, 36, 82, 50, 86, 70 }
    shape(gg, T, dome, lw)
    solid(gg, T, { 26, 66, 30, 52, 40, 44, 50, 42, 50, 66 })
    if m == 1 then stroke(gg, T, { 54, 32, 60, 44, 56, 52, 64, 62 }, 2); stroke(gg, T, { 60, 44, 70, 48 }, 1)
    elseif m == 2 then
      stroke(gg, T, { 54, 32, 60, 44, 56, 52, 64, 62 }, 1)
      stroke(gg, T, { 52, 38, 68, 54 }, 5); stroke(gg, T, { 68, 38, 52, 54 }, 5)
    else
      stroke(gg, T, { 50, 30, 50, 70 }, 2); stroke(gg, T, { 30, 36, 34, 70 }, 2); stroke(gg, T, { 70, 36, 66, 70 }, 2)
      bar(gg, T, 70, 36, 82, 8, 3); bar(gg, T, 74, 18, 86, 22, 3)
    end
  else
    -- Long range array: a lattice mast with dishes, a second mast and beacon at Mk III
    bar(gg, T, 40, 88, 40, 14, 6)
    for k = 0, 4 do stroke(gg, T, { 38, 82 - k * 14, 42, 76 - k * 14 }, 1) end
    local function dish(dx, dy, r)
      local d = { dx - r, dy, dx + r, dy, dx + r // 2, dy + 8, dx - r // 2, dy + 8 }
      shape(gg, T, d, lw); hatch_poly(gg, T, d, 2, 3)
    end
    dish(40, 18, 18)
    if m >= 2 then dish(40, 46, 13) end
    if m >= 3 then bar(gg, T, 74, 88, 74, 40, 5); dish(74, 40, 11); dot(gg, T, 40, 10, 4, false) end
  end
end


------------------------------------------------------------------ episode scenes

-- scenes for episodes, white objects on a black field like every viewport
function A.scene(gg, x, y, w, h, kind, seed, shape_i, have)
  if w == 456 and SP.place(gg, x, y, kind, h, kind ~= 'cantina' and shape_i or nil, have) then gg:rect(x, y, w, h, { line_width = 3 }); return end
  local T = mk(x, y, 1)
  if kind == 'cantina' then
    gg:rect(x, y, w, h, BLACK)
    -- lamps on cords
    for k = 0, 2 do
      local lx = 70 + k * 150
      bar(gg, T, lx, 0, lx, 22, 2)
      shape(gg, T, { lx - 14, 34, lx - 8, 22, lx + 8, 22, lx + 14, 34 }, 2)
      for j = 0, 2 do wq(gg, x + lx - 10 + j * 10, y + 40, x + lx - 14 + j * 14, y + 50, 1) end
    end
    -- shelf of bottles
    bar(gg, T, 20, 62, w - 20, 62, 4)
    for k = 0, 15 do
      local bx = 30 + k * 26
      if bx + 10 < w - 20 then
        local bh = 14 + (k * 7 % 9)
        shape(gg, T, { bx, 60, bx, 60 - bh + 6, bx + 3, 60 - bh, bx + 7, 60 - bh, bx + 10, 60 - bh + 6, bx + 10, 60 }, 1)
        if k % 3 == 0 then hatch_poly(gg, T, { bx, 60, bx, 50, bx + 10, 50, bx + 10, 60 }, 1, 3) end
      end
    end
    -- the counter, a drinker and stools
    local ct = { 10, 82, w - 10, 82, w - 10, 92, 10, 92 }
    shape(gg, T, ct, 2)
    local fr = { 20, 92, w - 20, 92, w - 20, h - 6, 20, h - 6 }
    shape(gg, T, fr, 2); hatch_poly(gg, T, fr, 2, 6)
    local fx = 300
    shape(gg, T, { fx - 16, 82, fx - 12, 60, fx + 12, 60, fx + 16, 82 }, 2)
    dot(gg, T, fx, 50, 10, false)
    shape(gg, T, { fx - 13, 44, fx + 13, 44, fx + 8, 38, fx - 8, 38 }, 1)
    shape(gg, T, { fx + 22, 82, fx + 22, 72, fx + 30, 72, fx + 30, 82 }, 1)
  elseif kind == 'gate' then
    A.space(gg, x, y, w, h, 24, seed)
    local cx, cy, r = x + w // 2 + 40, y + h // 2, h // 2 - 12
    for k = 0, 9 do
      if k ~= 3 and k ~= 7 then
        local a0, a1 = k * 0.628, k * 0.628 + 0.5
        local p = { math.floor(cx + math.cos(a0) * r), math.floor(cy + math.sin(a0) * r),
                    math.floor(cx + math.cos(a1) * r), math.floor(cy + math.sin(a1) * r),
                    math.floor(cx + math.cos(a1) * (r - 14)), math.floor(cy + math.sin(a1) * (r - 14)),
                    math.floor(cx + math.cos(a0) * (r - 14)), math.floor(cy + math.sin(a0) * (r - 14)) }
        gg:polygon(p, WHITE); gg:polygon(p, { line_width = 2 })
        if k % 2 == 0 then gg:line(p[1], p[2], p[5], p[6], { line_width = 1 }) end
      end
    end
    for k = 0, 2 do local a = 2.0 + k * 0.25; local dx, dy = math.floor(cx + math.cos(a) * (r + 18 + k * 8)), math.floor(cy + math.sin(a) * (r + 10)); gg:polygon({ dx, dy, dx + 8, dy - 3, dx + 6, dy + 5 }, WHITE) end
    wring(gg, cx, cy, 6, 2)
  elseif kind == 'settlement' then
    A.space(gg, x, y, w, 70, 16, seed)
    gg:rect(x, y + 70, w, h - 70, BLACK)
    local gr = { 0, 84, 90, 78, 200, 82, 320, 76, w, 80, w, h, 0, h }
    shape(gg, T, gr, 2); hatch_poly(gg, T, { 0, 100, w, 100, w, h, 0, h }, 1, 6)
    for k = 0, 2 do
      local dx, r = 90 + k * 120, 26 - k * 4
      local d = {}
      for j = 0, 8 do local a = math.pi + j * math.pi / 8; d[#d + 1] = dx + math.floor(math.cos(a) * r); d[#d + 1] = 84 + math.floor(math.sin(a) * r) end
      shape(gg, T, d, 2)
      solid(gg, T, { dx - 4, 84, dx - 4, 74, dx + 4, 74, dx + 4, 84 })
      hatch_poly(gg, T, d, 2, 5)
    end
    for k = 0, 2 do dot(gg, T, 340 + k * 14, 50 - k * 14, 6 + k * 3, false) end
    bar(gg, T, 330, 84, 330, 56, 6)
  elseif kind == 'cache' then
    A.space(gg, x, y, w, h, 26, seed)
    local rk = { 150, 96, 170, 50, 230, 30, 300, 40, 330, 80, 310, 108, 240, 116, 180, 112 }
    shape(gg, T, rk, 2); hatch_poly(gg, T, rk, 1, 5)
    local hatch = { 228, 66, 262, 62, 266, 88, 232, 92 }
    shape(gg, T, hatch, 2)
    stroke(gg, T, { 232, 77, 264, 75 }, 1)
    dot(gg, T, 247, 70, 3, true)
    bar(gg, T, 290, 44, 300, 18, 3)
    wring(gg, x + 300, y + 14, 6, 2)
  end
  A.frame(gg, x, y, w, h)
end

return A
