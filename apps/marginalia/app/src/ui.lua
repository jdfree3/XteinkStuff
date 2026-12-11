-- Screens for milestone 1: title, encounter list, combat (with card view, foe view and the
-- Proofread picker), the result page and the device test page. Each screen draws into the paper
-- layer (text and sprites), then vectors and pictures on top, and registers its tap areas.
local L = require('layer')
local V = require('vec')
local A = require('art')
local C = require('combat')
local D = require('data')
local R = require('rng')

local U = {}
local VERSION = (function() local ok, v = pcall(require, 'version'); return ok and v or '?' end)()
local W, H = 480, 800

-- app state
local S = { screen = 'title', fight = nil, sel = nil, view = nil, deck = nil, enc = nil, seed = 1, msg = nil }
U.S = S

------------------------------------------------------------------ tap areas
local HITS = {}
local function hit(x, y, w, h, tap, long)
  HITS[#HITS + 1] = { x = x, y = y, w = w, h = h, tap = tap, long = long }
end
local function find(x, y, kind)
  for i = #HITS, 1, -1 do
    local t = HITS[i]
    if t[kind] and x >= t.x and x < t.x + t.w and y >= t.y and y < t.y + t.h then return t end
  end
  return nil
end

------------------------------------------------------------------ helpers
local VEC = {}          -- vector calls to make after the layer: functions taking gg
local PICS = {}         -- four tone pictures: { name, x, y }
local function vec(f) VEC[#VEC + 1] = f end
local function pic(name, x, y) PICS[#PICS + 1] = { name, x, y } end

local function text(x, y, s, size, opts) return L.text(x, y, s, size or 20, opts) end
local function center(x, w, y, s, size, bold) return L.text(x, y, s, size or 20, { align = 'center', w = w, bold = bold }) end

-- rich text: *bold* segments, wrapped to maxw; returns the height used
local function rich(x, y, s, size, maxw, align, lh)
  size = size or 20
  lh = lh or L.lh(size)
  local words, bold = {}, false
  for part in (s .. '*'):gmatch('([^*]*)%*') do
    for w in part:gmatch('[^ ]+') do words[#words + 1] = { w, bold } end
    bold = not bold
  end
  local sp = L.width(' ', size)
  local lines, line, lw = {}, {}, 0
  for _, wd in ipairs(words) do
    local ww = L.width(wd[1], size, wd[2])
    if #line > 0 and lw + sp + ww > maxw then lines[#lines + 1] = { line, lw }; line, lw = {}, 0 end
    lw = lw + (#line > 0 and sp or 0) + ww
    line[#line + 1] = { wd[1], wd[2], ww }
  end
  if #line > 0 then lines[#lines + 1] = { line, lw } end
  for i, ln in ipairs(lines) do
    local cx = x
    if align == 'center' then cx = x + (maxw - ln[2]) // 2 end
    for _, wd in ipairs(ln[1]) do
      L.text(cx, y + (i - 1) * lh, wd[1], size, { bold = wd[2] })
      cx = cx + wd[3] + sp
    end
  end
  return #lines * lh
end
U.rich = rich

local function button(x, y, w, h, label, fn, strong, size)
  if strong then vec(function(gg) V.double(gg, x, y, w, h) end) else vec(function(gg) V.rect(gg, x, y, w, h, 2) end) end
  size = size or 25
  center(x, w, y + (h - L.lh(size)) // 2, label, size, strong)
  hit(x, y, w, h, fn)
end

local function icon_text(x, y, parts, size, bold)
  -- parts: { {i=icon, t=text}, ... }; returns width
  local cx = x
  for _, p in ipairs(parts) do
    if p.i then L.sprite('i_' .. p.i, cx, y + 3); cx = cx + 18 end
    if p.t then cx = cx + L.text(cx, y, p.t, size or 20, { bold = bold }) + 4 end
  end
  return cx - x
end
local function icon_text_w(parts, size, bold)
  local w = 0
  for _, p in ipairs(parts) do
    if p.i then w = w + 18 end
    if p.t then w = w + L.width(p.t, size or 20, bold) + 4 end
  end
  return w
end

local function hatch_bar(x, y, w, h, frac)
  local fw = math.floor((w - 4) * math.max(0, math.min(1, frac)))
  if fw > 0 then L.hatch(x + 2, y + 2, fw, h - 4, 4) end
  vec(function(gg) V.rect(gg, x, y, w, h, 1) end)
end

------------------------------------------------------------------ starting fights
local function new_deck()
  local g = R.new(S.seed * 7 + 3)
  local deck = {}
  for _, k in ipairs(D.STARTER) do deck[#deck + 1] = k end
  local pool = {}
  for _, k in ipairs(D.POOL) do pool[#pool + 1] = k end
  R.shuffle(g, pool)
  for i = 1, 6 do deck[#deck + 1] = pool[i] end
  return deck
end

-- the list of practice fights: bosses first, then elites, then skirmishes
local function fight_list()
  local out = {}
  for _, k in ipairs(D.BOSSES) do out[#out + 1] = { name = D.FOES[k].name, foes = { false, k, false }, kind = 'boss' } end
  for _, e in ipairs(D.ELITES) do out[#out + 1] = { name = e.name, foes = e.foes, kind = 'elite' } end
  for _, e in ipairs(D.ENCOUNTERS) do out[#out + 1] = { name = e.name, foes = e.foes, kind = 'skirmish' } end
  return out
end

local function start_fight(enc)
  S.seed = (S.seed * 48271 + (U.clock() % 9973)) % 2147483647
  if S.seed <= 0 then S.seed = 17 end
  S.deck = new_deck()
  local list = fight_list()
  local e = list[enc or (#D.BOSSES + #D.ELITES + R.int(R.new(S.seed), 1, #D.ENCOUNTERS))]
  S.enc = e.name
  S.fight = C.new({ deck = S.deck, foes = e.foes, seed = S.seed, kind = e.kind, name = e.name })
  S.sel, S.view = nil, nil
  if e.kind == 'boss' then S.view = { kind = 'foe', lane = 2 } end   -- the boss portrait opens the fight
  S.screen = 'combat'
end
U.start_fight = start_fight

function U.clock()
  local ok, t = pcall(function() return ctx.clock:millis() end)
  return (ok and tonumber(t)) or 12345
end

------------------------------------------------------------------ title
local function draw_title()
  L.sprite('cover', 0, 0)
  center(66, 382, 46, 'The Great Codex', 20)
  L.sprite('wordmark_cover', 67, 66)
  center(66, 382, 372, 'Three Unfinished Volumes', 20)
  -- plaques are drawn in the cover sprite; labels and tap areas go on top
  center(106, 300, 419, 'Practice Fight', 25, true)
  center(106, 300, 447, 'Sir Escargot, Volume I', 18)
  hit(106, 410, 300, 70, function() start_fight(nil) end)
  center(106, 300, 496 + (50 - L.lh(25)) // 2, 'Choose Encounter', 25)
  hit(106, 496, 300, 50, function() S.screen = 'encounters' end)
  center(106, 300, 558 + (50 - L.lh(25)) // 2, 'Device Test', 25)
  hit(106, 558, 300, 50, function() S.screen = 'test' end)
  center(86, 340, 642, 'Gilt and Verdigris cards', 18)
  local vs = 'Version ' .. VERSION
  text(410 - L.width(vs, 16), 728, vs, 16)
end

local function draw_encounters()
  local list = fight_list()
  local per = 7
  local pages = (#list + per - 1) // per
  S.encpage = math.min(S.encpage or 1, pages)
  center(0, W, 24, 'Choose an encounter', 25)
  L.sprite('rule300', 90, 56)
  local y = 80
  for i = (S.encpage - 1) * per + 1, math.min(#list, S.encpage * per) do
    local e = list[i]
    local names = {}
    for l = 1, 3 do if e.foes[l] then names[#names + 1] = D.FOES[e.foes[l]].name end end
    local yy = y
    vec(function(gg) V.rect(gg, 30, yy, 420, 74, e.kind == 'boss' and 3 or 2) end)
    text(46, y + 10, e.name, 25)
    text(46, y + 42, e.kind == 'boss' and 'Volume I boss' or ((e.kind == 'elite' and 'Elite. ' or '') .. table.concat(names, ', ')), 18)
    local idx = i
    hit(30, y, 420, 74, function() start_fight(idx) end)
    y = y + 84
  end
  center(0, W, 676, 'Page ' .. S.encpage .. ' of ' .. pages .. '. Your deck: starter cards plus 6 random.', 18)
  if S.encpage > 1 then button(30, 710, 130, 50, 'Prev', function() S.encpage = S.encpage - 1 end) end
  button(170, 710, 140, 50, 'Back', function() S.screen = 'title' end)
  if S.encpage < pages then button(320, 710, 130, 50, 'Next', function() S.encpage = S.encpage + 1 end) end
end

------------------------------------------------------------------ combat pieces
local LANE_X = { 0, 160, 320 }
local CARD_POS = {}
for i = 1, 8 do
  local c, r = (i - 1) % 4, (i - 1) // 4
  CARD_POS[i] = { 4 + c * 120, 510 + r * 148 }
end

-- a hand size card (112 x 140) at x, y
local function hand_card(x, y, card, opts)
  local d = D.CARDS[card.key]
  local v = (card.id or 1) % 2 + 1
  L.sprite('hand_' .. d.ink .. '_' .. v, x - 4, y - 4)
  center(x - 4, 30, y + 1, tostring(d.cost), 20, true)
  local nsize = L.width(d.name, 18) > 94 and 16 or 18
  center(x + 4, 106, y + 24 + (nsize == 16 and 1 or 0), d.name, nsize)
  L.sprite('vig_' .. d.pic, x + 12, y + 50)
  local ally = d.type == 'ally'
  local kw = icon_text_w(d.key, 20, true)
  icon_text(x + 4 + (106 - kw) // 2, ally and y + 92 or y + 108, d.key, 20, true)
  if ally then
    L.clear(x + 5, y + 115, 22, 22); L.clear(x + 85, y + 115, 22, 22)
    center(x + 4, 24, y + 115, tostring(d.atk), 20, true)
    center(x + 84, 24, y + 115, tostring(d.hp), 20, true)
    vec(function(gg) V.atk(gg, x + 4, y + 114, 24); V.hp(gg, x + 84, y + 114, 24) end)
  end
  if d.retain then L.sprite('ribbon', x + 80, y - 4) end
  if opts and opts.sel then
    vec(function(gg) V.rect(gg, x - 6, y - 6, 124, 152, 3) end)
  end
end
U.hand_card = hand_card

local function chip(x, y, parts, h)
  h = h or 24
  local w = icon_text_w(parts, 18) + 8
  icon_text(x + 4, y + (h - 20) // 2 - 1, parts, 18)
  vec(function(gg) V.rect(gg, x, y, w, h, 1) end)
  return w
end
local function chip_w(parts) return icon_text_w(parts, 18) + 8 end

local function pill(x, y, ic, t, h)
  h = h or 28
  local w = 9 + 18 + L.width(t, 20, true) + 9
  L.sprite('i_' .. ic, x + 9, y + (h - 16) // 2)
  L.text(x + 27, y + (h - 22) // 2, t, 20, { bold = true })
  vec(function(gg) V.pill(gg, x, y, w, h, 2) end)
  return w
end
local function pill_w(t) return 9 + 18 + L.width(t, 20, true) + 9 end

local function foe_chips(f)
  local out = {}
  if f.faded > 0 then out[#out + 1] = { { i = 'faded', t = tostring(f.faded) } } end
  if f.torn > 0 then out[#out + 1] = { { i = 'torn', t = tostring(f.torn) } } end
  if f.blot > 0 then out[#out + 1] = { { i = 'drop', t = tostring(f.blot) } } end
  if f.barbed > 0 then out[#out + 1] = { { i = 'thorn', t = tostring(f.barbed) } } end
  if f.key == 'creeping_vine' and f.intent.k ~= 'attack' then out[#out + 1] = { { i = 'sword', t = tostring(f.atk) } } end
  return out
end
local function ally_chips(a)
  local out = {}
  if a.guard then out[#out + 1] = { { t = 'Guard' } } end
  if a.barbed > 0 then out[#out + 1] = { { i = 'thorn', t = tostring(a.barbed) } } end
  if a.flourish > 0 then out[#out + 1] = { { i = 'up', t = tostring(a.flourish) } } end
  if a.blot > 0 then out[#out + 1] = { { i = 'drop', t = tostring(a.blot) } } end
  if a.wet then out[#out + 1] = { { t = 'Wet' } } end
  return out
end

-- a row of one pill and chips, centred in a lane; drops chips that do not fit
local function badge_row(x0, y, ic, t, chips, h)
  local w = pill_w(t)
  local list = {}
  for _, c in ipairs(chips) do
    local cw = chip_w(c)
    if w + 4 + cw <= 156 then list[#list + 1] = c; w = w + 4 + cw end
  end
  local x = x0 + (160 - w) // 2
  x = x + pill(x, y, ic, t, h) + 4
  for _, c in ipairs(list) do x = x + chip(x, y + ((h or 28) - 24) // 2, c) + 4 end
end

-- health bar and number; a foe's block sits in a shield in front of the bar
local function hp_row(x0, y, cur, mx, block)
  local t = cur .. '/' .. mx
  local bw = 0
  if block and block > 0 then bw = math.max(26, L.width(tostring(block), 20, true) + 12) + 5 end
  local barw = bw > 0 and 66 or 84
  local w = bw + barw + 6 + L.width(t, 20)
  local x = x0 + (160 - w) // 2
  if bw > 0 then
    local sw, sx = bw - 5, x
    L.clear(sx, y - 8, sw, 28)
    center(sx, sw, y - 9, tostring(block), 20, true)
    vec(function(gg) V.shield(gg, sx, y - 8, sw, 28) end)
    x = x + bw
  end
  hatch_bar(x, y, barw, 14, cur / mx)
  L.text(x + barw + 6, y - 5, t, 20)
end

local function sel_card(F) return S.sel and F.hand[S.sel] end

------------------------------------------------------------------ the full card view
local function draw_card_view(def, title, notes, ally)
  center(0, W, 38, title, 20)
  local cx, cy = 90, 66
  L.sprite('full_' .. def.ink, cx - 8, cy - 8)
  center(cx - 7, 56, cy + 4, tostring(def.cost), 32, true)
  local ns = L.width(def.name, 32) > 200 and 25 or 32
  center(cx + 46, 236, cy + 22 + (ns == 25 and 4 or 0), def.name, ns)
  L.sprite('art_' .. def.pic, cx + 66, cy + 88)
  local typ = ({ ally = 'Ally', spell = 'Spell', charm = 'Charm', curse = 'Curse' })[def.type]
  center(cx, 300, cy + 210, typ, 20)
  local atk, hp = def.atk, def.hp
  if ally then atk, hp = ally.atk, ally.hp end
  rich(cx + 26, cy + 238, def.text, 20, 248, 'center')
  if def.type == 'ally' then
    L.clear(cx + 12, cy + 372, 36, 36); L.clear(cx + 252, cy + 372, 36, 36)
    center(cx + 10, 40, cy + 376, tostring(atk), 25, true)
    center(cx + 250, 40, cy + 376, tostring(hp), 25, true)
    vec(function(gg) V.atk(gg, cx + 10, cy + 370, 40); V.hp(gg, cx + 250, cy + 370, 40) end)
  end
  local y = cy + 430
  for i = 1, math.min(3, #notes) do
    L.sprite('slip', 20, y)
    rich(40, y + 10, notes[i], 18, 400, nil, 20)
    y = y + 82
  end
  hit(0, 32, W, H - 32, function() S.view = nil end, function() S.view = nil end)
end

local function card_notes(key)
  local out = {}
  for _, g in ipairs(D.CARD_GLOSS[key] or {}) do
    local s = D.GLOSS[g]
    local k, rest = s:match('^([^:]+):(.*)$')
    out[#out + 1] = '*' .. k .. ':*' .. rest
  end
  return out
end

------------------------------------------------------------------ combat
local function combat_head(F)
  text(10, 4, F.enc and 'Practice' or '', 20)
  center(0, W, 4, 'Turn ' .. F.turn, 20)
  L.sprite('i_deck', 366, 8)
  text(386, 4, tostring(#F.draw + #F.discard + #F.hand), 20)
  L.sprite('i_menu', 449, 8)
  vec(function(gg) V.rect(gg, 440, 3, 34, 26, 1); V.line(gg, 0, 32, W, 32, 1) end)
  hit(430, 0, 50, 32, function() S.view = { kind = 'menu' } end)
end

local function draw_menu()
  center(0, W, 120, 'Paused', 32)
  button(90, 200, 300, 54, 'Back to the fight', function() S.view = nil end, true)
  button(90, 270, 300, 50, 'Start a new fight', function() start_fight(nil) end)
  button(90, 334, 300, 50, 'Leave to the title', function() S.screen = 'title'; S.fight = nil; S.view = nil end)
  rich(40, 420, 'Hold any card, ally, foe or your hero to read it in full. Tap a card to select it, then tap a lane or foe to play it.', 20, 400, 'center')
end

local function draw_proofread(F)
  local p = F.pending
  center(0, W, 60, 'Proofread', 32)
  rich(40, 104, 'These are the top cards of your draw pile. Tap a card to discard it; the rest stay on top.', 20, 400, 'center')
  local n = #p.cards
  local x0 = (W - (n * 120 - 8)) // 2
  for k = n, 1, -1 do
    local i = n - k + 1          -- show the top card first
    local x, y = x0 + (i - 1) * 120, 220
    hand_card(x, y, p.cards[k], { sel = p.marked[k] })
    if p.marked[k] then center(x, 112, y + 150, 'Discard', 20, true) else center(x, 112, y + 150, 'Keep', 20) end
    local kk = k
    hit(x, y, 112, 170, function() p.marked[kk] = not p.marked[kk] end)
  end
  button(90, 440, 300, 54, 'Done', function() C.resolve(F); S.sel = nil end, true)
end

local function draw_result(F)
  local win = F.over == 'win'
  center(0, W, 90, win and 'Victory' or 'Defeat', 32)
  L.sprite('rule300', 90, 132)
  local lines = win and { 'The page is clear in ' .. F.turn .. ' turns.', 'Sir Escargot has ' .. F.hero.hp .. ' of ' .. F.hero.max .. ' health left.' }
    or { 'Sir Escargot falls on turn ' .. F.turn .. '.', 'The Blot spreads a little further.' }
  for i, s in ipairs(lines) do center(0, W, 160 + (i - 1) * 26, s, 20) end
  button(90, 250, 300, 56, 'Fight again', function() start_fight(nil) end, true)
  button(90, 318, 300, 50, 'Choose Encounter', function() S.screen = 'encounters'; S.fight = nil end)
  button(90, 380, 300, 50, 'Title', function() S.screen = 'title'; S.fight = nil end)
  -- the last events of the fight
  local y = 470
  center(0, W, y, 'The last lines of the fight', 18)
  for i = math.max(1, #F.log - 5), #F.log do y = y + 22; center(0, W, y, F.log[i], 18) end
end

local function draw_combat()
  local F = S.fight
  combat_head(F)
  if S.view and S.view.kind == 'menu' then draw_menu() return end
  if F.over then draw_result(F) return end
  if F.pending then draw_proofread(F) return end
  if S.view then
    local v = S.view
    if v.kind == 'card' then
      local c = v.card
      draw_card_view(D.CARDS[c.key], 'In your hand · ' .. D.CARDS[c.key].name .. ' · tap to close', card_notes(c.key))
    elseif v.kind == 'ally' then
      local a = F.allies[v.lane]
      if not a then S.view = nil else
        local notes = {}
        local t = C.strike_target(F, v.lane)
        local s = '*On the board:* ' .. a.hp .. ' of ' .. a.max .. ' health.'
        if t then s = s .. (a.wet and ' Next turn it strikes ' or ' At the end of your turn it strikes ') .. F.foes[t].name .. ' for ' .. a.atk .. '.' end
        notes[1] = s
        local f = F.foes[v.lane]
        if f then
          local _, _, desc = C.intent(f)
          notes[#notes + 1] = '*Facing:* ' .. f.name .. ', ' .. desc .. '.'
        end
        for _, n in ipairs(card_notes(a.key)) do notes[#notes + 1] = n end
        draw_card_view(D.CARDS[a.key], C.lane_name(v.lane) .. ' lane · ' .. a.name .. ' · tap to close', notes, a)
      end
    elseif v.kind == 'hero' then
      local h = F.hero
      center(0, W, 60, D.HERO.name, 32)
      pic('escargot_head72', 204, 110)
      center(0, W, 196, h.hp .. ' of ' .. h.max .. ' health', 20)
      local lines = {}
      if h.ward > 0 then lines[#lines + 1] = '*Ward ' .. h.ward .. ':* blocks that much damage to you. ' .. D.HERO.trait.name .. ' keeps half of it when your turn starts.' end
      if h.faded > 0 then lines[#lines + 1] = '*Faded for ' .. h.faded .. (h.faded == 1 and ' turn' or ' turns') .. ':* your attacks deal 25 percent less. Strike deals 4.' end
      if h.blot > 0 then lines[#lines + 1] = '*Blot ' .. h.blot .. ':* you lose that much health at the start of your turn, then Blot falls by 1.' end
      lines[#lines + 1] = '*' .. D.HERO.power.name .. ':* ' .. D.HERO.power.text
      if #lines == 1 then table.insert(lines, 1, '*No effects on you.*') end
      local y = 240
      for _, s in ipairs(lines) do
        L.sprite('slip', 20, y)
        rich(40, y + 10, s, 18, 400, nil, 20)
        y = y + 82
      end
      center(0, W, y + 10, 'Tap to close', 20)
      hit(0, 32, W, H - 32, function() S.view = nil end, function() S.view = nil end)
    elseif v.kind == 'foe' then
      local f = F.foes[v.lane]
      if not f then S.view = nil else
        center(0, W, 60, f.name, 32)
        local big = f.boss and (A.has('bossbig_' .. f.key) or L.has_sprite('bossbig_' .. f.key))
        if big then
          if A.has('bossbig_' .. f.key) then pic('bossbig_' .. f.key, 130, 100) else L.sprite('bossbig_' .. f.key, 130, 100) end
        else L.sprite('foe_' .. f.key, 198, 110) end
        local ty = big and 326 or 206
        center(0, W, ty, f.hp .. ' of ' .. f.max .. ' health', 20)
        local _, _, desc = C.intent(f)
        local y = ty + 44
        local lines = { '*Next:* ' .. desc .. '.' }
        if f.block > 0 then lines[#lines + 1] = '*Block ' .. f.block .. ':* the next ' .. f.block .. ' damage to it is blocked. Block ends when its turn starts.' end
        if f.faded > 0 then lines[#lines + 1] = '*Faded:* it deals 25 percent less damage.' end
        if f.torn > 0 then lines[#lines + 1] = '*Torn:* it takes 50 percent more damage.' end
        if f.barbed > 0 then lines[#lines + 1] = '*Barbed ' .. f.barbed .. ':* allies that strike it take ' .. f.barbed .. ' damage.' end
        if f.blot > 0 then lines[#lines + 1] = '*Blot ' .. f.blot .. ':* loses that much health at the start of its turn.' end
        if f.dash then lines[#lines + 1] = '*Dash:* when an ally blocks it, it moves to an open lane before it attacks.' end
        if f.key == 'creeping_vine' then lines[#lines + 1] = '*Grows:* its attack rises each time it Flourishes. Attack now ' .. f.atk .. '.' end
        for _, s in ipairs(lines) do
          L.sprite('slip', 20, y)
          rich(40, y + 10, s, 18, 400, nil, 20)
          y = y + 82
        end
        center(0, W, y + 10, 'Tap to close', 20)
        hit(0, 32, W, H - 32, function() S.view = nil end, function() S.view = nil end)
      end
    end
    return
  end

  local card = sel_card(F)
  local cdef = card and D.CARDS[card.key]
  local tg, tkind = nil, nil
  if card and C.playable(F, S.sel) then tg, tkind = C.targets(F, S.sel) end
  local pv = C.preview(F)

  -- foes
  for l = 1, 3 do
    local f, x0 = F.foes[l], LANE_X[l]
    if f then
      local ic, t = C.intent(f)
      badge_row(x0, 38, ic, t, foe_chips(f))
      if f.boss and L.has_sprite('boss_' .. f.key) then
        L.sprite('boss_' .. f.key, x0 + 32, 62)
        center(x0, 160, 158, D.FOES[f.key].short or f.name, 20)
      else
        L.sprite('foe_' .. f.key, x0 + 38, 70)
        center(x0, 160, 155, f.name, 20)
      end
      hp_row(x0, 186, math.max(0, f.hp), f.max, f.block)
      local lane = l
      if tg and tkind == 'foe' and tg[l] then
        vec(function(gg) V.double(gg, x0 + 4, 35, 152, 174) end)
        hit(x0, 33, 160, 180, function() local ok = C.play(F, S.sel, lane); if ok then S.sel = nil end end, function() S.view = { kind = 'foe', lane = lane } end)
      else
        hit(x0, 33, 160, 180, function() S.sel = nil end, function() S.view = { kind = 'foe', lane = lane } end)
      end
    end
  end
  L.sprite('gutter', 0, 212)

  -- allies
  for l = 1, 3 do
    local a, x0 = F.allies[l], LANE_X[l]
    local lane = l
    if a then
      badge_row(x0, 226, 'sword', tostring(a.atk), ally_chips(a), 26)
      L.sprite('ally_' .. (D.PORTRAIT[a.key] or 'kit'), x0 + 49, 256)
      local nm = a.name
      local nw = 18 + L.width(nm, 20)
      L.sprite('i_' .. ({ gilt = 'sun', verd = 'leaf', neu = 'diamond' })[D.CARDS[a.key].ink], x0 + (160 - nw) // 2, 319)
      text(x0 + (160 - nw) // 2 + 18, 314, nm, 20)
      if pv.falls[l] then
        local w = 84 + 6 + L.width('Falls', 20, true)
        local x = x0 + (160 - w) // 2
        L.sprite('falls_bar', x, 340)
        L.text(x + 90, 335, 'Falls', 20, { bold = true })
      else
        hp_row(x0, 340, a.hp, a.max)
      end
    end
    if tg and tg[l] and (tkind == 'lane' or tkind == 'ally') then
      if a then
        vec(function(gg) V.double(gg, x0 + 4, 222, 152, 134) end)
      else
        L.sprite('lane_open', x0 + 16, 224)
        L.sprite('i_plus', x0 + 69, 244)
        center(x0, 160, 268, 'Open lane', 20, true)
        center(x0, 160, 292, 'Tap to play', 18)
        center(x0, 160, 312, cdef.name, 18)
      end
      hit(x0, 220, 160, 136, function() local ok = C.play(F, S.sel, lane); if ok then S.sel = nil end end,
        a and function() S.view = { kind = 'ally', lane = lane } end or nil)
    elseif a then
      hit(x0, 220, 160, 136, function() S.sel = nil end, function() S.view = { kind = 'ally', lane = lane } end)
    end
  end

  -- the hero plate
  local h = F.hero
  L.sprite('plate', 6, 356)
  pic('escargot_head72', 21, 371)
  vec(function(gg) V.rect(gg, 16, 366, 82, 82, 2); V.rect(gg, 19, 369, 76, 76, 1) end)
  do
    -- effects on the hero: icon and number after the name (hold the plate to read them)
    local chips = {}
    if h.faded > 0 then chips[#chips + 1] = { { i = 'faded', t = tostring(h.faded) } } end
    if h.blot > 0 then chips[#chips + 1] = { { i = 'drop', t = tostring(h.blot) } } end
    if #chips == 0 then text(108, 362, D.HERO.name, 25) else
      text(108, 366, D.HERO.name, 20)
      local cx = 112 + L.width(D.HERO.name, 20)
      for _, c in ipairs(chips) do chip(cx, 365, c); cx = cx + chip_w(c) + 4 end
    end
  end
  L.sprite('i_heart', 108, 397)
  hatch_bar(128, 396, 100, 16, h.hp / h.max)
  text(234, 391, h.hp .. '/' .. h.max, 20)
  L.sprite('i_wardh', 108, 425)
  text(127, 420, tostring(h.ward), 20, { bold = true })
  local px = 127 + L.width(tostring(h.ward), 20, true) + 8
  for i = 1, h.inkmax do
    local nm = i <= h.ink and 'pip_on' or (i <= math.min(F.turn + 1, h.inkmax) and 'pip_off' or 'pip_cap')
    L.sprite(nm, px + (i - 1) * 17, 426)
  end
  px = px + h.inkmax * 17 + 4
  local tk = pv.loss > 0 and ('Takes ' .. pv.loss) or 'Safe'
  local tw = L.width(tk, 18) + 12
  text(px + 6, 422, tk, 18)
  vec(function(gg) V.rect(gg, px, 421, tw, 24, pv.loss > 0 and 3 or 1) end)
  -- hero power and end turn
  local pok = C.power_ok(F)
  L.sprite('seal28', 340, 371)
  center(340, 28, 372, tostring(D.HERO.power.cost), 20, true)
  text(374, 372, D.HERO.power.name, 20)
  vec(function(gg) V.rect(gg, 334, 366, 134, 40, pok and 2 or 1) end)
  if F.hero.power then vec(function(gg) V.line(gg, 372, 386, 462, 386, 1) end) end
  hit(334, 366, 134, 40, function() C.power(F); S.sel = nil end)
  center(334, 134, 420, 'End Turn', 20, true)
  vec(function(gg) V.double(gg, 334, 412, 134, 42) end)
  hit(334, 412, 134, 42, function() S.sel = nil; C.end_turn(F) end)
  hit(6, 356, 320, 104, function() S.sel = nil end, function() S.view = { kind = 'hero' } end)

  -- the readout
  local l1, l2 = '', ''
  local playbtn = false
  if card then
    l1 = '*' .. cdef.name .. ':* ' .. cdef.text
    local ok, why = C.playable(F, S.sel)
    if not ok then l2 = why
    elseif cdef.target == 'none' then l2 = 'Tap Play, or tap the card again to read it.'; playbtn = true
    elseif cdef.target == 'foe' then
      l2 = 'Tap a foe to play it.'
      if card.key == 'strike' and F.hero.faded > 0 then l2 = '*Faded:* deals 4. Tap a foe to play it.' end
    elseif cdef.target == 'ally' then l2 = 'Tap an ally to play it.'
    else l2 = 'Tap a lane to play it. A full lane is overwritten.' end
  else
    local n = #F.log
    l1 = F.log[n - 1] or ''
    l2 = F.log[n] or 'Tap a card to select it. Hold to read it.'
  end
  local maxw = playbtn and 368 or 400
  local lines = {}
  local h1 = rich(10, 462, l1, 18, maxw, nil, 21)
  if h1 <= 21 then rich(10, 483, l2, 18, maxw, nil, 21) end
  if playbtn then
    button(388, 464, 84, 38, 'Play', function() local ok = C.play(F, S.sel, nil); if ok then S.sel = nil end end, true, 20)
  else
    L.sprite('i_deck', 404, 476); text(422, 471, tostring(#F.draw), 20)
    L.sprite('i_discard', 440, 476); text(458, 471, tostring(#F.discard), 20)
  end
  vec(function(gg) V.line(gg, 0, 506, W, 506, 1) end)

  -- the hand
  for i, c in ipairs(F.hand) do
    local x, y = CARD_POS[i][1], CARD_POS[i][2]
    local issel = S.sel == i
    if issel then y = y - 5 end
    hand_card(x, y, c, { sel = issel })
    local idx = i
    hit(x, y, 112, 140, function()
      if S.sel == idx then S.view = { kind = 'card', card = F.hand[idx] }
      else S.sel = idx end
    end, function() S.view = { kind = 'card', card = F.hand[idx] } end)
  end
  if #F.hand == 0 then center(0, W, 620, 'No cards in hand. Tap End Turn.', 20) end
  hit(0, 506, W, 294, function() S.sel = nil end)
  -- make the hand cards win over the empty hand area
  for i = #HITS, 1, -1 do
    if HITS[i].y == 506 and HITS[i].h == 294 then table.insert(HITS, 1, table.remove(HITS, i)); break end
  end
end

------------------------------------------------------------------ device test
local function draw_test()
  center(0, W, 8, 'Device Test', 25)
  local y = 46
  text(16, y, '1. 8 bit BMP, 16 greys, black to white', 18); y = y + 22
  pic('ramp8', 16, y); y = y + 48
  text(16, y, '2. JPEG, the same 16 greys', 18); y = y + 22
  pic('ramp_jpg', 16, y); y = y + 48
  text(16, y, '3. 4 bit BMP, the same 16 greys', 18); y = y + 22
  pic('ramp4', 16, y); y = y + 48
  text(16, y, '4. Four tone portrait (black, two greys, white)', 18)
  pic('escargot_head72', 16, y + 24)
  rich(104, y + 28, 'Count the distinct greys in each ramp and photograph this page.', 18, 360, nil, 20)
  y = y + 106
  for _, s in ipairs({ 16, 18, 20, 25, 32 }) do
    text(16, y, s .. ' px: ' .. (s >= 25 and 'Paladin, Guard. Ward 4.' or 'Paladin, Guard. First Word: Ward 4.'), s)
    y = y + L.lh(s) + 4
  end
  text(16, y, 'The firmware font, for comparison:', 18)
  local fy = y + 22
  vec(function(gg) pcall(function() gg:text(16, fy, 'Paladin, Guard. First Word: Ward 4.', { font = ctx.fonts.small }) end) end)
  y = y + 52
  local fails = {}
  for _, n in ipairs({ 'ramp8', 'ramp_jpg', 'ramp4', 'escargot_head72' }) do if A.failed(n) then fails[#fails + 1] = n end end
  text(16, y, 'Last paper layer: ' .. L.last_ms .. ' ms, ' .. L.builds .. ' builds, mode ' .. L.mode, 18); y = y + 22
  text(16, y, 'Refused pictures: ' .. (#fails > 0 and table.concat(fails, ', ') or 'none'), 18)
  button(90, 742, 300, 48, 'Back', function() S.screen = 'title' end)
end

------------------------------------------------------------------ frame
function U.draw(gg)
  HITS, VEC, PICS = {}, {}, {}
  L.begin()
  if S.screen == 'title' then draw_title()
  elseif S.screen == 'encounters' then draw_encounters()
  elseif S.screen == 'combat' and S.fight then draw_combat()
  elseif S.screen == 'test' then draw_test()
  else S.screen = 'title'; draw_title() end
  local names = {}
  for _, p in ipairs(PICS) do names[#names + 1] = p[1] end
  A.keep(names)
  L.flush(gg)
  for _, p in ipairs(PICS) do
    if not A.draw(gg, p[1], p[2], p[3]) then
      local n = p[1]
      pcall(function() gg:rect(p[2], p[3], 40, 20, { line_width = 1 }) end)
    end
  end
  for _, f in ipairs(VEC) do f(gg) end
  return #VEC
end

function U.tap(x, y)
  local t = find(x, y, 'tap')
  if t then t.tap() return true end
  return false
end

function U.long(x, y)
  local t = find(x, y, 'long')
  if t then t.long() return true end
  return U.tap(x, y)
end

function U.back()
  if S.screen == 'combat' then
    if S.view then S.view = nil return true end
    if S.sel then S.sel = nil return true end
    if S.fight and S.fight.pending then return true end
    S.view = { kind = 'menu' } return true
  end
  if S.screen ~= 'title' then S.screen = 'title' return true end
  return false
end

U.HITS = function() return HITS end
return U
