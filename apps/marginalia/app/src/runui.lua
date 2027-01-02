-- Milestone 2 screens: a Volume I run. The Volume map, the reward page, the Reliquary, the Candle,
-- the Pedlar, Marginal Notes, the deck (view and picks), the run menu and the end of the run.
-- The rules are in run.lua; this file only draws S.run (X) and calls Run.* on taps. ui.lua passes
-- its drawing helpers in K (RU.init) and routes the 'run' screen here.
local D = require('data')
local Run = require('run')
local C = require('combat')
local M = require('meta')
local Lore = require('lore')
local RU = {}
local K, S, L, V, A
local W = 480

function RU.init(k)
  K = k; S = k.S; L = k.L; V = k.V; A = k.A
end

local ROMAN = { 'I', 'II', 'III' }
function RU.where(X)
  local f = X.floor or 0
  if f == 0 then return ROMAN[X.volume or 1] end
  if f > Run.floors(X) then return ROMAN[X.volume or 1] .. ' · B' end
  return ROMAN[X.volume or 1] .. ' · ' .. f
end

local NODE = {
  S = { 'Skirmish', '1 to 3 common foes. Leaf, a card from 3, sometimes a Vial.' },
  E = { 'Elite', 'A hard fight. A relic, more leaf and better cards.' },
  N = { 'Marginal Note', 'An event page with 2 or 3 choices. About 1 in 4 hides a fight.' },
  C = { 'Candle', 'Rest to heal 30 percent of your health, or Revise a card.' },
  P = { 'Pedlar', 'Buy cards, relics and Vials, or pay to remove a card.' },
  T = { 'Reliquary', 'A free relic.' },
}
RU.NODE = NODE

------------------------------------------------------------------ the bar on every run page
-- the bar is 38 px high like the one of a fight: where you are, then 18 px words with their icons. skip: the shop shows the
-- leaf itself
local HEAD = 38
local function head(X, skip)
  local wide = (X.volume or 1) == 3 or X.leaf > 99                         -- a full bar stands a little closer
  local x = 10 + K.text(10, 7, 'Vol. ' .. RU.where(X), 20, { bold = true }) + (wide and 10 or 14)
  local function item(icon, t)
    L.sprite(icon, x, icon == 'b_relic' and 9 or 10); x = x + (icon == 'b_relic' and 24 or 20)
    x = x + K.text(x, 8, t, 18) + (wide and 9 or 12)
  end
  item('i_heart', X.hp .. '/' .. X.max)
  if not skip then item('i_leaf', tostring(X.leaf)) end
  local vx = x
  item('i_vial', #X.vials .. '/' .. D.VIAL_SLOTS)
  K.hit(vx - 6, 0, x - vx, HEAD, function() S.rv = { kind = 'relics' } end)
  local rx = x
  item('b_relic', tostring(#X.relics))
  K.hit(rx - 6, 0, x - rx, HEAD, function() S.rv = { kind = 'relics' } end, nil, 'Relics')
  local dx = x
  item('i_deck', tostring(#X.deck))
  K.hit(dx - 6, 0, x - dx, HEAD, function() S.rv = { kind = 'deck', mode = 'view', page = 1 } end)
  L.sprite('b_menu', 446, 8)
  if not skip then K.line(8, 37, W - 16, 2) end
  K.hit(426, 0, 54, HEAD, function() S.rv = { kind = 'menu' } end)
end
RU.head = head

-- a framed row of text with an optional button on the right
-- a framed row of text with an optional button on the right; grows to fit; returns its height
local function row(y, h, s, btn, fn, strong, size)
  local bw = btn and (L.width(btn, 20, true) + 28) or 0
  local th = K.rich(32, y + 8, s, size or 18, 410 - bw, nil, 21)
  h = math.max(h, th + 16)
  K.vec(function(gg) V.rect(gg, 20, y, 440, h, 1) end)
  if btn then K.button(452 - bw, y + (h - 36) // 2, bw, 36, btn, fn, strong, 20) end
  return h
end

-- a relic's picture, and a framed row with it on the left (0.10.0)
local function relic_pic(k, x, y) L.sprite(L.sprite_size('rl_' .. k) and 'rl_' .. k or 'relic64', x, y) end
local function relic_row(y, k, btn, fn, strong)
  local rd = D.RELICS[k]
  local bw = btn and (L.width(btn, 20, true) + 28) or 0
  local th = K.rich(98, y + 8, '*' .. rd.name .. ':* ' .. rd.text, 18, 344 - bw, nil, 21)
  local h = math.max(76, th + 16)
  relic_pic(k, 26, y + (h - 58) // 2)
  K.vec(function(gg) V.rect(gg, 20, y, 440, h, 1) end)
  if btn then K.button(452 - bw, y + (h - 36) // 2, bw, 36, btn, fn, strong, 20) end
  return h
end

------------------------------------------------------------------ the map
-- the map shows 8 floors at a time; MB is the lowest floor shown (set each frame by draw_map)
local MB = 1
local VIS = 8
local function node_pos(X, id)
  if id == 'boss' then return 240, 122 end
  local n = X.map.nodes[id]
  return n.x, n.y + (MB - 1) * 68
end
local function shown(X, id)
  if id == 'boss' then return MB + VIS - 1 >= Run.floors(X) end
  local f = X.map.nodes[id].f
  return f >= MB and f < MB + VIS
end
-- the lowest floor shown: the window follows you (your floor at the bottom, the next ones above it)
-- and S.mscroll moves it by whole floors to look ahead or back
local function map_base(X)
  local n = Run.floors(X)
  local cur = (X.at and X.at ~= 'boss' and X.map.nodes[X.at]) and X.map.nodes[X.at].f or 1
  local b = math.max(1, math.min(cur, n - VIS + 1))
  return math.max(1, math.min(b + (S.mscroll or 0), n - VIS + 1))
end
-- where a page is on screen now (for tests), or nil when it is scrolled out of view
function RU.node_screen(id)
  local X = S.run
  MB = map_base(X)
  if not shown(X, id) then return nil end
  return node_pos(X, id)
end
function RU.scroll_map(d)
  local X = S.run
  if not (X and X.phase == 'map') then return false end
  local before = map_base(X)
  S.mscroll = (S.mscroll or 0) + d
  local after = map_base(X)
  S.mscroll = S.mscroll - (before + d - after)     -- do not run past either end
  return after ~= before
end

-- a path drawn like a quill trail: it leaves a page heading up and arrives heading up (a soft S on
-- the diagonals), with a slow wobble whose shape comes from the two ends, so it is the same every frame
local function trail(gg, x1, y1, r1, x2, y2, r2, lw, seed)
  local k = math.abs(y2 - y1) * 0.5
  local ax, ay, bx, by = x1, y1 - k, x2, y2 + k
  local amp = 2 + seed % 3
  local ph = (seed % 7) * 0.9
  local pts = {}
  local n = 18
  for i = 0, n do
    local t = i / n
    local u = 1 - t
    local px = u * u * u * x1 + 3 * u * u * t * ax + 3 * u * t * t * bx + t * t * t * x2
    local py = u * u * u * y1 + 3 * u * u * t * ay + 3 * u * t * t * by + t * t * t * y2
    local w = math.sin(t * math.pi * 2 + ph) * amp * math.sin(t * math.pi)
    px = px + w
    local d1 = math.sqrt((px - x1) ^ 2 + (py - y1) ^ 2)
    local d2 = math.sqrt((px - x2) ^ 2 + (py - y2) ^ 2)
    if d1 > r1 and d2 > r2 then pts[#pts + 1] = math.floor(px + 0.5); pts[#pts + 1] = math.floor(py + 0.5) end
  end
  if #pts >= 4 then gg:polyline(pts, { line_width = lw }) end
end

local function draw_map(X)
  head(X)
  local vol = X.volume or 1
  K.center(0, W, 50, 'Volume ' .. D.ROMAN[vol] .. ' · ' .. D.VOL_NAME[vol], 20)
  local reach = Run.reachable(X)
  local path = X.path or {}
  local onpath = {}
  for i, id in ipairs(path) do onpath[id] = i end
  local nf = Run.floors(X)
  MB = map_base(X)
  local top = MB + VIS - 1 >= nf
  -- the boss at the top, from the start
  local boss = D.BOSS[X.boss]
  L.sprite('lane_' .. X.boss, 192, 74)
  K.rich(300, 100, '*' .. boss.name .. '*, ' .. boss.hp .. ' health' .. (boss.note and (', ' .. boss.note) or ''), 18, 170, nil, 21)
  if not top then K.say(8, 76, (nf - (MB + VIS - 1)) .. ' more ' .. ((nf - (MB + VIS - 1)) == 1 and 'floor' or 'floors') .. ' above', 18) end
  -- paths, then nodes; a path to a floor out of view is a short trail toward the edge
  local edges = {}
  for _, id in ipairs(X.map.order) do
    local n = X.map.nodes[id]
    for _, nx in ipairs(n.next) do edges[#edges + 1] = { id, nx } end
    if n.f == nf then edges[#edges + 1] = { id, 'boss' } end
  end
  K.vec(function(gg)
    for _, e in ipairs(edges) do
      local a, b = shown(X, e[1]), shown(X, e[2])
      local x1, y1 = node_pos(X, e[1])
      local x2, y2 = node_pos(X, e[2])
      local walked = onpath[e[1]] and onpath[e[2]] and onpath[e[2]] == onpath[e[1]] + 1
      local sd = (type(e[1]) == 'number' and e[1] or 0) * 7 + (type(e[2]) == 'number' and e[2] or 3)
      if a and b then
        trail(gg, x1, y1, 21, x2, y2, e[2] == 'boss' and 52 or 21, walked and 3 or 1, sd)
      elseif a then gg:line(x1, y1 - 21, x1 + (x2 - x1) * 0.25, y1 - 40, { line_width = walked and 3 or 1 })
      elseif b then gg:line(x2, y2 + 21, x2 + (x1 - x2) * 0.25, y2 + 40, { line_width = walked and 3 or 1 }) end
    end
  end)
  for f = MB, math.min(nf, MB + VIS - 1) do K.text(8, 668 - (f - MB) * 68 - 10, tostring(f), 18) end
  -- look ahead and back, by four floors (a swipe does the same)
  if not top then K.button(6, 104, 52, 36, 'Up', function() RU.scroll_map(4) end, false, 18) end
  if MB > 1 then K.button(64, 104, 52, 36, 'Down', function() RU.scroll_map(-4) end, false, 18) end
  for _, id in ipairs(X.map.order) do
    local n = X.map.nodes[id]
    if not shown(X, id) then goto continue end
    local x, y = node_pos(X, id)
    if reach[id] then L.sprite('node_ring', x - 27, y - 27) end
    L.sprite('node_' .. n.t, x - 20, y - 20)
    local nid = id
    if onpath[id] then K.vec(function(gg) gg:circle(x, y, 21, { line_width = 3 }) end) end
    if S.msel == id then K.vec(function(gg) gg:circle(x, y, 26, { line_width = 3 }); gg:circle(x, y, 30, { line_width = 1 }) end) end
    K.hit(x - 30, y - 30, 60, 60, function()
      if reach[nid] and S.msel == nid then S.msel = nil; RU.enter(X, nid) else S.msel = nid end
    end, function() S.msel = nid end)
    ::continue::
  end
  if reach.boss then
    K.vec(function(gg) gg:circle(240, 122, 56, { line_width = 2 }) end)
  end
  K.hit(180, 66, 120, 112, function()
    if reach.boss and S.msel == 'boss' then S.msel = nil; RU.enter(X, 'boss') else S.msel = 'boss' end
  end, function() S.msel = 'boss' end)
  if S.msel == 'boss' then K.vec(function(gg) gg:circle(240, 122, 60, { line_width = 3 }) end) end
  -- what the chosen page holds
  K.vec(function(gg) V.line(gg, 0, 704, W, 704, 1) end)
  local sel = S.msel
  if sel then
    local name, desc
    if sel == 'boss' then name, desc = 'Boss', boss.name .. ', ' .. boss.hp .. ' health' .. (boss.note and (', ' .. boss.note) or '') .. '. Beat it to finish Volume ' .. D.ROMAN[vol] .. (vol == 3 and ' and the run.' or '.')
    else
      local n = X.map.nodes[sel]
      if n then
        name, desc = NODE[n.t][1], NODE[n.t][2]
        if n.t == 'N' and Run.owned(X, 'reading_lamp') then desc = 'An event page with 2 or 3 choices. Your Reading Lamp shows it holds no fight.' end
      end
    end
    if name then
      local can = reach[sel]
      K.rich(10, 712, '*' .. name .. ':* ' .. desc, 18, can and 330 or 460, nil, 21)
      if can then K.button(350, 716, 120, 50, 'Go', function() S.msel = nil; RU.enter(X, sel) end, true)
      else K.say(10, 760, 'Not on your path from here.', 18) end
    end
  else
    K.text(10, 712, 'Choose your next page.', 20, { bold = true })
    K.rich(10, 738, 'Tap a ringed page, then Go. Hold any page to read it.', 18, 460, nil, 21)
  end
end

function RU.enter(X, id)
  S.mscroll = 0
  if Run.enter(X, id) then
    X.path = X.path or {}
    X.path[#X.path + 1] = id
    S.rsel = nil
    if X.phase == 'combat' then
      S.fight = X.fight
      S.sel, S.view, S.vsel = nil, nil, nil
      if X.fight.kind == 'boss' then
        S.view = { kind = 'foe', lane = 4 }
      end
    end
  end
end

------------------------------------------------------------------ cards in a row (reward, Pedlar, deck)
local function cards_at(list, y, x0, gap)
  local out = {}
  for i, c in ipairs(list) do out[i] = { x = x0 + (i - 1) * gap, y = y, card = c } end
  return out
end

------------------------------------------------------------------ the reward
local function draw_reward(X)
  head(X)
  local rw = X.reward
  K.center(0, W, 46, rw.title or 'Victory', 32, true)
  L.sprite('rule300', 90, 86)
  local y = 106
  for _, s in ipairs(rw.lines) do K.say_center(0, W, y, s, 18); y = y + 21 end
  -- leaf and a Vial share a line: an icon and a few words each
  if rw.leaf or rw.vial then
    local vd = rw.vial and D.VIALS[rw.vial]
    local a = rw.leaf and (rw.leaf .. ' gold leaf') or ''
    local v = vd and ('*' .. vd.name .. ':* ' .. vd.text) or ''
    local one = not vd or L.width(v:gsub('%*', ''), 'r18', true) <= 202
    local yl = y + 8
    if rw.leaf then
      local x = (vd and one) and 20 or (W - 28 - L.width(a, 'r20')) // 2
      L.sprite('b_leaf', x, yl + 7); K.say(x + 28, yl + 6, a, 20)
      if not (vd and one) then yl = yl + 36; y = y + 36 end
    end
    if vd then
      local full = #X.vials >= D.VIAL_SLOTS
      local x = one and 158 or 20
      L.sprite('b_vial', x, yl + 7); K.rich(x + 26, yl + 8, v, 18, 360 - x, nil, 20)
      K.button(394, yl, 74, 38, full and 'Full' or 'Take', function() Run.take_vial(X) end, false, 18)
      y = y + 44
    elseif not rw.leaf then y = y + 44 end
    y = y + 8
  end
  if rw.relic then
    y = y + relic_row(y, rw.relic, 'Take', function() Run.take_relic(X) end, true) + 8
  end
  if rw.boss_relics and not rw.boss_taken then
    K.text(20, y, 'Choose a boss relic', 20, { bold = true }); y = y + 26
    for i, k in ipairs(rw.boss_relics) do
      local ii = i
      y = y + relic_row(y, k, 'Take', function() Run.take_boss_relic(X, ii) end) + 6
    end
  elseif rw.boss_taken then
    y = y + row(y, 40, 'Boss relic taken.') + 8
  end
  -- the cards: large ones with their whole rule while there is room, else the small ones and the rule below (0.10.0)
  if rw.cards and not rw.card_taken then
    local n = #rw.cards
    local big = n <= 3 and y <= 400
    if rw.redraw then K.button(330, y, 130, 36, 'Redraw once', function() S.rsel = nil; Run.redraw(X) end, false, 18)
      K.text(20, y + 6, 'Choose a card', 20, { bold = true })
    else K.center(0, W, y + 6, n > 1 and 'Choose a card' or 'A card', 20) end
    y = y + (big and 44 or 42)
    local w, h, gap = 114, 142, n >= 4 and 119 or 150
    if big then w, h, gap = 150, 276, 159 end
    local x0 = (W - (n - 1) * gap - w) // 2
    for i, key in ipairs(rw.cards) do
      local x = x0 + (i - 1) * gap
      local c = { key = key, id = i, up = rw.ups and rw.ups[i] or false }
      if big then K.large_card(x, y, c, S.rsel == i) else K.hand_card(x, y, c, { sel = S.rsel == i }) end
      local ii = i
      K.hit(x, y, w, h, function()
        if S.rsel == ii then S.rv = { kind = 'card', card = c } else S.rsel = ii end
      end, function() S.rv = { kind = 'card', card = c } end)
    end
    y = y + h + 12
    local sel = S.rsel and rw.cards[S.rsel]
    sel = sel and { key = sel, up = rw.ups and rw.ups[S.rsel] or false }
    if sel and not big then K.rich(20, y, '*' .. D.card_name(sel) .. ':* ' .. D.def(sel).text, 18, 440, nil, 21) end
    -- the foot of the page: the allies that stood with you in this fight, where a big picture fits
    local st = rw.stood
    if big and st and #st > 0 and y <= 548 then
      local m = math.min(3, #st)
      local yy = y + math.min(40, (694 - y - 110) // 2)
      for i = 1, m do L.sprite('ally_' .. st[i], W * i // (m + 1) - 56, yy) end
      local nm = {}
      for i = 1, m do nm[i] = D.CARDS[st[i]].name end
      local s = m == 1 and nm[1] or (m == 2 and nm[1] .. ' and ' .. nm[2] or nm[1] .. ', ' .. nm[2] .. ' and ' .. nm[3])
      K.say_center(0, W, yy + 84, s .. ' held the lanes.', 'i20')
    end
    local nest = Run.owned(X, 'magpie_nest')
    K.button(14, 716, 132, 62, nest and 'Skip, 20 leaf' or 'Skip', function() S.rsel = nil; Run.finish_reward(X) end, false, nest and 18 or 20)
    if sel then
      local nm = 'Take ' .. D.card_name(sel)
      K.button(158, 714, 308, 66, nm, function()
        Run.take_card(X, S.rsel); S.rsel = nil
      end, true, L.width(nm, 25, true) > 280 and 20 or 25)
    end
  else
    if rw.card_taken then y = y + row(y, 40, 'Card taken.') + 8 end
    K.button(86, 714, 308, 66, 'Continue', function() S.rsel = nil; Run.finish_reward(X) end, true)
  end
end

------------------------------------------------------------------ the Reliquary
local function draw_chest(X)
  head(X)
  local ch = X.chest
  K.center(0, W, 48, 'Reliquary', 32)
  L.sprite('rule300', 90, 90)
  L.sprite(ch.taken and 'scene_reliquary_shut' or 'scene_reliquary', 115, 112)
  K.say_center(0, W, 262, ch.taken and 'Empty now, and shut again.' or 'A chest in the margin, its clasp already open.', 20)
  local y, h = 302, nil
  if ch.relic then
    h = relic_row(y, ch.relic, not ch.taken and 'Take' or nil, function() Run.take_chest(X) end, true)
  else
    h = row(y, 50, ch.leaf .. ' gold leaf: you hold every relic the chest could give.', not ch.taken and 'Take' or nil, function() Run.take_chest(X) end, true)
  end
  if ch.taken then K.say_center(0, W, y + h + 16, ch.relic and 'It is yours.' or 'They are yours.', 20) end
  K.button(90, 730, 300, 54, ch.taken and 'Continue' or 'Leave it', function() Run.leave(X) end, ch.taken)
end

------------------------------------------------------------------ the Candle
local function draw_candle(X)
  head(X)
  local cd = X.candle
  K.center(0, W, 58, 'Candle', 32)
  -- lit until a choice is made, then snuffed
  L.sprite(cd.done and 'scene_candle_out' or 'scene_candle_lit', 165, 100)
  if cd.done then
    -- the page says the visit is over: the candle is out, and what you did by it
    K.center(0, W, 290, 'The candle gutters out.', 25, true)
    K.rich(30, 328, cd.what or '', 20, 420, 'center', 24)
    K.say_center(0, W, 398, 'Nothing more to do here.', 18)
    K.button(90, 730, 300, 54, 'Continue', function() Run.leave(X) end, true)
    return
  end
  K.rich(30, 290, 'A candle burns low in the gutter of the page. Rest, or Revise one card.', 18, 420, 'center', 21)
  local heal = math.min(X.max - X.hp, Run.rest_amount(X))
  local did = cd.did or {}
  if did.rest then row(346, 60, '*Rest:* done. The second flame of the Twin Candle still burns.')
  else
    row(346, 60, '*Rest:* heal ' .. heal .. (X.ch and X.ch.short_candles and ' (15 percent: Short Candles).' or ' (30 percent of your maximum health).'), 'Rest', function()
      local h = Run.rest(X)
      cd.what = (cd.what and cd.what .. ' ' or '') .. 'You rested and healed ' .. h .. '.'
    end, true)
  end
  local n = #Run.revisable(X)
  row(418, 60, did.revise and '*Revise:* done. The second flame of the Twin Candle still burns.' or ('*Revise:* rewrite one card as its better version. ' .. n .. (n == 1 and ' card can' or ' cards can') .. ' be Revised.'),
    n > 0 and not did.revise and 'Revise' or nil, function() S.rv = { kind = 'deck', mode = 'revise', page = 1 } end, true)
  K.button(90, 730, 300, 54, 'Leave', function() Run.leave(X) end)
end

------------------------------------------------------------------ the Pedlar
-- the stall (0.10.0): bunting, the Pedlar and his pack, five cards and the knife that strikes one out of your deck, then
-- relics and Vials as pictures. Every ware has a price tag; the chosen one is explained below the line
local QUIPS = { 'Nothing here has been read twice.', 'Everything fell off the back of a book.', 'Mind the wren. She does the accounts.',
  'I buy high, sell low and nap between.', 'Careful. That page still bites.', 'No returns. Some of them try.' }
local VIAL_MARK = { vermilion = 'flame', gold_leaf = 'sun', gall = 'quill', green = 'leaf', black = 'drop', quicksilver = 'plus', clear_water = 'heart' }
-- a price tag, its point to the left: black for a sale, gray when your purse is too light
local function tag(cx, y, price, sale, far)
  local t = (sale and 'Sale ' or '') .. price
  local w = L.width(t, 18, true) + 40
  L.piece('tag' .. t .. (far and 'g' or ''), cx - w // 2, y, w, 24, function(x)
    L.fill(x, 0, w, 24, 'tag'); L.wipe(x + 2, 1, w - 3, 22, 'tag')
    L.fill(x + 9, 11, 2, 2)
    L.sprite('i_leaf', x + 15, 4)
    K.text(x + 33, 2, t, 18, { bold = true })
    if far then L.gray(x + 13, 2, w - 15, 20) end
    if sale then L.invert(x, 0, w, 24, 'tag') end
  end)
end
local function draw_pedlar(X)
  head(X, true)
  local sh = X.shop
  L.sprite('bunting', 0, 36)
  L.sprite('pedlar', 2, 70)
  K.text(160, 82, 'The Pedlar', 32, { bold = true })
  L.sprite('b_leaf', 386, 88); K.text(412, 84, tostring(X.leaf), 25, { bold = true })
  K.say(160, 120, '\u{201C}' .. QUIPS[(X.seed + (X.floor or 0) * 7) % #QUIPS + 1] .. '\u{201D}', 'i20')
  local function pick(k) return function() S.psel = k; S.pmsg = nil end end
  for i = 1, 6 do
    local x, y = 20 + (i - 1) % 3 * 160, 168 + (i - 1) // 3 * 169
    local it = sh.cards[i]
    local id = i < 6 and 'c' .. i or 'remove'
    local on = S.psel == id
    if i == 6 then
      L.sprite('leafplain', x - 3, y - 3)
      K.center(x + 6, 104, y + 11, 'Strike out', 18)
      L.sprite('handpic_scrape_clean', x + 6, y + 38)
      if sh.removed then K.rich(x + 12, y + 96, 'one card is gone', 18, 92, 'center', 18)
      else
        K.rich(x + 12, y + 96, 'a card from your deck', 18, 92, 'center', 18)
        K.hit(x, y - 4, 114, 168, pick(id))
        tag(x + 57, y + 137, sh.removal, false, X.leaf < sh.removal)
      end
      if on then
        K.vec(function(gg) V.rect(gg, x - 3, y - 4, 120, 149, 3) end)
        L.invert(x + 9, y + 8, 98, 25, 'slab', 9)
      end
    elseif it then
      local c = { key = it.key, id = i, up = it.up }
      if it.sold then
        L.sprite('leafplain', x - 3, y - 3); K.center(x, 114, y + 60, 'Sold', 20)
      else
        K.hand_card(x, y, c, { sel = on })
        K.hit(x, y - 4, 114, 168, pick(id), function() S.rv = { kind = 'card', card = c } end)
        tag(x + 57, y + 137, it.price, it.sale, X.leaf < it.price)
      end
    end
  end
  local function ware(list, k0, x0, paint)
    for i, it in ipairs(list) do
      local x = x0 + (i - 1) * 77
      if it.sold then K.center(x, 70, 532, 'Sold', 18)
      else
        paint(it.key, x + 3, 502)
        local far = X.leaf < it.price
        if far then L.gray(x + 3, 502, 64, 58) end
        if S.psel == k0 .. i then L.invert(x, 500, 70, 61, 'slab', 6) end
        tag(x + 35, 564, it.price, it.sale, far)
        K.hit(x - 3, 498, 77, 92, pick(k0 .. i))
      end
    end
  end
  ware(sh.relics, 'r', 8, relic_pic)
  ware(sh.vials, 'v', 246, function(k, x, y)
    L.sprite('vial54', x + 5, y + 2); L.sprite(k == 'quicksilver' and 'i_plus' or k == 'clear_water' and 'i_drop' or 'icon18_' .. VIAL_MARK[k], x + 23, y + 29)
  end)
  K.line(8, 596, W - 16, 2)
  -- the chosen ware
  local p = S.psel
  local name, desc, note, price, buy = nil, nil, nil, nil, nil
  if p then
    local kind, i = p:sub(1, 1), tonumber(p:sub(2))
    local RAR = { c = 'common', u = 'uncommon', r = 'rare', s = 'starter', b = 'boss' }
    if p == 'remove' then
      name, desc, price = 'Strike out', 'Pick a card from your deck. The Pedlar takes it away for good.', sh.removal
      buy = function() S.rv = { kind = 'deck', mode = 'remove', page = 1 }; return true end
    elseif kind == 'c' then
      local it = sh.cards[i]; local d = D.def(it)
      name, desc, price = D.card_name(it), d.text, it.price
      note = ({ ally = 'Ally', spell = 'Spell', charm = 'Charm', curse = 'Curse' })[d.type] .. ', ' .. (RAR[d.rar] or 'common') .. (it.up and ', Revised' or '') .. '. '
      buy = function() return Run.buy(X, 'cards', i) end
    elseif kind == 'r' then
      local it = sh.relics[i]; local d = D.RELICS[it.key]
      name, desc, price, note = d.name, d.text, it.price, 'Relic, ' .. (RAR[d.rar] or 'common') .. '. '
      buy = function() return Run.buy(X, 'relics', i) end
    elseif kind == 'v' then
      local it = sh.vials[i]; local d = D.VIALS[it.key]
      name, desc, price, note = d.name, d.text, it.price, 'Used once, in a fight. '
      buy = function() return Run.buy(X, 'vials', i) end
    end
  end
  K.button(14, 716, 132, 62, 'Leave', function() S.psel = nil; S.pmsg = nil; Run.leave(X) end, false, 20)
  if not name then K.rich(16, 612, 'Tap a ware to hear about it.', 20, 448, nil, 24) return end
  K.text(16, 602, name, 25, { bold = true })
  local y = 633 + K.rich(16, 633, desc, 20, 448, nil, 22, 3)
  local left = X.leaf - price
  K.say(16, math.min(y + 2, 690), S.pmsg or ((note or '') .. (left >= 0 and ('You would have ' .. left .. ' leaf left.') or ('You are ' .. -left .. ' leaf short.'))), 'i18')
  local verb = p == 'remove' and 'Choose a card, ' or ('Buy ' .. name .. ', ')
  if L.width(verb .. price, 25, true) > 284 then verb = p == 'remove' and 'Choose, ' or 'Buy, ' end
  K.button(158, 714, 308, 66, verb .. price, function()
    local ok, why = buy()
    S.pmsg = (not ok) and why or nil
    if ok and p ~= 'remove' then S.psel = nil end
  end, left >= 0)
end

------------------------------------------------------------------ Marginal Notes
local function draw_event(X)
  head(X)
  local ev = X.event
  local E = D.EVENTS[ev.key]
  K.center(0, W, 50, 'Marginal Note', 18)
  K.center(0, W, 70, E.name, 25, true)
  local y = 116
  L.sprite('rule300', 90, 102)
  y = y + 6
  if L.ready(E.pic) then L.sprite(E.pic, 115, y); y = y + 146 else y = y + 12 end
  if ev.stage == 'choose' then
    -- a long Note is set one size down, so three choices always fit under it
    local sz = #L.wrap(E.text, 'r20', 432) <= 7 and 20 or 18
    y = y + K.rich(24, y, E.text, sz, 432, nil, sz + 4) + 10
    for _, ch in ipairs(E.choices) do
      local ok, why = Run.choice_ok(X, ch[3])
      local act = ch[3]
      local line = ok and ch[2] or (ch[2] .. ' ' .. why)
      if not X.second then line = line:gsub('your inks', 'your ink') end          -- Volume I: one ink only
      local th = K.rich(36, y + 32, line, 18, 408, nil, 20, 2)
      local h, yy = 42 + th, y
      K.vec(function(gg) V.rect(gg, 20, yy, 440, h, ok and 2 or 1) end)
      K.text(36, y + 7, ch[1], 20, { bold = ok })
      if ok then K.hit(20, y, 440, h, function()
        Run.choose(X, act)
        if X.phase == 'combat' then S.fight = X.fight; S.sel, S.view, S.vsel = nil, nil, nil end
      end) end
      y = y + h + 8
    end
  elseif ev.stage == 'pick' then
    K.rich(24, y + 6, 'Choose ' .. ev.pick.count .. (ev.pick.count == 1 and ' card' or ' cards') .. ' from your deck.', 20, 432, 'center', 24)
    K.button(90, 730, 300, 54, 'Choose', function() S.rv = { kind = 'deck', mode = 'event', page = 1 } end, true)
  else
    y = y + 6 + K.rich(24, y + 6, ev.result or '', 20, 432, nil, 26) + 16
    -- the cards or relic that came of it
    local n = ev.cards and #ev.cards or 0
    for i, c in ipairs(ev.cards or {}) do
      local x = 240 - n * 62 + (i - 1) * 124 + 6
      local cc = { key = c.key, up = c.up, id = i }
      K.hand_card(x, y, cc, {})
      local function read() S.rv = { kind = 'card', card = cc } end
      K.hit(x, y, 112, 140, read, read)
    end
    if n > 0 then y = y + 156 end
    if ev.relic then relic_row(y, ev.relic) end
    K.button(90, 730, 300, 54, 'Continue', function() Run.leave(X) end, true)
  end
end

------------------------------------------------------------------ the deck: view, Revise, remove, event picks
local PER = 16
local function deck_list(X, mode)
  local out = {}
  for i, c in ipairs(X.deck) do
    local ok = true
    if mode == 'revise' then ok = D.can_revise(c)
    elseif mode == 'event' then ok = Run.pick_ok(X, X.event.pick.why, i) end
    if ok then out[#out + 1] = i end
  end
  return out
end

local function draw_deck(X, rv)
  local list = deck_list(X, rv.mode)
  local pages = math.max(1, (#list + PER - 1) // PER)
  rv.page = math.max(1, math.min(rv.page or 1, pages))
  rv.chosen = rv.chosen or {}
  local title = ({ view = 'Your deck', revise = 'Revise a card', remove = 'Remove a card', event = 'Choose from your deck' })[rv.mode]
  K.text(14, 10, title, 25, { bold = true })
  K.text(470 - L.width(#X.deck .. ' cards', 18), 12, #X.deck .. ' cards', 18)
  for k = (rv.page - 1) * PER + 1, math.min(#list, rv.page * PER) do
    local j = k - (rv.page - 1) * PER - 1
    local x, y = 4 + (j % 4) * 120, 48 + (j // 4) * 150
    local di = list[k]
    local c = X.deck[di]
    K.hand_card(x, y, c, { sel = rv.chosen[di] })
    local dip = rv.mode == 'event' and (X.event.pick.why == 'dip' or X.event.pick.why == 'revise')
    K.hit(x, y, 112, 146, function()
      if rv.mode == 'view' then S.rv = { kind = 'card', card = c, back = rv }
      elseif rv.mode == 'revise' or dip then S.rv = { kind = 'compare', di = di, back = rv, dip = dip }
      elseif rv.mode == 'event' then
        local need = X.event.pick.count
        if rv.chosen[di] then rv.chosen[di] = nil
        else
          local n = 0
          for _ in pairs(rv.chosen) do n = n + 1 end
          if need == 1 then rv.chosen = {} ; n = 0 end
          if n < need then rv.chosen[di] = true end
        end
      else rv.chosen = { [di] = true } end
    end, function() S.rv = { kind = 'card', card = c, back = rv } end)
  end
  if rv.page < pages then
    local ahead = {}
    for k = rv.page * PER + 1, math.min(#list, (rv.page + 1) * PER) do ahead[#ahead + 1] = X.deck[list[k]] end
    K.U.prepare(ahead)
  end
  if #list == 0 then K.center(0, W, 300, 'No card fits.', 20) end
  -- what the choice does
  local sel = nil
  for di in pairs(rv.chosen) do sel = di end
  local y = 648
  K.vec(function(gg) V.line(gg, 0, y - 4, W, y - 4, 1) end)
  if rv.mode == 'revise' then
    K.say(10, y, 'Tap a card to see it Revised before you choose.', 18)
  elseif rv.mode == 'remove' and sel then
    K.rich(10, y, 'The Pedlar takes *' .. D.card_name(X.deck[sel]) .. '* out of your deck for ' .. X.shop.removal .. ' leaf.', 18, 460, nil, 21)
  elseif rv.mode == 'event' then
    local n = 0
    for _ in pairs(rv.chosen) do n = n + 1 end
    K.say(10, y, n .. ' of ' .. X.event.pick.count .. ' chosen.', 18)
  else
    K.say(10, y, rv.mode == 'view' and 'Hold or tap a card to read it.' or 'Tap a card to choose it. Hold to read it.', 18)
  end
  -- buttons
  if pages > 1 then
    if rv.page > 1 then K.button(10, 730, 90, 54, 'Prev', function() rv.page = rv.page - 1 end, false, 20) end
    if rv.page < pages then K.button(108, 730, 90, 54, 'Next', function() rv.page = rv.page + 1 end, false, 20) end
  end
  local back = rv.mode == 'view' and 'Close' or 'Cancel'
  K.button(206, 730, 110, 54, back, function() S.rv = nil end, false, 20)
  local ready = sel ~= nil
  if rv.mode == 'event' then
    local n = 0
    for _ in pairs(rv.chosen) do n = n + 1 end
    ready = n == X.event.pick.count
  end
  if rv.mode ~= 'view' and rv.mode ~= 'revise' and ready then
    local label = ({ revise = 'Revise', remove = 'Strike out', event = 'Choose' })[rv.mode]
    K.button(324, 730, 146, 54, label, function()
      if rv.mode == 'revise' then
        local name = D.CARDS[X.deck[sel].key].name
        if Run.revise(X, sel) then Run.candle_used(X, 'revise'); X.candle.what = (X.candle.what and X.candle.what .. ' ' or '') .. name .. ' is Revised.' end
      elseif rv.mode == 'remove' then
        local name = D.card_name(X.deck[sel])
        local ok, why = Run.buy_removal(X, sel)
        S.pmsg = ok and (name .. ' is removed.') or why
        S.psel = nil
      else
        X.event.pick.chosen = rv.chosen
        Run.finish_pick(X)
      end
      S.rv = nil
    end, true, 20)
  end
end

-- a card next to its Revised version, and a confirmation: nothing changes until Revise is tapped
local function card_line(d)
  local s = 'Cost ' .. d.cost .. '.'
  if d.type == 'ally' then s = s .. ' Attack ' .. d.atk .. ', health ' .. d.hp .. '.' end
  return s .. ' ' .. d.text
end

local function draw_compare(X, rv)
  local c = X.deck[rv.di]
  if not c then S.rv = rv.back return end
  local up = { key = c.key, up = true, id = (c.id or 1) }
  K.text(14, 10, 'Revise ' .. D.CARDS[c.key].name .. '?', 25, { bold = true })
  K.center(40, 112, 52, 'Now', 20, true)
  K.center(328, 112, 52, 'Revised', 20, true)
  K.hand_card(40, 80, c)
  K.hand_card(328, 80, up, { sel = true })
  K.vec(function(gg)
    V.line(gg, 170, 150, 302, 150, 3)
    gg:polygon({ 302, 142, 314, 150, 302, 158 }, { line_width = 3 })
  end)
  K.hit(40, 80, 112, 140, function() S.rv = { kind = 'card', card = c, back = rv } end, function() S.rv = { kind = 'card', card = c, back = rv } end)
  K.hit(328, 80, 112, 140, function() S.rv = { kind = 'card', card = up, back = rv } end, function() S.rv = { kind = 'card', card = up, back = rv } end)
  local y = 244
  y = y + K.rich(20, y, '*Now:* ' .. card_line(D.CARDS[c.key]), 18, 440, nil, 21) + 12
  y = y + K.rich(20, y, '*Revised:* ' .. card_line(D.def(up)), 18, 440, nil, 21) + 12
  K.rich(20, y, rv.dip and (X.event.pick.why == 'dip' and 'The Inkwell Spring costs 8 health for this.' or 'Tap a card to read it in full.') or 'Tap a card to read it in full. Revising uses up this Candle.', 18, 440, nil, 21)
  K.button(20, 730, 200, 54, 'Back', function() S.rv = rv.back end, false, 20)
  K.button(236, 730, 224, 54, 'Revise', function()
    if rv.dip then
      X.event.pick.chosen = { [rv.di] = true }
      Run.finish_pick(X)
    else
      local name = D.CARDS[c.key].name
      if Run.revise(X, rv.di) then Run.candle_used(X, 'revise'); X.candle.what = (X.candle.what and X.candle.what .. ' ' or '') .. name .. ' is Revised: ' .. card_line(D.def(c)) end
    end
    S.rv = nil
  end, true)
end

------------------------------------------------------------------ relics, menu, the end
local function draw_relics(X)
  local rv, per = S.rv, 8
  local all = {}
  for _, k in ipairs(X.relics) do all[#all + 1] = { D.RELICS[k], k } end
  for _, k in ipairs(X.vials) do all[#all + 1] = { D.VIALS[k] } end
  local pages = math.max(1, (#all + per - 1) // per)
  rv.page = math.min(rv.page or 1, pages)
  K.text(14, 10, 'Relics and Vials', 25, { bold = true })
  if pages > 1 then K.text(464 - L.width(rv.page .. ' of ' .. pages, 18), 14, rv.page .. ' of ' .. pages, 18) end
  local y = 54
  if #X.relics == 0 then K.rich(20, y, 'No relics yet. Elites and the Reliquary give them.', 18, 440, nil, 21); y = y + 32 end
  for i = (rv.page - 1) * per + 1, math.min(#all, rv.page * per) do
    local d, k = all[i][1], all[i][2]
    if k then relic_pic(k, 16, y + 6) else L.sprite('vial54', 20, y + 4) end
    K.rich(92, y + 4, '*' .. d.name .. ':* ' .. d.text, 18, 372, nil, 21, 3)
    y = y + 80
  end
  if #X.vials == 0 and rv.page == pages then K.rich(20, y + 4, 'No Vials. They are used in a fight, from the top bar.', 18, 440, nil, 21) end
  if pages > 1 then
    K.button(14, 716, 132, 62, 'Next', function() rv.page = rv.page % pages + 1 end)
    K.button(158, 714, 308, 66, 'Close', function() S.rv = nil end, true)
  else K.button(86, 714, 308, 66, 'Close', function() S.rv = nil end, true) end
end

local function draw_runmenu(X)
  K.center(0, W, 100, 'Paused', 32)
  K.say_center(0, W, 146, RU.where(X) .. ', ' .. X.hp .. ' of ' .. X.max .. ' health, ' .. X.leaf .. ' leaf', 18)
  K.button(90, 190, 300, 54, 'Back', function() S.rv = nil end, true)
  K.button(90, 256, 300, 50, 'Your deck', function() S.rv = { kind = 'deck', mode = 'view', page = 1 } end)
  K.button(90, 318, 300, 50, 'Relics and Vials', function() S.rv = { kind = 'relics' } end)
  K.button(90, 380, 300, 50, 'Settings', function() S.rv = nil; S.screen = 'settings'; S.from = 'run' end)
  K.button(90, 442, 300, 50, 'Save and leave', function() S.rv = nil; RU.save(); S.screen = 'title' end)
  local sure = S.abandon
  K.button(90, 540, 300, 50, sure and 'Tap again to abandon' or 'Abandon this run', function()
    if S.abandon then RU.abandon(X)
    else S.abandon = true end
  end, sure, 20)
  K.rich(40, 610, 'The run is saved after every page and every move in a fight. Leaving keeps it; Continue on the title picks it up.', 18, 400, 'center', 21)
end

-- between Volumes: the Volume is complete, turn the page to the next one
local function draw_cleared(X)
  local v = X.volume or 1
  K.center(0, W, 70, 'Volume ' .. D.ROMAN[v] .. ' is complete', 32)
  L.sprite('rule300', 90, 116)
  K.say_center(0, W, 140, v == 1 and 'The Gutter is quiet. The Bestiary lies ahead.' or 'The beasts are back on their pages. The Blot waits.', 18)
  local y = 190
  for _, s in ipairs(Run.summary(X)) do K.center(0, W, y, s, 20); y = y + 28 end
  y = y + 16
  local miss = X.max - X.hp
  y = y + K.rich(40, y, 'Turning the page heals ' .. (miss * 3 // 4) .. ' (three quarters of the health you are missing).', 18, 400, 'center', 21)
  K.rich(40, y + 16, '*Volume ' .. D.ROMAN[v + 1] .. ': ' .. D.VOL_NAME[v + 1] .. '.*', 20, 400, 'center', 24)
  if X.second then K.button(90, 640, 300, 56, 'Turn to Volume ' .. D.ROMAN[v + 1], function() Run.next_volume(X); X.phase = 'chapter'; S.msel = nil end, true)
  else K.button(90, 640, 300, 56, 'Choose a second ink', function() S.rv = { kind = 'inks' } end, true) end
  K.button(90, 710, 300, 50, 'Save and leave', function() RU.save(); S.screen = 'title' end)
end

-- running text with an illuminated initial: the first letter cut out of a block of ink, three lines high (0.10.0)
local function drop_text(x, y, s, w, room)
  local size, lh, box = 'r22', 25, 74
  if room and (L.width(s, size) + 3 * box) // (w - 24) + 1 > room // lh then size, lh = 'r20', 23 end
  local words = {}
  for wd in s:sub(2):gmatch('[^ ]+') do words[#words + 1] = wd end
  if s:sub(2, 2) == ' ' then table.insert(words, 1, '') end
  L.sprite('cap_' .. s:sub(1, 1), x - 2, y + 2)
  local sp = L.width(' ', size)
  local line, lw, n = {}, 0, 0
  local function flush()
    K.text(n < 3 and x + box or x, y + n * lh, table.concat(line, ' '), size)
    line, lw, n = {}, 0, n + 1
  end
  for _, wd in ipairs(words) do
    local ww = L.width(wd, size)
    if #line > 0 and lw + sp + ww > (n < 3 and w - box or w) then flush() end
    lw = lw + (#line > 0 and sp or 0) + ww
    line[#line + 1] = wd
  end
  if #line > 0 then flush() end
  return n * lh
end

-- each Volume opens with a page written for the hero
local function draw_chapter(X)
  local v = X.volume or 1
  K.say_center(0, W, 16, 'Volume ' .. D.ROMAN[v], 'i20')
  K.center(0, W, 42, D.VOL_NAME[v], 32, true)
  L.sprite('rule300', 90, 84)
  L.sprite(X.hero .. '_240', 66, 96)
  if X.volume == 1 or not X.volume then L.sprite('ally_' .. D.STARTER_ALLY[D.HEROES[X.hero].ink], 300, 346) end
  drop_text(32, 444, Lore.CHAPTER[X.hero][v], 416, 262)
  K.button(86, 714, 308, 66, 'Turn the page', function() X.phase = 'map' end, true)
end

-- a win: the ending written for this hero and second ink
local function draw_ending(X)
  K.center(0, W, 14, 'The Blot is unwritten', 32)
  L.sprite('rule300', 90, 58)
  L.sprite(X.hero .. '_196', 142, 74)
  L.sprite('icon36_' .. D.INK_ICON[D.HEROES[X.hero].ink], 60, 180)
  L.sprite('icon36_' .. (D.INK_ICON[X.second] or 'sun'), 384, 180)
  local y = 364 + drop_text(36, 364, Lore.ENDING[X.hero][X.second] or '', 408, 262) + 14
  local r = X.result
  if r and r.colophon then K.rich(50, y, r.colophon, 18, 380, 'center', 22) end
  K.button(90, 730, 300, 54, 'Close the book', function() S.endpage = 'score' end, true)
end

-- the score, the Pages for both inks, new seals and the seed
local function draw_end(X)
  local r = M.finish(X)
  local won = X.phase == 'won'
  if won and S.endpage ~= 'score' then return draw_ending(X) end
  local name = D.HEROES[X.hero].name
  K.center(0, W, 14, won and 'The book is finished' or (X.quit and 'The run is over' or (name .. ' falls')), 32)
  L.sprite('rule300', 90, 58)
  local f = Lore.FALL[X.hero]
  K.rich(40, 74, won and (name .. ' has written the last page.') or (X.quit and Lore.QUIT or f[X.seed % #f + 1]), 18, 400, 'center', 21)
  K.center(0, W, 118, 'Volume ' .. D.ROMAN[X.volume or 1] .. ', floor ' .. math.min(X.floor, Run.floors(X) + 1) .. ' of ' .. (Run.floors(X) + 1)
    .. '. ' .. X.stats.fights .. ' fights, ' .. X.stats.turns .. ' turns.', 18)
  local y = 152
  for _, q in ipairs(r.rows) do
    K.text(60, y, q[1] .. (q[2] and (type(q[2]) == 'number' and (': ' .. q[2]) or (': ' .. q[2])) or ''), 20)
    K.text(420 - L.width(tostring(q[3]), 20), y, tostring(q[3]), 20)
    y = y + 26
  end
  local ty = y
  K.vec(function(gg) V.line(gg, 60, ty + 2, 420, ty + 2, 1) end)
  K.text(60, y + 8, r.best and 'Score, your best yet' or 'Score', 25, { bold = true })
  K.text(420 - L.width(tostring(r.total), 25, true), y + 8, tostring(r.total), 25, { bold = true })
  y = y + 52
  -- Pages: how far each ink came
  K.text(60, y, r.pages .. (r.pages == 1 and ' Page' or ' Pages') .. (#r.inks > 1 and ' for each of your inks' or ' for your ink'), 20, { bold = true }); y = y + 32
  for _, k in ipairs(r.inks) do
    local from, to = M.LEVELS[k.to] or 0, M.LEVELS[k.to + 1]
    L.sprite('icon26_' .. D.INK_ICON[k.ink], 60, y)
    K.text(94, y + 2, D.INK_NAME[k.ink], 18)
    K.bar(200, y + 4, 150, 16, to and (k.now - from) / (to - from) or 1)
    K.text(360, y + 2, k.to > k.from and ('Level ' .. k.to .. '!') or ('Level ' .. k.to), 18, { bold = k.to > k.from })
    y = y + 34
  end
  y = y + 6
  if #r.seals > 0 then
    local names = {}
    for i, k in ipairs(r.seals) do names[i] = M.CHD[k][2] end
    y = y + K.rich(60, y, '*' .. (#r.seals == 1 and 'New seal: ' or 'New seals: ') .. '*' .. table.concat(names, ', ') .. '.', 18, 360, nil, 21) + 8
  end
  if #X.relics > 0 then
    local names = {}
    for _, k in ipairs(X.relics) do names[#names + 1] = D.RELICS[k].name end
    y = y + K.rich(60, y, '*Relics:* ' .. table.concat(names, ', ') .. '.', 18, 360, nil, 21, 5) + 8
  end
  K.text(60, y, 'Seed ' .. X.seed, 18)
  local function leave(to)
    S.run, S.fight, S.endpage = nil, nil, nil
    S.after = to
    S.screen = #M.news > 0 and 'news' or to
  end
  K.button(90, 664, 300, 54, 'Begin a new run', function() leave('heroes') end, true)
  K.button(90, 730, 300, 50, 'Title', function() leave('title') end)
end

------------------------------------------------------------------ saving
-- what has to be known before the page is drawn: heroes and challenges that opened, and the score of a run that
-- ended. The rest of the save waits until the frame is out (0.9.2, U.dirty)
function RU.check()
  local X = S.run
  if S.screen ~= 'run' or not X or X.fight and X.fight.res then return end
  if X.phase == 'dead' or X.phase == 'won' then RU.save() else M.check(X) end
end

function RU.save()
  local X = S.run
  if not X then return end
  if X.fight and X.fight.res then return end            -- never mid step; the turn's start is saved
  if X.phase == 'dead' or X.phase == 'won' then M.finish(X); if RU.peeked ~= false or RU.last_written then RU.forget() end return end
  M.check(X)
  if X.phase ~= 'combat' then M.save() end              -- the records wait for the end of a fight: one write a tap
  require('ser').freeze(X.map)
  local ok, s = pcall(function() return require('ser').encode(X) end)
  if not ok or not s then return end
  -- most taps (selecting, reading) change nothing in the run: write only when it changed
  if s == RU.last_written then K.U.saves_skipped = K.U.saves_skipped + 1 return end
  pcall(function() ctx.storage:write('run', s) end)
  RU.last_written = s
  K.U.saves = K.U.saves + 1
  RU.peeked = { where = RU.where(X), hp = X.hp, max = X.max, hero = X.hero or 'escargot' }
end
-- what the title shows of the saved run (read once)
RU.peeked = nil
function RU.peek()
  if RU.peeked == nil then
    local X = RU.saved()
    RU.peeked = X and { where = RU.where(X), hp = X.hp, max = X.max, hero = X.hero or 'escargot' } or false
  end
  return RU.peeked or nil
end
function RU.forget() pcall(function() ctx.storage:remove('run') end); RU.peeked = false; RU.last_written = nil end
function RU.saved()
  local ok, d = pcall(function() return ctx.storage:read('run') end)
  if not ok or type(d) ~= 'string' or d == '' then return nil end
  local ok2, X = pcall(function() return require('ser').decode(d) end)
  if ok2 and type(X) == 'table' and X.map then
    if X.fight then C.migrate(X.fight) end
    return X
  end
  return nil
end
-- end a run now: one that has not begun is only put away, any other is counted and ends on its last page
function RU.abandon(X)
  S.abandon, S.rv, S.fight, S.view = nil, nil, nil, nil
  if X.phase == 'chapter' and (X.volume or 1) == 1 or (X.floor == 0 and (X.volume or 1) == 1) then RU.forget(); S.run = nil; S.screen = 'title'
  else X.phase = 'dead'; X.fight = nil; X.quit = true; S.endpage = nil; M.finish(X); RU.forget() end
end
function RU.abandon_saved() if RU.resume() then RU.abandon(S.run) else RU.forget() end end

function RU.new_run(hero, second, fixed)
  local seed = (S.seed * 48271 + (K.clock() % 9973)) % 2147483647
  if seed <= 0 then seed = 17 end
  S.seed = seed
  local ch = nil
  for k, on in pairs(S.pick_ch or {}) do if on and M.ch_open(k) then ch = ch or {}; ch[k] = true end end
  S.run = Run.new(fixed or S.pick_seed or (seed % 16777213 + 1), hero or S.pick_hero or 'escargot', second, { ch = ch, lv = M.levels() })
  S.run.path = {}
  S.run.phase = 'chapter'                                -- the chapter heading first, then the map
  S.pick_seed, S.lib, S.endpage = nil, nil, nil
  S.fight, S.view, S.rv, S.msel, S.rsel, S.psel, S.pmsg = nil, nil, nil, nil, nil, nil, nil
  S.screen = 'run'
  K.U.dirty = true
end

function RU.resume()
  local X = RU.saved()
  if not X then return false end
  S.run = X
  X.hero = X.hero or 'escargot'                       -- saves from before milestone 3: Sir Escargot, Verdigris
  if X.second == nil then X.second = 'verd' end         -- false: not chosen yet
  X.lv = X.lv or M.levels()                             -- saves from before 1.0
  D.set_hero(X.hero, X.second)
  S.fight = X.phase == 'combat' and X.fight or nil
  S.view, S.rv, S.msel, S.rsel, S.psel, S.sel, S.vsel = nil, nil, nil, nil, nil, nil, nil
  S.screen = 'run'
  return true
end

------------------------------------------------------------------ choosing a hero, and a second ink after Volume I
-- S.screen 'heroes': the five heroes in a row, the chosen one large with its power and trait;
-- S.rv 'inks': two of the other four inks, each with its starter ally (0.11.0: after the boss of Volume I, not before the run)
function RU.draw_heroes()
  K.center(0, W, 6, 'Choose your hero', 20)
  S.pick_hero = S.pick_hero or 'escargot'
  for i, k in ipairs(D.HERO_ORDER) do
    local x = 8 + (i - 1) * 96
    L.sprite(M.hero_open(k) and (k .. '_head80') or 'sealed_head80', x, 36)
    if S.pick_hero == k then L.invert(x - 3, 33, 86, 86, 'slab', 2) end          -- the chosen face is white on black
    local kk = k
    K.hit(x - 8, 28, 96, 96, function() S.pick_hero = kk end)
  end
  local h = D.HEROES[S.pick_hero]
  local X = 284
  K.button(14, 716, 132, 62, 'Back', function() S.screen = 'title' end, false, 20)
  if not M.hero_open(S.pick_hero) then
    L.sprite('sealed_' .. h.key, 40, 170)
    K.text(X - 24, 140, 'A sealed page', 25, { bold = true })
    local y = 184 + K.rich(X - 24, 184, Lore.SEALED[h.key], 20, 204, nil, 23) + 16
    K.text(X - 24, y, 'To break the seal', 20, { bold = true })
    K.rich(X - 24, y + 26, M.HERO_FEAT[h.key], 20, 204, nil, 23)
    K.rich(20, 560, 'Three heroes are sealed when the book is new. Each seal breaks for something you do in a run, and no run breaks more than one.', 20, 440, 'center', 24)
    return
  end
  L.sprite(h.key .. '_292', -6, 124)
  -- a long name goes on two lines
  local y = 134
  for w in (L.width(h.name, 32, true) <= 190 and h.name:gsub(' ', '\1') or h.name):gmatch('[^ ]+') do
    K.text(X, y, (w:gsub('\1', ' ')), 32, { bold = true }); y = y + 35
  end
  y = y + 2
  K.say(X, y, h.title, L.width(h.title, 'i20') <= 190 and 'i20' or 'i18'); y = y + 30
  L.sprite('icon24_' .. D.INK_ICON[h.ink], X, y)
  local x2 = X + 30 + K.text(X + 30, y, D.INK_NAME[h.ink], 18) + 10
  L.sprite('i_heart', x2, y + 2); K.text(x2 + 20, y, tostring(h.hp), 18); y = y + 30
  K.line(X, y, 184); y = y + 10
  L.sprite('seal28', X - 2, y); K.number_in(X + 12, y + 14, h.power.cost, 20)
  K.text(X + 32, y + 3, h.power.name, L.width(h.power.name, 20, true) <= 158 and 20 or 18, { bold = true }); y = y + 31
  y = y + K.rich(X, y, h.power.text, 20, 190, nil, 22) + 12
  K.text(X, y, h.trait.name, L.width(h.trait.name, 20, true) <= 190 and 20 or 18, { bold = true }); y = y + 25
  y = y + K.rich(X, y, h.trait.text, 20, 190, nil, 22) + 8
  local ally = D.STARTER_ALLY[h.ink]
  if y <= 462 then L.sprite('ally_' .. ally, 330, math.max(y, 458)) end          -- the starter ally beside its hero
  y = 552 + K.rich(20, 552, D.INK_IDEA[h.ink], 20, 440, 'center', 24) + 8
  K.rich(20, y, 'Starts with two ' .. D.CARDS[ally].name .. 's, four Strikes and four Parries. A second ink joins you after Volume I.', 20, 440, 'center', 24)
  local on = M.count(S.pick_ch)
  K.button(14, 662, 452, 42, (on > 0 and (on == 1 and '1 challenge on' or (on .. ' challenges on')) or 'Challenges and seed') .. (S.pick_seed and ', seed set' or ''),
    function() S.screen = 'challenges' end, false, 20)
  local go = 'Begin as ' .. h.name
  K.button(158, 714, 308, 66, go, function() RU.new_run(S.pick_hero) end, true, L.width(go, 25, true) > 280 and 20 or 25)
end

local function draw_inks(X)
  local rv = S.rv
  K.center(0, W, 12, 'Choose a second ink', 32)
  K.say_center(0, W, 52, 'Two inkpots stand where the boss fell. You have one hand free.', 'i20')
  for i, ink in ipairs(Run.ink_offer(X)) do
    local y = 92 + (i - 1) * 252
    L.sprite('icon36_' .. D.INK_ICON[ink], 24, y + 12)
    K.text(70, y + 16, D.INK_NAME[ink], 25, { bold = true })
    local key = D.STARTER_ALLY[ink]
    local y2 = y + 60 + K.rich(24, y + 60, D.INK_IDEA[ink], 20, 290, nil, 23) + 12
    K.rich(24, y2, 'The *' .. D.CARDS[key].name .. '* joins your deck.', 20, 290, nil, 23)
    K.rich(24, y2 + 23, D.CARDS[key].text, 20, 290, nil, 23)
    local c = { id = i, key = key, up = false }
    K.hand_card(336, y + 46, c)
    K.vec(function(gg) V.rect(gg, 10, y, 460, 236, rv.ink == ink and 4 or 1) end)
    local ik = ink
    K.hit(10, y, 460, 236, function() rv.ink = ik end, function() S.rv = { kind = 'card', card = c, back = rv } end)
  end
  K.rich(24, 604, rv.ink and 'From now on every card reward holds ' .. D.INK_NAME[D.HERO.ink] .. ' and ' .. D.INK_NAME[rv.ink] .. ', and the Pedlar sells both.'
    or 'Tap an ink to choose it. Hold one to read its ally.', 20, 432, 'center', 24)
  K.button(14, 716, 132, 62, 'Back', function() S.rv = nil end, false, 20)
  if rv.ink then
    local go = 'Take ' .. D.INK_NAME[rv.ink]
    K.button(158, 714, 308, 66, go, function()
      if Run.choose_ink(X, rv.ink) then Run.next_volume(X); X.phase = 'chapter' end
      S.rv, S.msel = nil, nil
    end, true)
  end
end

------------------------------------------------------------------ the router
-- returns true when it drew the page; false when the combat screen should be drawn instead
function RU.draw()
  local X = S.run
  if not X then S.screen = 'title' return true end
  if X.phase == 'combat' then
    local F = X.fight
    if F and F.over and not F.res then
      Run.after_fight(X)
      S.fight, S.view, S.sel, S.vsel, S.endpage = nil, nil, nil, nil, nil
      RU.check()
      K.U.dirty = true                                   -- written once this page is out
    else
      S.fight = F
    end
  end
  local rv = S.rv
  if rv then
    if rv.kind == 'card' then
      local c = rv.card
      K.draw_card_view(D.def(c), D.card_name(c) .. ' · tap to close', K.card_notes(c.key), nil, D.card_name(c))
      local back = rv.back
      K.hit(0, 0, W, 800, function() S.rv = back end, function() S.rv = back end)
      return true
    elseif rv.kind == 'deck' then draw_deck(X, rv) return true
    elseif rv.kind == 'compare' then draw_compare(X, rv) return true
    elseif rv.kind == 'relics' then draw_relics(X) return true
    elseif rv.kind == 'inks' then draw_inks(X) return true
    elseif rv.kind == 'menu' then draw_runmenu(X) return true end
  end
  if X.phase == 'combat' then return false end
  local ph = X.phase
  -- something was opened: told on a page of its own, never in the middle of a fight
  if #M.news > 0 and ph ~= 'dead' and ph ~= 'won' then require('library').draw_news(function() end) return true end
  if ph == 'map' then draw_map(X)
  elseif ph == 'chapter' then draw_chapter(X)
  elseif ph == 'reward' then draw_reward(X)
  elseif ph == 'chest' then draw_chest(X)
  elseif ph == 'candle' then draw_candle(X)
  elseif ph == 'pedlar' then draw_pedlar(X)
  elseif ph == 'event' then draw_event(X)
  elseif X.phase == 'cleared' then draw_cleared(X)
  else draw_end(X) end
  return true
end

function RU.back()
  local X = S.run
  if S.rv then S.rv = (S.rv.back) or nil return true end
  if X and (X.phase == 'dead' or X.phase == 'won') then return true end      -- the end pages have their own buttons
  if X and X.phase ~= 'combat' then S.rv = { kind = 'menu' } return true end
  return false
end

return RU
