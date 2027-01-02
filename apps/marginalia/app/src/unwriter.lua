-- The Unwriter over the page (0.15.0): with every change of the fight page it has moved. Ten heads (turned, tilted, bowed, looking
-- at different places), six places for each hand and two sets of rays for each of the six sizes, put together here. The next
-- picture is made while this one is being looked at, so a tap only has to lay it down; a tap that comes sooner finds it as it was.
local L = require('layer')
local M = {}
local HEADS = { 'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j' }
-- where the hands stand: left, right (art/ink/unwriter.py, hand_at)
local HANDS = { { 'a', 107, 294, 92 }, { 'b', 66, 335, 92 }, { 'c', 122, 279, 92 }, { 'd', 115, 277, 50 }, { 'e', 106, 295, 92 }, { 'f', 113, 279, 50 } }
local st = {}                                                     -- the fight, what its page showed, the picture now and the next one
-- its own dice, so that nothing in the fight depends on them
local dice = 1
local function roll(n) dice = (dice * 75 + 74) % 65537; return dice % n end

-- the next pose: another head, at least one hand elsewhere, the other rays
local function pose(size)
  local o = st.cur and st.cur.pose
  if not o then return { size = size, ray = 1, h = 1, l = 1, r = 1 } end      -- the first time it looks straight at you
  local p = { size = size, ray = 1 - o.ray, l = o.l, r = o.r, h = (o.h + roll(#HEADS - 1)) % #HEADS + 1 }
  local w = roll(3)
  if w < 2 then p.l = (o.l + roll(#HANDS - 1)) % #HANDS + 1 end
  if w > 0 then p.r = (o.r + roll(#HANDS - 1)) % #HANDS + 1 end
  return p
end

local function part(name, x, y, w, h)                             -- black where it stands, then white what is white in it
  L.sprite(name .. 'm', x, y)
  L.invert(x, y, w, h); L.sprite(name .. 'w', x, y); L.invert(x, y, w, h)
end
local function names(p)
  return 'unw_rays' .. p.size .. (p.ray == 0 and 'a' or 'b'), 'unw_h' .. HEADS[p.h], 'unw_l' .. HANDS[p.l][1], 'unw_r' .. HANDS[p.r][1]
end
local function make(p)
  local rays, head, left, right = names(p)
  local s = L.scene(6, function()
    L.sprite(rays, 0, 0)
    part(head, 176, 36, 128, 120)
    for i, n in ipairs({ left, right }) do
      local q = HANDS[i == 1 and p.l or p.r]
      if q[4] == 50 then part(n, q[1 + i], 50, 88, 96) else part(n, q[1 + i], 92, 78, 84) end
    end
    L.wipe(8, 41, 126, 74); L.wipe(352, 41, 122, 74)               -- its health and what it will do are written here and then turned over
  end)
  if s then s.name = rays .. head .. left .. right; s.pose = p end
  return s
end

-- makes the next picture a little after this frame, and then what the page writes over it, in small steps; a new frame cancels it
function M.ahead(F, size)
  if st.F ~= F then st = { F = F } end
  local tok = {}
  st.tok = tok
  local p, step = nil, st.nxt and 4 or 0
  local function go()
    if st.tok ~= tok then return end
    step = step + 1
    if step < 5 then
      p = p or pose(size)
      local rays, head, left, right = names(p)
      if step == 1 then L.ready(rays)
      elseif step < 4 then for _, n in ipairs(step == 2 and { head } or { left, right }) do L.ready(n .. 'm'); L.ready(n .. 'w') end
      else st.nxt = make(p) end
    else
      if st.nxt and st.cur then L.prepaint(st.nxt) end
      return
    end
    ctx:after(40, function() pcall(go) end)
  end
  pcall(function() ctx:after(260, function() pcall(go) end) end)
end
function M.still(F) st.tok = nil; if st.F and st.F ~= F then st = {} end end      -- a new frame has begun

-- lays it under the page. sig: what the page shows; when that has changed, so has the Unwriter
function M.draw(F, size, sig)
  if st.F ~= F then st = { F = F } end
  if sig ~= st.sig then
    st.sig = sig
    if st.nxt then st.cur, st.nxt = st.nxt, nil end
  end
  if not st.cur then st.cur = make(pose(size)) end
  if st.cur then L.under(st.cur) end
  M.ahead(F, size)
end
function M.away() st.sig = nil end                                -- it is out of sight: when you look again, it has moved
function M.now() return st.cur, st.nxt end                        -- for the tests
return M
