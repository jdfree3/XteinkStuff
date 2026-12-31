-- Rim Art Test: a Hauler built from stacked layers of rendered art, with timings on screen.
local SP = require('sprites')
local W, H = kit.W, kit.H
local VERSION = '0.1.0'
local WHITE = { fill = true, color = 0 }
local SLOT = { 'Engine', 'Cargo', 'Weapons', 'Shields', 'Quarters', 'Bridge' }
local MODEL = {
  { 'Stovepipe Drive', 'Ion Drive' }, { 'Tank pods', 'Smuggler hold' }, { 'Ion Cannon', 'Rail Gun' },
  { 'Patchwork Plating', 'Deflector Mesh' }, { 'Six bunks', 'Mess hall' }, { 'Cracked canopy', 'Long range array' },
}
local MK = { 'Mk I', 'Mk II', 'Mk III' }
local ENEMY = { 'Raider Vulture', 'Patrol Cutter', 'Reaver Gunship', 'Ariati Enforcer' }

local S = { mods = {}, sel = 1, view = 'ship', enemy = 3, seed = 7, worst = 0, changes = 0 }
for i = 1, 6 do S.mods[i] = { i == 1 and 1 or 0, 1 } end
local ERR = nil
local T = { 0, 0, 0 }

-- pictures: one per part of the viewport, rebuilt only when its key changes. A replaced picture is
-- released at the start of the frame after the one that stopped drawing it.
local pic, dead = {}, {}
local function picture(slot, key, build)
  local p = pic[slot]
  if p and p.key == key then return p.img end
  pcall(function() ctx.budget:extend() end)
  local t0 = kit.now_ms() or 0
  SP.read, SP.build, SP.decode = 0, 0, 0
  local img = build()
  T[1], T[2], T[3] = T[1] + SP.read, T[2] + SP.build, T[3] + SP.decode
  T.total = T.total + (kit.now_ms() or 0) - t0
  if p then dead[#dead + 1] = p.img end
  pic[slot] = { key = key, img = img }
  return img
end
local function release_dead()
  for _i, im in ipairs(dead) do pcall(function() im:release() end) end
  dead = {}
end

local function shipkey()
  local k = {}
  for i = 1, 6 do local m = S.mods[i]; k[i] = m[1] == 0 and '0' or (m[1] .. m[2]) end
  return table.concat(k, '.')
end
local function ship_img(size, w)
  return picture('ship' .. size, shipkey(), function()
    local cv, cw, h = SP.ship(size, S.mods)
    return SP.image(cv, cw, h, w)
  end)
end
local function flat_img(slot, name, w)
  return picture(slot, name, function() local s = SP.get(name); return SP.image(s.b, s.w, s.h, w) end)
end

-- the redraw pattern from Chess 0.5.0: ask again from a timer until a frame was drawn
local ASKED, DRAWN = 0, 0
local function invalidate() pcall(function() ctx:invalidate() end) end
local function refresh()
  ASKED = ASKED + 1
  local n, tries = ASKED, 0
  invalidate()
  local function again()
    if n ~= ASKED or DRAWN >= n then return end
    tries = tries + 1
    invalidate()
    if tries < 8 then pcall(function() ctx:after(80, again) end) end
  end
  pcall(function() ctx:after(200, again) end)
end

------------------------------------------------------------------ drawing
local VY = 52
local ROW0, ROWH = 294, 50
local BY = 700
local function text(gg, x, y, s, f, w) gg:text(x, y, w and kit.fit and kit.fit(kit.font(f), s, w) or s, { font = kit.font(f) }) end
local function center(gg, x, y, w, s, f) local fo = kit.font(f); gg:text(x + (w - kit.width(fo, s)) // 2, y, s, { font = fo }) end
local function tag(gg, x, y, s)
  local f = kit.font('small'); local w = kit.width(f, s) + 14
  gg:rect(x, y, w, 26, WHITE); gg:text(x + 7, y + 3, s, { font = f })
  return w
end
local function frame(gg, x, y, w, h)
  gg:rect(x, y, w, 2, WHITE); gg:rect(x, y + h - 2, w, 2, WHITE); gg:rect(x, y, 2, h, WHITE); gg:rect(x + w - 2, y, 2, h, WHITE)
end
local function stars(gg, x, y, w, h, n)
  for i = 1, n do gg:rect(x + 8 + (i * 157 + 31) % (w - 16), y + 8 + (i * i * 37 + i * 71) % (h - 16), 2, 2, WHITE)
  end
end

local function draw(gg)
  T[1], T[2], T[3], T.total = 0, 0, 0, 0
  text(gg, 14, 12, 'Rim Art Test', 'medium')
  local vh = S.view == 'ship' and 172 or 232
  gg:rect(12, VY, W - 24, vh, { fill = true })
  stars(gg, 12, VY, W - 24, vh, 26)
  local shown
  if S.view == 'ship' then
    gg:image(ship_img('L', 300), 16, VY + 8)
    local m = S.mods[S.sel]
    frame(gg, 326, VY + 6, 136, 160)
    gg:image(flat_img('mod', m[1] == 0 and 'M000' or ('M' .. S.sel .. m[1] .. m[2]), 126), 331, VY + 8)
    local s = m[1] == 0 and 'Empty' or MK[m[2]]
    local f = kit.font('small')
    tag(gg, 394 - (kit.width(f, s) + 14) // 2, VY + 136, s)
    shown = (m[1] == 0 and (SLOT[S.sel] .. ', empty') or (MODEL[S.sel][m[1]] .. ' ' .. MK[m[2]]))
    text(gg, 14, VY + 182, shown, 'medium')
    text(gg, 14, VY + 212, 'Tap the picture to pick another slot.', 'small')
  else
    gg:image(ship_img('S', 190), 18, VY + 48)
    gg:image(flat_img('enemy', 'E' .. S.enemy, 182), 276, VY + 50)
    tag(gg, 22, VY + 12, 'Your Hauler')
    local f = kit.font('small')
    tag(gg, W - 22 - kit.width(f, ENEMY[S.enemy]) - 14, VY + 12, ENEMY[S.enemy])
    tag(gg, 22, VY + 196, 'Tap here for the next enemy')
  end
  for i = 1, 6 do
    local y, m = ROW0 + (i - 1) * ROWH, S.mods[i]
    local sel = S.view == 'ship' and i == S.sel
    text(gg, 14, y + 12, SLOT[i], 'small')
    gg:rect(118, y, 252, ROWH - 6, { line_width = sel and 3 or 1 })
    text(gg, 128, y + 12, m[1] == 0 and 'Empty' or MODEL[i][m[1]], 'small')
    if m[1] > 0 then
      gg:rect(378, y, 88, ROWH - 6, { line_width = sel and 3 or 1 })
      center(gg, 378, y + 12, 88, MK[m[2]], 'small')
    end
  end
  if T.total > 0 then S.last = { T[1], T[2], T[3], T.total }; S.changes = S.changes + 1; if S.changes > 1 and T.total > S.worst then S.worst = T.total end end
  local l = S.last or { 0, 0, 0, 0 }
  gg:line(12, 598, W - 12, 598, { line_width = 1 })
  text(gg, 14, 606, 'Last picture change: ' .. l[4] .. ' ms', 'small')
  text(gg, 14, 632, 'Read ' .. l[1] .. ', build ' .. l[2] .. ', show ' .. l[3] .. ' ms', 'small')
  text(gg, 14, 658, 'Slowest after the first: ' .. S.worst .. ' ms', 'small')
  local bw = (W - 24 - 20) // 3
  for i, s in ipairs({ S.view == 'ship' and 'Combat view' or 'Ship view', 'Random ship', 'Strip bare' }) do
    local x = 12 + (i - 1) * (bw + 10)
    gg:rect(x, BY, bw, 56, { line_width = 2 }); center(gg, x, BY + 18, bw, s, 'small')
  end
  local f = kit.font('small'); gg:text(W - 14 - kit.width(f, 'v' .. VERSION), 772, 'v' .. VERSION, { font = f })
end

local function rnd(n) S.seed = (S.seed * 1103 + 12345) % 65536; return (S.seed // 16) % n end
-- returns true when something changed
local function tap(x, y)
  if y >= BY and y < BY + 56 then
    if x < W // 3 then S.view = S.view == 'ship' and 'combat' or 'ship'
    elseif x < 2 * W // 3 then for i = 1, 6 do S.mods[i] = { 1 + rnd(2), 1 + rnd(3) } end
    else for i = 1, 6 do S.mods[i] = { 0, 1 } end end
    return true
  end
  if y >= VY and y < VY + 232 then
    if S.view == 'combat' then S.enemy = S.enemy % 4 + 1 else S.sel = S.sel % 6 + 1 end
    return true
  end
  local i = (y - ROW0) // ROWH + 1
  if y >= ROW0 and i <= 6 then
    local m = S.mods[i]
    if x >= 374 then if m[1] == 0 then return false end; m[2] = m[2] % 3 + 1
    else m[1] = (m[1] + 1) % 3 end
    S.sel = i
    return true
  end
  return false
end

function on_draw(c, gg)
  if not gg then return end
  local n = ASKED
  local ok, e = pcall(function() release_dead(); gg:clear(0); draw(gg) end)
  if not ok then ERR = tostring(e) end
  if ERR then pcall(function() gg:text(8, 684, kit.short('ERR ' .. ERR, 60), { font = kit.font('small') }) end) end
  DRAWN = n
end

function on_input(c, ev)
  if type(ev) ~= 'table' then return false end
  if ev.type == 'key' then return false end
  if ev.type == 'pointer' and ev.phase == 'up' then
    local ok, ch = pcall(tap, ev.x or 0, ev.y or 0)
    if not ok then ERR = tostring(ch) end
    if ch then refresh() end
  end
  return true
end

function on_load(c) end
function on_leave()
  release_dead()
  for _k, p in pairs(pic) do pcall(function() p.img:release() end) end
  pic = {}
end

if rawget(_G, '__TEST') then __TEST.api = { S = S, SP = SP, tap = tap, err = function() return ERR end } end
