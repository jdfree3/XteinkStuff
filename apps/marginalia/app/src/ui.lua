-- Screens for milestone 1: title, encounter list, combat (with card view, foe view and the
-- Proofread picker), the result page and the device test page. Each screen draws into the paper
-- layer (text and sprites), then vectors and pictures on top, and registers its tap areas.
local L = require('layer')
local V = require('vec')
local A = require('art')
local C = require('combat')
local D = require('data')
local R = require('rng')
local RU = require('runui')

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
-- a four tone picture; skipped while the picture data cannot be read or this picture just failed
-- (its 1 bit fallback is drawn instead), so a failure never makes the screen redraw again and again
local function pic(name, x, y)
  local data = A.has(name) or name:sub(1, 2) == 'S|'
  if data and (A.failed(name) or not A.ok()) then return end
  PICS[#PICS + 1] = { name, x, y }
end

local function text(x, y, s, size, opts) return L.text(x, y, s, size or 20, opts) end
local function center(x, w, y, s, size, bold) return L.text(x, y, s, size or 20, { align = 'center', w = w, bold = bold }) end

-- engravings in the picture data: lane sprites, large portraits, card pictures
local ART_KEY = { bookworm = 'book_worm' }
local function ally_art(key) return 'ally_' .. (ART_KEY[key] or key) end
local function card_art(key) return 'cardview_' .. (ART_KEY[key] or key) end
local function art_ok(name) return A.has(name) and A.ok() and not A.failed(name) end
-- a foe's engravings: lane size and large (the Wyvern heads, the wide Leviathan, the Unwriter)
local function lane_art(key) return 'lane_' .. (D.FOE_ART[key] or D.FOES[key].art or key) end
local function big_art(key) return 'big_' .. (D.FOE_BIG[key] or D.FOES[key].art or key) end

-- rich text: *bold* segments, wrapped to maxw; returns the height used
local function rich(x, y, s, size, maxw, align, lh, maxlines)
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
  while maxlines and #lines > maxlines do table.remove(lines) end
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
  for _, k in ipairs(D.starter(D.HERO.ink, D.SECOND)) do deck[#deck + 1] = k end
  local pool = {}
  for _, k in ipairs(D.POOL) do
    local ink = D.CARDS[k].ink
    if ink == D.HERO.ink or ink == D.SECOND or ink == 'neu' then pool[#pool + 1] = k end
  end
  R.shuffle(g, pool)
  for i = 1, 6 do deck[#deck + 1] = pool[i] end
  return deck
end

-- the list of practice fights, Volume by Volume: bosses first, then elites, then skirmishes
local FIGHTS = nil
local function fight_list()
  if FIGHTS then return FIGHTS end
  local out = {}
  for v = 1, 3 do
    for _, k in ipairs(D.BOSSES[v]) do out[#out + 1] = { name = D.BOSS[k].name, foes = D.BOSS[k].foes, kind = 'boss', vol = v } end
    for _, e in ipairs(D.ELITES) do if e.vol == v then out[#out + 1] = { name = e.name, foes = e.foes, kind = 'elite', vol = v } end end
    for _, e in ipairs(D.ENCOUNTERS) do if e.vol == v then out[#out + 1] = { name = e.name, foes = e.foes, kind = 'skirmish', vol = v } end end
  end
  FIGHTS = out
  return out
end

local function start_fight(enc)
  S.seed = (S.seed * 48271 + (U.clock() % 9973)) % 2147483647
  if S.seed <= 0 then S.seed = 17 end
  D.set_hero(S.pick_hero or 'escargot', S.pick_ink)
  S.deck = new_deck()
  local list = fight_list()
  if not enc then
    local sk = {}
    for i, f in ipairs(list) do if f.kind == 'skirmish' and f.vol == 1 then sk[#sk + 1] = i end end
    enc = sk[R.int(R.new(S.seed), 1, #sk)]
  end
  local e = list[enc]
  S.enc = e.name
  S.fight = C.new({ deck = S.deck, foes = e.foes, seed = S.seed, kind = e.kind, name = e.name, hero_key = D.HERO.key })
  S.sel, S.view = nil, nil
  if e.kind == 'boss' then                                           -- the boss portrait opens the fight
    for l = 3, 1, -1 do if e.foes[l] then S.view = { kind = 'foe', lane = l } end end
  end
  S.screen = 'combat'
end
U.start_fight = start_fight
U.fight_list = fight_list

function U.clock()
  local ok, t = pcall(function() return ctx.clock:millis() end)
  return (ok and tonumber(t)) or 12345
end

------------------------------------------------------------------ the stepped end of turn
-- End Turn resolves one character at a time, U.cfg.delay ms apart (ctx:after), or one per tap
-- when U.cfg.manual is set (Settings). A tap always goes on at once. Without a working ctx:after the
-- game waits for taps (U.no_timer).
local function clock_ms() local ok, t = pcall(function() return ctx.clock:millis() end); return ok and tonumber(t) or 0 end
U.DELAYS = { 500, 1000, 1500, 2000, 3000, 5000 }
U.cfg = { delay = 1500, manual = false, timing = false }
U.no_timer = false
local function by_tap() return U.cfg.manual or U.no_timer end

-- settings live in storage as k=v lines
function U.load_settings()
  local ok, d = pcall(function() return ctx.storage:read('settings') end)
  if not ok or type(d) ~= 'string' then return end
  local delay = tonumber(d:match('delay=(%d+)'))
  for _, v in ipairs(U.DELAYS) do if v == delay then U.cfg.delay = v end end
  U.cfg.manual = d:match('manual=1') ~= nil
  U.cfg.timing = d:match('timing=1') ~= nil
end
local function save_settings()
  pcall(function() ctx.storage:write('settings', 'delay=' .. U.cfg.delay .. '\nmanual=' .. (U.cfg.manual and 1 or 0)
    .. '\ntiming=' .. (U.cfg.timing and 1 or 0) .. '\n') end)
end
local function secs(ms)
  local s = string.format('%g', ms / 1000)
  return s .. (s == '1' and ' second' or ' seconds')
end
U.err = nil
local function advance()
  local F = S.fight
  if not F or not F.res then return end
  local r = F.res
  if r.summary then C.finish(F); U.save() return end
  r.n = (r.n or 0) + 1
  if not C.step(F) then
    if F.over then C.finish(F); U.save()
    else r.summary = C.summary(F); r.act = nil; r.fx = {} end     -- wait for a tap on the summary
  end
end
U.advance = advance
-- the run is saved after every input and every finished turn (never in the middle of the steps)
U.inputs, U.save_ms, U.saves, U.saves_skipped = 0, 0, 0, 0
function U.save()
  if S.screen == 'run' and S.run then
    local t0 = clock_ms()
    RU.save()
    U.save_ms = clock_ms() - t0
  end
end

function U.end_turn(keep)
  local F = S.fight
  if not F then return end
  if F.res then advance() return end
  if C.begin(F, keep) then advance() end
end

-- play the selected card, or use the selected Vial, at a lane (nil for no target)
function U.act(F, lane)
  if S.psel then
    if C.power(F, lane) then S.psel = nil end
  elseif S.vsel then
    if C.use_vial(F, S.vsel, lane) then S.vsel = nil end
  elseif S.sel then
    if C.play(F, S.sel, lane) then S.sel = nil end
  end
end

-- after a frame that shows a step: ask for the next one RES_MS later (once per step)
local function arm()
  local F = S.fight
  if not F or not F.res or F.res.summary or by_tap() or F.res.armed == F.res.n then return end
  F.res.armed = F.res.n
  local tok = F.res.n
  local ok = pcall(function()
    ctx:after(U.cfg.delay, function()
      local ok2, e = pcall(function()
        local G = S.fight
        if G and G.res and G.res.n == tok then advance() end
      end)
      if not ok2 then U.err = tostring(e) end
      pcall(function() ctx:invalidate() end)
    end)
  end)
  if not ok then U.no_timer = true end
end

------------------------------------------------------------------ title
local function draw_title()
  L.sprite('cover', 0, 0)
  -- the five ink engravings in the medallion's roundels (the cover leaves them empty)
  for _, ic in ipairs({ { 'sun', 238, 198 }, { 'flame', 287, 234 }, { 'quill', 269, 292 }, { 'leaf', 207, 292 }, { 'drop', 189, 234 } }) do
    -- 1 bit copies in the paper layer (0.3.4): the title builds no pictures, so none can wait
    if not L.try_sprite('d_icon36_' .. ic[1], ic[2], ic[3]) then L.sprite('i_' .. ic[1], ic[2] + 10, ic[3] + 10) end
  end
  center(66, 382, 46, 'The Great Codex', 20)
  L.sprite('wordmark_cover', 67, 66)
  center(66, 382, 372, 'Three Unfinished Volumes', 20)
  -- plaques are drawn in the cover sprite; labels and tap areas go on top
  local pk = RU.peek()
  if pk then
    center(106, 300, 419, 'Continue', 25, true)
    center(106, 300, 447, D.HEROES[pk.hero or 'escargot'].name .. ', ' .. pk.where .. ', ' .. pk.hp .. ' of ' .. pk.max, 18)
    hit(106, 410, 300, 70, function() if not RU.resume() then RU.new_run() end end)
  else
    center(106, 300, 419, 'Begin a Run', 25, true)
    center(106, 300, 447, 'Choose a hero and two inks', 18)
    hit(106, 410, 300, 70, function() S.screen = 'heroes' end)
  end
  center(106, 300, 496 + (50 - L.lh(25)) // 2, 'Practice Fight', 25)
  hit(106, 496, 300, 50, function() S.screen = 'encounters' end)
  center(106, 145, 558 + (50 - L.lh(20)) // 2, 'Settings', 20)
  hit(106, 558, 145, 50, function() S.screen = 'settings'; S.from = 'title' end)
  center(261, 145, 558 + (50 - L.lh(20)) // 2, 'Device Test', 20)
  hit(261, 558, 145, 50, function() S.screen = 'test' end)
  center(86, 340, 642, 'Five heroes, five inks', 18)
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
    local vn = 'Volume ' .. D.ROMAN[e.vol] .. '. '
    text(46, y + 42, e.kind == 'boss' and (vn .. 'Boss') or (vn .. (e.kind == 'elite' and 'Elite. ' or '') .. table.concat(names, ', ')), 18)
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

-- card and ally engravings are 1 bit copies drawn into the paper layer (0.3.2): no picture of their
-- own, so playing a card or placing an ally rebuilds nothing but the layer
L.provider = function(name) if name:sub(1, 2) == 'd_' then return A.bits1(name) end end

-- a hand size card (112 x 140) at x, y; a Revised card shows its revised numbers and a +
-- the ink's symbol from the title medallion on the top edge of a card (the frame's own mark when the
-- symbol cannot be read; neutral cards keep their diamond)
local function ink_mark(ink, x, y, size)
  local ic = D.INK_ICON[ink]
  if not ic then return end
  local nm = 'd_icon' .. size .. '_' .. ic
  if A.has(nm) and L.ready(nm) then                       -- loaded: clear the frame mark, then draw it
    L.clear(x, y, size, size)
    L.sprite(nm, x, y)
  end
end

local function hand_card(x, y, card, opts)
  local d = D.def(card)
  local v = (card.id or 1) % 2 + 1
  local frame = 'hand_' .. d.ink .. '_' .. v
  L.sprite(frame, x - 4, y - 4)
  ink_mark(d.ink, x + 50, y - 2, 18)
  center(x - 4, 30, y + 1, tostring(d.cost), 20, true)
  local nm = D.card_name(card)
  local nsize = L.width(nm, 18) > 96 and 16 or 18
  center(x + 4, 106, y + 24 + (nsize == 16 and 1 or 0), nm, nsize)
  -- the engraving for the card: by its own key first, then by its picture (allies 60 x 44 at x + 27,
  -- spells and charms 84 x 42 at x + 14); the line vignette when it cannot be read
  local hp = 'd_handpic_' .. (ART_KEY[d.ckey or d.pic] or d.ckey or d.pic)
  if not A.has(hp) then hp = 'd_handpic_' .. (ART_KEY[d.pic] or d.pic) end
  local ally = d.type == 'ally'
  if not (A.has(hp) and L.try_sprite(hp, x + (ally and 27 or 14), y + (ally and 47 or 48))) then
    if L.has_sprite('vig_' .. d.pic) then L.sprite('vig_' .. d.pic, x + 12, y + 50)
    elseif D.INK_ICON[d.ink] then L.try_sprite('d_icon36_' .. D.INK_ICON[d.ink], x + 38, y + (ally and 50 or 52))
    else L.sprite('i_diamond', x + 50, y + 62) end
  end
  local ks = 20
  local kw = icon_text_w(d.key, 20, true)
  if kw > 100 then ks = 18; kw = icon_text_w(d.key, 18, true) end
  icon_text(x + 4 + (106 - kw) // 2, (ally and y + 92 or y + 108) + (20 - ks) // 2, d.key, ks, true)
  if ally then
    L.clear(x + 5, y + 115, 22, 22); L.clear(x + 85, y + 115, 22, 22)
    center(x + 4, 24, y + 115, tostring(d.atk), 20, true)
    center(x + 84, 24, y + 115, tostring(d.hp), 20, true)
    vec(function(gg) V.atk(gg, x + 4, y + 114, 24); V.hp(gg, x + 84, y + 114, 24) end)
  end
  if d.retain then L.sprite('ribbon', x + 80, y - 4) end
  -- rarity seal at the foot: open common, half uncommon, full rare (starters and tokens have none)
  if (d.rar == 'c' or d.rar == 'u' or d.rar == 'r') and d.type ~= 'curse' and not d.token then
    L.clear(x + 49, y + 127, 15, 15)
    L.sprite('rar_' .. d.rar .. '13', x + 50, y + 128)
  end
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
  -- an ally played this turn waits: it first strikes at the end of your next turn
  if a.wet then out[#out + 1] = { { t = 'Next turn' } } end
  if a.guard then out[#out + 1] = { { t = 'Guard' } } end
  if a.barbed > 0 then out[#out + 1] = { { i = 'thorn', t = tostring(a.barbed) } } end
  if a.flourish > 0 then out[#out + 1] = { { i = 'up', t = tostring(a.flourish) } } end
  if a.blot > 0 then out[#out + 1] = { { i = 'drop', t = tostring(a.blot) } } end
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
local function draw_card_view(def, title, notes, ally, shown_name)
  center(0, W, 42, title, 20)
  local cx, cy = 90, 66
  L.sprite('full_' .. def.ink, cx - 8, cy - 8)
  ink_mark(def.ink, cx - 8 + 146, cy - 8 + 5, 26)
  center(cx - 7, 56, cy + 4, tostring(def.cost), 32, true)
  local dn = shown_name or def.name
  local ns = L.width(dn, 32) > 200 and 25 or 32
  center(cx + 46, 236, cy + 22 + (ns == 25 and 4 or 0), dn, ns)
  local ca = (def.ckey and art_ok(card_art(def.ckey))) and card_art(def.ckey) or card_art(def.pic)
  if art_ok(ca) then pic(ca, cx + 82, cy + 66)
  elseif L.has_sprite('art_' .. def.pic) then L.sprite('art_' .. def.pic, cx + 66, cy + 88)
  elseif D.INK_ICON[def.ink] and art_ok('icon96_' .. D.INK_ICON[def.ink]) then pic('icon96_' .. D.INK_ICON[def.ink], cx + 102, cy + 86) end
  local typ = ({ ally = 'Ally', spell = 'Spell', charm = 'Charm', curse = 'Curse' })[def.type]
  local rr = def.type ~= 'curse' and not def.token and ({ c = 'Common', u = 'Uncommon', r = 'Rare', s = 'Starter' })[def.rar]
  center(cx, 300, cy + 210, rr and (typ .. ' · ' .. rr) or typ, 20)
  if rr and def.rar ~= 's' then L.clear(cx + 139, cy + 393, 22, 22); L.sprite('rar_' .. def.rar .. '20', cx + 140, cy + 394) end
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
  local X = S.run
  if X and X.fight == F then
    local wh = RU.where(X)
    text(10, 5, wh, 25)
    -- Vial slots: tap one to use it
    local vx = 20 + L.width(wh, 25)
    for i = 1, D.VIAL_SLOTS do
      local v = F.vials[i]
      local x = vx + (i - 1) * 28
      L.sprite(v and 'b_vial' or 'b_vial_empty', x, 9)
      if v then
        local slot = i
        if S.vsel == i then vec(function(gg) V.rect(gg, x - 3, 6, 28, 29, 2) end) end
        hit(x - 4, 0, 28, 36, function() S.sel = nil; S.vsel = (S.vsel ~= slot) and slot or nil end,
          function() S.sel = nil; S.vsel = slot end)
      end
    end
  else
    text(10, 5, 'Practice', 25)
  end
  center(170, 120, 5, 'Turn ' .. F.turn, 25)
  text(304, 8, 'Log', 20)
  L.sprite('b_deck', 358, 9)
  text(383, 5, tostring(#F.draw + #F.discard + #F.hand), 25)
  L.sprite('b_menu', 446, 9)
  vec(function(gg) V.rect(gg, 436, 6, 40, 28, 1); V.rect(gg, 296, 6, 50, 28, 1); V.line(gg, 0, 36, W, 36, 1) end)
  hit(430, 0, 50, 36, function() if X and X.fight == F then S.rv = { kind = 'menu' } else S.view = { kind = 'menu' } end end)
  hit(290, 0, 60, 36, function() S.view = { kind = 'lastturn' } end)
end

local function draw_menu()
  center(0, W, 120, 'Paused', 32)
  button(90, 200, 300, 54, 'Back to the fight', function() S.view = nil end, true)
  button(90, 270, 300, 50, 'Start a new fight', function() start_fight(nil) end)
  button(90, 334, 300, 50, 'Leave to the title', function() S.screen = 'title'; S.fight = nil; S.view = nil end)
  button(90, 398, 300, 50, 'Settings', function() S.screen = 'settings'; S.from = 'combat'; S.view = nil end)
  rich(40, 480, 'Hold any card, ally, foe or your hero to read it in full. Tap a card to select it, then tap a lane or foe to play it.', 20, 400, 'center')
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

-- Redraft: pick a card from the discard pile to return to the hand (12 to a page, newest first)
local function draw_redraft(F)
  center(0, W, 50, 'Redraft', 32)
  center(0, W, 96, 'Tap a card in your discard pile, then Return it to your hand.', 18)
  local n = #F.discard
  local pages = math.max(1, (n + 11) // 12)
  S.rdpage = math.min(S.rdpage or 1, pages)
  for j = 0, 11 do
    local idx = n - ((S.rdpage - 1) * 12 + j)
    if idx < 1 then break end
    local x, y = 4 + (j % 4) * 120, 130 + (j // 4) * 150
    hand_card(x, y, F.discard[idx], { sel = S.rdsel == idx })
    if S.rdsel == idx then vec(function(gg) V.rect(gg, x - 3, y - 3, 118, 146, 3) end) end
    local ii = idx
    hit(x, y, 112, 140, function() S.rdsel = ii end)
  end
  if pages > 1 then
    center(0, W, 600, 'Page ' .. S.rdpage .. ' of ' .. pages, 18)
    if S.rdpage > 1 then button(20, 590, 120, 44, 'Back', function() S.rdpage = S.rdpage - 1; S.rdsel = nil end, false, 20) end
    if S.rdpage < pages then button(340, 590, 120, 44, 'More', function() S.rdpage = S.rdpage + 1; S.rdsel = nil end, false, 20) end
  end
  if S.rdsel and F.discard[S.rdsel] then
    button(90, 660, 300, 54, 'Return to hand', function() C.resolve(F, S.rdsel); S.rdsel = nil; S.rdpage = nil; S.sel = nil end, true)
  end
end

-- Recopy, Pumice and Scrape Clean: pick a card in your hand to copy or to Erase
local function draw_pick_hand(F)
  local copy = F.pending.mode == 'copy'
  center(0, W, 50, copy and 'Recopy' or 'Erase a card', 32)
  center(0, W, 96, copy and 'Tap a card in your hand to copy it.' or 'Tap a card in your hand to Erase it for this fight.', 18)
  for j = 0, math.min(#F.hand, 12) - 1 do
    local idx = j + 1
    local x, y = 4 + (j % 4) * 120, 130 + (j // 4) * 150
    hand_card(x, y, F.hand[idx], {})
    if S.pksel == idx then vec(function(gg) V.rect(gg, x - 3, y - 3, 118, 146, 3) end) end
    hit(x, y, 112, 140, function() S.pksel = idx end)
  end
  if #F.hand == 0 then C.resolve(F, nil) end
  if S.pksel and F.hand[S.pksel] then
    button(90, 660, 300, 54, copy and 'Copy it' or 'Erase it', function() C.resolve(F, S.pksel); S.pksel = nil; S.sel = nil end, true)
  end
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

------------------------------------------------------------------ following the end of turn
-- arrows between lanes: ally to foe go up at x + 66, foe to ally down at x + 94, foe to hero down
-- at x + 112, so they never share a line; dashed for the plan, heavy while a step resolves
local function seg(gg, x1, y1, x2, y2, lw, dashed)
  local len = math.abs(x2 - x1) + math.abs(y2 - y1)
  if not dashed or len < 24 then V.line(gg, x1, y1, x2, y2, lw) return end
  local dx, dy = (x2 > x1 and 1 or (x2 < x1 and -1 or 0)), (y2 > y1 and 1 or (y2 < y1 and -1 or 0))
  local d = 0
  while d < len do
    local e = math.min(len, d + 9)
    V.line(gg, x1 + dx * d, y1 + dy * d, x1 + dx * e, y1 + dy * e, lw)
    d = e + 5
  end
end
-- a solid arrow head (a small black mark reads at a glance on the panel)
local function head(gg, x, y, up, lw)
  local t = up and -11 or 11
  gg:polygon({ x - 7, y - t, x + 7, y - t, x, y }, { fill = true })
end
-- ally to foe: up at x + 66, across at y 217, into the foe's health row; foe to ally: down at
-- x + 94, across at y 209, into the ally's badge; foe to hero: straight down at x + 112, stopping
-- above the lane notes row so it never covers a word
local function arrow(gg, fk, fl, tk, tl, heavy)
  local lw, dashed = heavy and 3 or 2, not heavy
  if fk == 'ally' and tk == 'foe' then
    local xa, xt = LANE_X[fl] + 66, LANE_X[tl] + 66
    if fl == tl then seg(gg, xa, 226, xa, 214, lw, dashed)
    else seg(gg, xa, 226, xa, 217, lw, dashed); seg(gg, xa, 217, xt, 217, lw, dashed); seg(gg, xt, 217, xt, 214, lw, dashed) end
    head(gg, xt, 203, true, lw)
  elseif fk == 'foe' and tk == 'ally' then
    local xf, xt = LANE_X[fl] + 94, LANE_X[tl] + 94
    if fl == tl then seg(gg, xf, 206, xf, 215, lw, dashed)
    else seg(gg, xf, 206, xf, 209, lw, dashed); seg(gg, xf, 209, xt, 209, lw, dashed); seg(gg, xt, 209, xt, 215, lw, dashed) end
    head(gg, xt, 226, false, lw)
  elseif fk == 'foe' and tk == 'hero' then
    local xf = LANE_X[fl] + 112
    seg(gg, xf, 206, xf, 327, lw, dashed)
    head(gg, xf, 338, false, lw)
  end
end

-- one step's effects, gathered per target: k .. lane -> totals
local function step_fx(res)
  local out = {}
  for _, e in ipairs(res and res.fx or {}) do
    local key = e.k .. (e.l or 0)
    local t = out[key]
    if not t then t = { k = e.k, l = e.l, n = 0, b = 0, w = 0, hits = 0, block = 0, ward = 0, grow = 0 }; out[key] = t end
    if e.n then t.n = t.n + e.n; t.b = t.b + (e.b or 0); t.w = t.w + (e.w or 0); t.hits = t.hits + 1 end
    if e.dead then t.dead = true end
    if e.block then t.block = t.block + e.block end
    if e.ward then t.ward = t.ward + e.ward end
    if e.grow then t.grow = t.grow + e.grow end
    if e.summon then t.summon = true end
    if e.note then t.note = e.note end
  end
  return out
end

-- the words shown on a target for this step, fitted to maxw
local function fx_words(t, maxw)
  local c = {}
  if t.dead then c = { t.k == 'foe' and 'Blotted out' or 'Falls' }
  elseif t.summon then c = { 'Joins' }
  elseif t.hits > 0 then
    local saved, sw = t.b + t.w, t.k == 'hero' and 'warded' or 'blocked'
    if t.n == 0 then c = { 'All ' .. saved .. ' ' .. sw, saved .. ' ' .. sw }
    else
      local hs = t.hits > 1 and (', ' .. t.hits .. ' hits') or ''
      if saved > 0 then c = { t.n .. ' damage, ' .. saved .. ' ' .. sw, t.n .. ' damage' .. hs, t.n .. ' damage' }
      else c = { t.n .. ' damage' .. hs, t.n .. ' damage' } end
    end
  elseif t.block > 0 then c = { 'Block +' .. t.block }
  elseif t.ward > 0 then c = { 'Ward +' .. t.ward }
  elseif t.grow > 0 then c = { 'Grows +' .. t.grow }
  elseif t.note then c = { t.note }
  else return nil end
  for _, s in ipairs(c) do if L.width(s, 20, true) <= maxw then return s, 20 end end
  return c[#c], 18
end

local PHASE = { ally = 'Your allies strike', blot = 'Blot on the foes', foe = 'The foes act' }

-- the lower half while the turn resolves: what just happened, large, then the turn so far
local function draw_res_panel(F)
  local res = F.res
  if res.summary then
    center(0, W, 514, 'End of turn ' .. (res.turn or F.turn), 25, true)
    local y = 552
    if #res.summary == 0 then center(0, W, y, 'No one lost health.', 20); y = y + 26 end
    for _, c in ipairs(res.summary) do
      local s
      if c.new then s = '*' .. c.name .. '* joins with ' .. c.to .. ' health'
      elseif c.gone then s = '*' .. c.name .. '* ' .. c.gone .. ' (had ' .. c.from .. ')'
      else s = '*' .. c.name .. ':* ' .. c.from .. ' to ' .. c.to .. ' health' end
      y = y + rich(30, y, s, 20, 420, 'center', 24) + 2
      if y > 700 then break end
    end
    center(0, W, 730, 'Tap to start your turn.', 20, true)
    center(0, W, 758, 'Tap Log at the top to read this turn again.', 18)
    return
  end
  local act = res.act
  local ph = act and (act[1] == 'ally' and PHASE.ally or (res.stage == 2 and PHASE.blot or PHASE.foe)) or PHASE.foe
  center(0, W, 514, ph, 25, true)
  local y = 550
  local lines = res.lines or {}
  for i = (res.log1 or #lines) + 1, #lines do
    if y > 660 then break end
    y = y + rich(20, y, '*' .. lines[i] .. '*', 20, 440, 'center', 24) + 4
  end
  local last = res.log1 or #lines
  if last > 0 and y < 690 then
    y = y + 10
    center(0, W, y, 'Earlier this turn', 18); y = y + 24
    for i = last, 1, -1 do
      if y > 720 then break end
      y = y + rich(20, y, lines[i], 18, 440, 'center', 21)
    end
  end
  center(0, W, 760, by_tap() and 'Tap for the next one.' or ('Next in ' .. secs(U.cfg.delay) .. '. Tap to go on now.'), 18)
end

local function draw_lastturn(F)
  local T = F.lastturn
  center(0, W, 44, T and ('Turn ' .. T.turn .. ', after End Turn') or 'Turn log', 25, true)
  local y = 84
  if not T then
    center(0, W, y, 'No turn has ended yet.', 20); y = y + 30
  else
    text(20, y, 'Health', 20, { bold = true }); y = y + 26
    if #T.changes == 0 then text(30, y, 'No one lost health.', 18); y = y + 22 end
    for _, c in ipairs(T.changes) do
      local s
      if c.new then s = c.name .. ' joined with ' .. c.to
      elseif c.gone then s = c.name .. ' ' .. c.gone .. ' (had ' .. c.from .. ')'
      else s = c.name .. ': ' .. c.from .. ' to ' .. c.to end
      y = y + rich(30, y, s, 18, 420, nil, 21)
    end
    y = y + 12
    text(20, y, 'What happened, in order', 20, { bold = true }); y = y + 26
    for i, s in ipairs(T.lines) do
      if y > 740 then text(30, y, 'and ' .. (#T.lines - i + 1) .. ' more', 18); break end
      y = y + rich(30, y, i .. '. ' .. s, 18, 420, nil, 21)
    end
  end
  center(0, W, 768, 'Tap to close', 20)
  hit(0, 32, W, H - 32, function() S.view = nil end, function() S.view = nil end)
end

local function draw_combat()
  local F = S.fight
  combat_head(F)
  if S.view and S.view.kind == 'menu' then draw_menu() return end
  if F.over and not F.res then draw_result(F) return end
  if F.pending then
    if F.pending.kind == 'redraft' then draw_redraft(F)
    elseif F.pending.kind == 'pick_hand' then draw_pick_hand(F)
    else draw_proofread(F) end
    return
  end
  if S.view then
    local v = S.view
    if v.kind == 'lastturn' then draw_lastturn(F) return end
    if v.kind == 'card' then
      local c = v.card
      draw_card_view(D.def(c), 'In your hand · ' .. D.card_name(c) .. ' · tap to close', card_notes(c.key), nil, D.card_name(c))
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
      -- the hero page: full engraving, current numbers, then what is always in effect
      local h = F.hero
      center(0, W, 40, D.HERO.name, 32)
      center(0, W, 78, D.HERO.title, 18)
      local hk = D.HERO.key
      local big = A.has('d_' .. hk .. '_196') or art_ok(hk .. '_196')
      if not L.try_sprite('d_' .. hk .. '_196', 14, 104) then
        if art_ok(hk .. '_196') then pic(hk .. '_196', 14, 104) else L.try_sprite('d_' .. hk .. '_head72', 76, 160) end
      end
      local x, y = 226, 108
      local function stat(label, val)
        text(x, y, label, 18); text(x + 98, y - 2, val, 20, { bold = true }); y = y + 28
      end
      stat('Health', h.hp .. ' of ' .. h.max)
      stat('Ward', tostring(h.ward))
      stat('Ink', h.ink .. ' of ' .. h.inkmax)
      stat('Hand', tostring(#F.hand))
      stat('Draw pile', tostring(#F.draw))
      stat('Discard', tostring(#F.discard))
      if h.faded > 0 then stat('Faded', h.faded .. (h.faded == 1 and ' turn' or ' turns')) end
      if h.blot > 0 then stat('Blot', tostring(h.blot)) end
      if h.faded == 0 and h.blot == 0 then text(x, y, 'No effects on you now.', 18); y = y + 28 end
      local lines = {}
      if h.faded > 0 then lines[#lines + 1] = '*Faded:* your attacks deal 25 percent less. Strike deals 4.' end
      if h.blot > 0 then lines[#lines + 1] = '*Blot:* you lose that much health at the start of your turn, then Blot falls by 1.' end
      lines[#lines + 1] = '*' .. D.HERO.trait.name .. ':* ' .. D.HERO.trait.text
      lines[#lines + 1] = '*' .. D.HERO.power.name .. ' (' .. D.HERO.power.cost .. ' ink):* ' .. D.HERO.power.text
      local rel = {}
      for k in pairs(F.relics or {}) do if D.RELICS[k] then rel[#rel + 1] = k end end
      table.sort(rel)
      for _, k in ipairs(rel) do lines[#lines + 1] = '*' .. D.RELICS[k].name .. ':* ' .. D.RELICS[k].text end
      local chs = {}
      for k in pairs(F.charms or {}) do chs[#chs + 1] = k end
      table.sort(chs)
      for _, k in ipairs(chs) do
        local cd, n = D.CARDS[k], C.charm(F, k)
        local tx = cd and cd.text or ''
        -- stacked charms: the numbers grow with them
        if n > 1 and k == 'heraldry' then tx = 'Allies you play enter with +' .. n .. '/+' .. n .. '.' end
        if n > 1 and k == 'greening' then tx = 'At the start of your turn, all allies *Flourish* ' .. n .. '.' end
        lines[#lines + 1] = '*' .. (cd and cd.name or k) .. (n > 1 and (' x' .. n) or '') .. ' (charm, this fight):* ' .. tx
      end
      local ty = math.max(big and 388 or 250, y + 6)
      text(14, ty, 'Always in effect', 20, { bold = true }); ty = ty + 26
      for i, s0 in ipairs(lines) do
        if ty > 748 then text(20, ty, 'and ' .. (#lines - i + 1) .. ' more', 18); break end
        ty = ty + rich(20, ty, s0, 18, 440, nil, 21) + 4
      end
      center(0, W, 770, 'Tap to close', 18)
      hit(0, 32, W, H - 32, function() S.view = nil end, function() S.view = nil end)
    elseif v.kind == 'foe' then
      local f = F.foes[v.lane]
      if not f then S.view = nil else
        center(0, W, 60, f.name, 32)
        local ty = 206
        if art_ok(big_art(f.key)) then
          local w, h = A.size(big_art(f.key))
          pic(big_art(f.key), (W - w) // 2, 100)
          ty = 100 + h + 6
        elseif f.boss and L.has_sprite('bossbig_' .. (f.key == 'unwriter' and 'blot' or f.key)) then
          L.sprite('bossbig_' .. (f.key == 'unwriter' and 'blot' or f.key), 130, 100); ty = 326
        elseif L.has_sprite('boss_' .. f.key) then L.sprite('boss_' .. f.key, 192, 104)
        else L.sprite('foe_' .. f.key, 198, 110) end
        center(0, W, ty, f.hp .. ' of ' .. f.max .. ' health', 20)
        local _, _, desc = C.intent(f)
        local y = ty + 44
        local lines = { '*Next:* ' .. desc .. '.' }
        -- every move it can make, since it picks them at random (0.3.4: the boss splash is this page)
        local seen, mv = {}, {}
        for _, e in ipairs(D.FOES[f.key].pattern) do
          local _, _, d2 = C.intent(setmetatable({ intent = e }, { __index = f }))
          local short = (d2 or ''):match('^([^:]+)') or d2
          if short and not seen[short] then seen[short] = true; mv[#mv + 1] = short end
        end
        if #mv > 1 then lines[#lines + 1] = '*Moves:* ' .. table.concat(mv, '; ') .. '.' end
        if f.block > 0 then lines[#lines + 1] = '*Block ' .. f.block .. ':* the next ' .. f.block .. ' damage to it is blocked. Block ends when its turn starts.' end
        if f.faded > 0 then lines[#lines + 1] = '*Faded:* it deals 25 percent less damage.' end
        if f.torn > 0 then lines[#lines + 1] = '*Torn:* it takes 50 percent more damage.' end
        if f.barbed > 0 then lines[#lines + 1] = '*Barbed ' .. f.barbed .. ':* allies that strike it take ' .. f.barbed .. ' damage.' end
        if f.blot > 0 then lines[#lines + 1] = '*Blot ' .. f.blot .. ':* loses that much health at the start of its turn.' end
        if f.guard then lines[#lines + 1] = '*Guard:* your cards and allies aimed at the lanes beside it hit it instead.' end
        if f.dash then lines[#lines + 1] = '*Dash:* when an ally blocks it, it moves to an open lane before it attacks.' end
        if f.key == 'creeping_vine' then lines[#lines + 1] = '*Grows:* its attack rises each time it Flourishes. Attack now ' .. f.atk .. '.' end
        if f.gilded > 0 then lines[#lines + 1] = '*Gilded ' .. f.gilded .. ':* each of its attacks deals ' .. f.gilded .. ' more.' end
        if f.spellhalf then lines[#lines + 1] = '*Face in its chest:* spells and Vials deal it half damage. Allies hit it in full.' end
        if f.hop then lines[#lines + 1] = '*Hops:* before it acts it jumps to a random open lane, or stays.' end
        if f.split then lines[#lines + 1] = '*Splits:* hit for 8 or more, it shrinks to 8 health and a Small Drip runs into an open lane.' end
        if f.noblot then lines[#lines + 1] = '*All ink:* Blot does not stick to it.' end
        if f.twin then lines[#lines + 1] = '*Twin:* when one head falls, the other rages: Gilded 4.' end
        if f.span == 2 then lines[#lines + 1] = '*Fills two lanes:* allies in either lane strike it.' end
        if f.phase2 then lines[#lines + 1] = '*Not the end:* when it falls, it rises again as ' .. D.FOES[f.phase2].name .. ' (' .. D.FOES[f.phase2].hp .. ' health).' end
        if f.rage > 0 then lines[#lines + 1] = '*Grows:* it gains Gilded ' .. f.rage .. ' each time it acts.' end
        for _, s in ipairs(lines) do
          if y + 76 > 768 then break end
          L.sprite('slip', 20, y)
          rich(40, y + 10, s, 18, 400, nil, 20)
          y = y + 82
        end
        if y + 30 <= 800 then center(0, W, y + 10, 'Tap to close', 20) end
        hit(0, 32, W, H - 32, function() S.view = nil end, function() S.view = nil end)
      end
    end
    return
  end

  local card = sel_card(F)
  local cdef = card and D.CARDS[card.key]
  local tg, tkind = nil, nil
  local vkey = S.vsel and F.vials[S.vsel]
  if not vkey then S.vsel = nil end
  local vdef = vkey and D.VIALS[vkey]
  if S.sel or S.vsel or (S.psel and not C.power_ok(F)) then S.psel = nil end
  if S.psel then tg, tkind = C.targets_for(F, D.HERO.power.target)
  elseif card and C.playable(F, S.sel) then tg, tkind = C.targets(F, S.sel)
  elseif vdef and C.vial_ok(F, S.vsel) then tg, tkind = C.targets_for(F, vdef.target) end
  local pv = C.preview(F)

  local res = F.res
  local act = res and not res.summary and res.act
  local fxs = act and step_fx(res) or {}
  -- foes: their engravings share one picture, a strip 96 px high from y 66
  local fitems, fall = {}, A.ok()
  for l = 1, 3 do
    local f = F.foes[l]
    if f then
      local n = lane_art(f.key)
      if A.has(n) then
        local w, h = A.size(n)
        local span = f.span == 2 and 320 or 160
        fitems[#fitems + 1] = { n, LANE_X[l] + (span - w) // 2, h >= 96 and 0 or 6 }
      else fall = false end
    elseif F.fallen and F.fallen.foe[l] and not C.covered(F, l) and A.has('fallen_foe') then
      fitems[#fitems + 1] = { 'fallen_foe', LANE_X[l] + 38, 6 }       -- the blot where it fell
    end
  end
  local strip_ok = fall and #fitems > 0
  if fall and #fitems > 0 then
    local nm = A.strip_name(W, 96, fitems)
    if A.failed(nm) then fall = false; strip_ok = false else pic(nm, 0, 66) end
  end
  -- where a foe fell: the blot, until the lane fills or the turn after its fall ends
  for l = 1, 3 do
    if not F.foes[l] and F.fallen and F.fallen.foe[l] and not C.covered(F, l) then
      if not strip_ok then L.try_sprite('d_fallen_foe', LANE_X[l] + 38, 72) end
      if not fxs['foe' .. l] then center(LANE_X[l], 160, 163, 'Blotted out', 20) end   -- step words show instead
    end
  end
  for l = 1, 3 do
    local f, x0 = F.foes[l], LANE_X[l]
    if f and f.span == 2 then x0 = x0 + 80 end          -- the Leviathan sits across two lanes
    if f then
      local ic, t = C.intent(f)
      badge_row(x0, 41, ic, t, foe_chips(f))
      if not fall then
        if f.boss and L.has_sprite('boss_' .. (f.key == 'unwriter' and 'blot' or f.key)) then L.sprite('boss_' .. (f.key == 'unwriter' and 'blot' or f.key), x0 + 32, 66)
        else L.sprite('foe_' .. f.key, x0 + 38, 72) end
      end
      local t = fxs['foe' .. l]
      local wd, ws = nil, 20
      if t then wd, ws = fx_words(t, 156) end
      if wd then center(x0, 160, 163 + (20 - ws) // 2, wd, ws, true)
      else center(x0, 160, 163, (f.boss or f.elite) and D.FOES[f.key].short or f.name, 20) end
      hp_row(x0, 190, math.max(0, f.hp), f.max, f.block)
      local lane = l
      if tg and tkind == 'foe' and tg[l] then
        vec(function(gg) V.double(gg, x0 + 4, 39, 152, 170) end)
        hit(x0, 33, 160, 180, function() U.act(F, lane) end, function() S.view = { kind = 'foe', lane = lane } end)
      else
        hit(x0, 33, 160, 180, function() S.sel = nil end, function() S.view = { kind = 'foe', lane = lane } end)
      end
    end
  end
  for l = 1, 3 do
    local t = fxs['foe' .. l]
    if t and not F.foes[l] then
      local wd, ws = fx_words(t, 156)
      if wd then center(LANE_X[l], 160, 163 + (20 - ws) // 2, wd, ws, true) end
    end
  end

  -- allies: the engraving (1 bit, in the paper layer) at y 256, or the line drawing
  for l = 1, 3 do
    local a, x0 = F.allies[l], LANE_X[l]
    local lane = l
    if a then
      badge_row(x0, 226, 'sword', tostring(a.atk), ally_chips(a), 26)
      local an = 'd_' .. ally_art(a.key)
      if not (A.has(an) and L.try_sprite(an, x0 + 49, 256)) then
        if D.PORTRAIT[a.key] then L.sprite('ally_' .. D.PORTRAIT[a.key], x0 + 49, 256)
        else L.try_sprite('d_icon36_' .. (D.INK_ICON[D.CARDS[a.key].ink] or 'sun'), x0 + 62, 266) end
      end
      local t = fxs['ally' .. l]
      local wd, ws = nil, 20
      if t then wd, ws = fx_words(t, 156) end
      if wd then center(x0, 160, 314 + (20 - ws) // 2, wd, ws, true)
      else
        local nm = a.name
        local nw = 18 + L.width(nm, 20)
        L.sprite('i_' .. (D.INK_ICON[D.CARDS[a.key].ink] or 'diamond'), x0 + (160 - nw) // 2, 319)
        text(x0 + (160 - nw) // 2 + 18, 314, nm, 20)
      end
      if pv.falls[l] and not res then
        local w = 84 + 6 + L.width('Falls', 20, true)
        local x = x0 + (160 - w) // 2
        L.sprite('falls_bar', x, 340)
        L.text(x + 90, 335, 'Falls', 20, { bold = true })
      else
        hp_row(x0, 340, a.hp, a.max)
      end
    end
    if not a and fxs['ally' .. l] then
      local wd, ws = fx_words(fxs['ally' .. l], 156)
      if wd then center(x0, 160, 314 + (20 - ws) // 2, wd, ws, true) end
    elseif not a and F.fallen and F.fallen.ally[l] and not (tg and tg[l]) then
      -- where an ally fell: the blot, until the lane fills or the turn after its fall ends
      L.try_sprite('d_ally_fallen', x0 + 49, 256)
      center(x0, 160, 314, 'Blotted out', 20)
    end
    if tg and tg[l] and (tkind == 'lane' or tkind == 'ally') then
      if a then
        vec(function(gg) V.double(gg, x0 + 4, 222, 152, 134) end)
      else
        L.sprite('lane_open', x0 + 16, 224)
        L.sprite('i_plus', x0 + 69, 244)
        center(x0, 160, 268, 'Open lane', 20, true)
        center(x0, 160, 292, 'Tap to play', 18)
        center(x0, 160, 312, (S.psel and D.HERO.power or cdef or vdef).name, 18)
      end
      hit(x0, 220, 160, 136, function() U.act(F, lane) end,
        a and function() S.view = { kind = 'ally', lane = lane } end or nil)
    elseif a then
      hit(x0, 220, 160, 136, function() S.sel = nil end, function() S.view = { kind = 'ally', lane = lane } end)
    end
  end

  -- who hits whom: heavy arrows for this step, dashed ones for the plan before End Turn
  if act then
    for _, t in pairs(fxs) do
      if (t.hits > 0 or t.dead) and not (t.k == act[1] and t.l == act[2]) then
        local fk, fl, tk, tl = act[1], act[2], t.k, t.l
        vec(function(gg) arrow(gg, fk, fl, tk, tl, true) end)
      end
    end
  elseif not res and not S.sel then
    for _, a in ipairs(pv.arrows or {}) do
      vec(function(gg) arrow(gg, a[1], a[2], a[3], a[4], false) end)
    end
  end
  -- the character resolving now
  if act then
    local x0 = LANE_X[act[2]]
    if act[1] == 'foe' then vec(function(gg) V.double(gg, x0 + 4, 39, 152, 170); V.rect(gg, x0 + 1, 38, 158, 172, 2) end)
    else vec(function(gg) V.double(gg, x0 + 4, 222, 152, 134); V.rect(gg, x0 + 1, 221, 158, 136, 2) end) end
  end

  -- the hero plate
  local h = F.hero
  pic(D.HERO.key .. '_head72', 21, 371)
  -- a thin rule between the ally lanes and the hero (0.2.4)
  vec(function(gg) V.line(gg, 8, 359, W - 8, 359, 1) end)
  vec(function(gg) V.rect(gg, 16, 366, 82, 82, 2); V.rect(gg, 19, 369, 76, 76, 1) end)
  do
    -- effects on the hero: icon and number after the name (hold the plate to read them)
    local chips = {}
    if h.faded > 0 then chips[#chips + 1] = { { i = 'faded', t = tostring(h.faded) } } end
    if h.blot > 0 then chips[#chips + 1] = { { i = 'drop', t = tostring(h.blot) } } end
    -- charms in effect (0.3.4): a chip with how many; tap it to read them on the hero page
    local nch = 0
    for k in pairs(F.charms or {}) do nch = nch + C.charm(F, k) end
    if nch > 0 then chips[#chips + 1] = { { t = (nch == 1 and 'Charm' or ('Charms ' .. nch)) } }; S.charm_chip = true else S.charm_chip = false end
    local ht = fxs.hero0
    local hw = ht and fx_words(ht, 200)
    if hw then text(108, 364, hw, 20, { bold = true })
    elseif #chips == 0 then text(108, 362, D.HERO.name, 25) else
      text(108, 366, D.HERO.name, 20)
      local cx = 112 + L.width(D.HERO.name, 20)
      for _, c in ipairs(chips) do chip(cx, 365, c); cx = cx + chip_w(c) + 4 end
      if S.charm_chip and not res then S.chip_box = { 112 + L.width(D.HERO.name, 20), 360, cx - 112 - L.width(D.HERO.name, 20), 32 } else S.chip_box = nil end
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
  if not res then
    local tk = pv.loss > 0 and ('Takes ' .. pv.loss) or 'Safe'
    local tw = L.width(tk, 18) + 12
    text(px + 6, 422, tk, 18)
    vec(function(gg) V.rect(gg, px, 421, tw, 24, pv.loss > 0 and 3 or 1) end)
  end
  -- hero power and end turn
  local pok = C.power_ok(F)
  L.sprite('seal28', 340, 371)
  center(340, 28, 372, tostring(D.HERO.power.cost), 20, true)
  local pn = D.HERO.power.name
  local ps = L.width(pn, 20) <= 94 and 20 or (L.width(pn, 18) <= 94 and 18 or 16)
  text(372, 372 + (20 - ps) // 2, pn, ps)
  vec(function(gg) V.rect(gg, 334, 366, 134, 40, (S.psel and 4) or (pok and 2 or 1)) end)
  if F.hero.power then vec(function(gg) V.line(gg, 372, 386, 462, 386, 1) end) end
  hit(334, 366, 134, 40, function()
    S.sel, S.vsel = nil, nil
    if D.HERO.power.target == 'none' then C.power(F); S.psel = nil
    elseif S.psel then S.psel = nil
    elseif C.power_ok(F) then S.psel = true end            -- then tap a lane
  end)
  center(334, 134, 420, res and (res.summary and 'Your turn' or 'Next') or 'End Turn', 20, true)
  vec(function(gg) V.double(gg, 334, 412, 134, 42) end)
  hit(334, 412, 134, 42, function() local keep = S.sel; S.sel = nil; S.vsel = nil; U.end_turn(keep) end)
  hit(6, 356, 320, 104, function() S.sel = nil end, function() S.view = { kind = 'hero' } end)
  if S.chip_box then local b = S.chip_box; hit(b[1], b[2], b[3], b[4], function() S.view = { kind = 'hero' } end); S.chip_box = nil end

  -- the readout
  local l1, l2 = '', ''
  local playbtn = false
  local erasebtn = false
  if S.psel then
    local p = D.HERO.power
    l1 = '*' .. p.name .. ':* ' .. p.text
    l2 = p.target == 'foe' and 'Tap a foe. Tap the power again to cancel.' or 'Tap an empty lane. Tap the power again to cancel.'
  elseif vdef then
    l1 = '*' .. vdef.name .. ':* ' .. vdef.text
    local ok, why = C.vial_ok(F, S.vsel)
    if not ok then l2 = why
    elseif vdef.target == 'foe' then l2 = 'Tap a foe to use it. Tap the Vial again to put it back.'
    elseif vdef.target == 'empty' then l2 = 'Tap an empty lane to use it.'
    else l2 = 'Tap Use, or tap the Vial again to put it back.'; playbtn = true end
  elseif card then
    l1 = '*' .. cdef.name .. ':* ' .. cdef.text
    erasebtn = C.pumice_ok(F, S.sel)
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
  local maxw = (playbtn or erasebtn) and 368 or 400
  local lines = {}
  local h1 = rich(10, 462, l1, 18, maxw, nil, 21, 2)
  if h1 <= 21 then rich(10, 483, l2, 18, maxw, nil, 21) end
  if playbtn then
    button(388, 464, 84, 38, vdef and 'Use' or 'Play', function() U.act(F, nil) end, true, 20)
  elseif erasebtn then
    button(388, 464, 84, 38, 'Erase', function() if C.pumice(F, S.sel) then S.sel = nil end end, false, 20)
  else
    L.sprite('i_deck', 404, 476); text(422, 471, tostring(#F.draw), 20)
    L.sprite('i_discard', 440, 476); text(458, 471, tostring(#F.discard), 20)
  end
  vec(function(gg) V.line(gg, 0, 506, W, 506, 1) end)

  -- the hand, or while the turn resolves, what is happening
  if res then
    draw_res_panel(F)
    return
  end
  for i, c in ipairs(F.hand) do
    local x, y = CARD_POS[i][1], CARD_POS[i][2]
    local issel = S.sel == i
    hand_card(x, y, c, { sel = issel })
    local idx = i
    hit(x, y, 112, 140, function()
      S.vsel = nil
      if S.sel == idx then S.view = { kind = 'card', card = F.hand[idx] }
      else S.sel = idx end
    end, function() S.view = { kind = 'card', card = F.hand[idx] } end)
  end
  if #F.hand == 0 then center(0, W, 620, 'No cards in hand. Tap End Turn.', 20) end
  hit(0, 506, W, 294, function() S.sel = nil; S.vsel = nil end)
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
  for _, s in ipairs({ 16, 18, 20, 25 }) do
    text(16, y, s .. ' px: ' .. (s >= 25 and 'Paladin, Guard. Ward 4.' or 'Paladin, Guard. First Word: Ward 4.'), s)
    y = y + L.lh(s) + 4
  end
  y = y + 4
  local fails = {}
  for _, n in ipairs({ 'ramp8', 'ramp_jpg', 'ramp4', 'escargot_head72' }) do if A.failed(n) then fails[#fails + 1] = n end end
  text(16, y, 'Last paper layer: ' .. L.last_ms .. ' ms, ' .. L.builds .. ' builds, mode ' .. L.mode, 18); y = y + 22
  A.ok()
  local sk = A.seek == true and 'seek works' or (A.seek == false and 'read from the top' or 'seek not tried')
  text(16, y, 'Picture data: ' .. A.status .. ', ' .. sk .. ', last read ' .. A.last_ms .. ' ms', 18); y = y + 22
  text(16, y, 'Failed reads: ' .. A.fails .. (A.err and (', last: ' .. A.err) or '') .. '. Refused: ' .. (#fails > 0 and table.concat(fails, ', ') or 'none'), 18); y = y + 22
  text(16, y, 'Timer: ' .. (U.no_timer and 'none, taps step the turn' or 'ctx:after') .. '. Steps: '
    .. (U.cfg.manual and 'by tap' or secs(U.cfg.delay)), 18); y = y + 22
  local P = U.perf
  text(16, y, 'Frames ' .. P.frames .. ', last ' .. P.last .. ' ms, slowest ' .. P.worst .. ' ms, over 1 s: ' .. P.slow, 18); y = y + 22
  y = y + rich(16, y, 'Slowest: ' .. (P.what ~= '' and P.what or 'none yet'), 18, 448, nil, 20)
  text(16, y, 'Inputs ' .. U.inputs .. ', last save ' .. U.save_ms .. ' ms, saves written ' .. U.saves .. ', skipped ' .. U.saves_skipped, 18) ; y = y + 22
  text(16, y, 'Sprites read ' .. L.reads .. ' (' .. L.read_ms .. ' ms), failed ' .. L.read_fail, 18); y = y + 22
  -- the host's own figures, if it has them (memory above all)
  local pi = ''
  pcall(function()
    local v = ctx.perf:info()
    if type(v) == 'table' then
      local parts = {}
      for k, x in pairs(v) do if type(x) ~= 'table' and type(x) ~= 'function' then parts[#parts + 1] = tostring(k) .. ' ' .. tostring(x) end end
      table.sort(parts)
      pi = table.concat(parts, ', ')
    else pi = tostring(v) end
  end)
  if pi ~= '' then rich(16, y, 'Host: ' .. pi, 16, 448, nil, 18) end
  button(30, 742, 200, 48, 'Gallery', function() S.screen = 'gallery'; S.gpage = S.gpage or 1 end)
  button(250, 742, 200, 48, 'Back', function() S.screen = 'title' end)
end

------------------------------------------------------------------ settings
-- a choice button: the chosen one gets a 4 px frame, an inner rule and bold text
local function choice(x, y, w, h, label, fn, on)
  if on then vec(function(gg) V.rect(gg, x, y, w, h, 4); V.rect(gg, x + 6, y + 6, w - 12, h - 12, 1) end)
  else vec(function(gg) V.rect(gg, x, y, w, h, 1) end) end
  center(x, w, y + (h - L.lh(20)) // 2, label, 20, on)
  hit(x, y, w, h, fn)
end

local function draw_settings()
  center(0, W, 40, 'Settings', 32)
  L.sprite('rule300', 90, 84)
  text(30, 116, 'Combat steps', 25, { bold = true })
  rich(30, 150, 'After End Turn, each character resolves on its own. Choose how the next one comes.', 18, 420, nil, 21)
  local auto = not U.cfg.manual
  choice(30, 204, 200, 50, 'Automatic', function() U.cfg.manual = false; save_settings() end, auto)
  choice(250, 204, 200, 50, 'Tap each step', function() U.cfg.manual = true; save_settings() end, not auto)
  text(30, 278, 'Time on each step', 20, { bold = true })
  text(30, 302, auto and 'How long a step stays before the next.' or 'Used when Automatic is chosen.', 18)
  for i, ms in ipairs(U.DELAYS) do
    local c, r = (i - 1) % 3, (i - 1) // 3
    local v = ms
    choice(30 + c * 145, 336 + r * 62, 130, 50, string.format('%g', ms / 1000) .. ' s',
      function() U.cfg.delay = v; U.cfg.manual = false; save_settings() end, auto and U.cfg.delay == ms)
  end
  local y = 476
  y = y + rich(30, y, 'Now: ' .. (auto and ('each step stays ' .. secs(U.cfg.delay) .. ', then the next one comes.') or 'each step waits for a tap.'), 18, 420, nil, 21)
  y = y + rich(30, y + 6, 'A tap always moves on at once. Choosing a time also turns Automatic on.', 18, 420, nil, 21)
  if U.no_timer then rich(30, y + 18, 'This reader gave the game no timer, so steps wait for a tap.', 18, 420, nil, 21) end
  text(30, 590, 'Frame time', 20, { bold = true })
  text(30, 614, 'Shows how long each screen took to draw, bottom left.', 18)
  choice(30, 644, 200, 50, 'Hidden', function() U.cfg.timing = false; save_settings() end, not U.cfg.timing)
  choice(250, 644, 200, 50, 'Shown', function() U.cfg.timing = true; save_settings() end, U.cfg.timing)
  button(90, 720, 300, 50, (S.from == 'combat' or S.from == 'run') and 'Back' or 'Back', function()
    S.screen = (S.from == 'run' and S.run) and 'run' or ((S.from == 'combat' and S.fight) and 'combat' or 'title')
  end, true)
end

------------------------------------------------------------------ gallery: every engraving at device size
local GAL = nil
local function gallery()
  if GAL then return GAL end
  GAL = {}
  local NAMES = { basilisk_chick = 'Basilisk Chick', blemmye = 'Blemmye', bonnacon = 'Bonnacon', cloister_shade = 'Cloister Shade',
    corrector = 'The Corrector', drip = 'Drip', erratum = 'Erratum', index = 'The Index', ink_hound = 'Ink Hound',
    leucrota = 'Leucrota', mad_abbot = 'The Mad Abbot', manticore_cub = 'Manticore Cub', sciapod = 'Sciapod',
    strikethrough = 'Strikethrough', the_smear = 'The Smear', the_unwritten = 'The Unwritten',
    bestiarist = 'The Bestiarist', leviathan = 'The Leviathan', wyvern_twins = 'The Wyvern Twins', blot = 'The Blot',
    book_worm = 'Bookworm', red_imp = 'Red Imp', wasp = 'Wasp', grave_moth = 'Grave Moth', owl_scribe = 'Owl Scribe', copyist = 'Copyist' }
  local function name(k) return (D.FOES[k] and D.FOES[k].name) or (D.CARDS[k] and D.CARDS[k].name) or NAMES[k] or k end
  for _, k in ipairs({ 'margin_snail', 'pipe_monkey', 'hooded_hare', 'creeping_vine', 'paper_wasp', 'inkling', 'hedge_knight', 'green_man',
      'basilisk_chick', 'blemmye', 'bonnacon', 'cloister_shade', 'corrector', 'drip', 'erratum', 'index', 'ink_hound', 'leucrota',
      'mad_abbot', 'manticore_cub', 'sciapod', 'strikethrough', 'the_smear', 'the_unwritten' }) do
    GAL[#GAL + 1] = { kind = 'foe', key = k, name = name(k), game = D.FOES[k] ~= nil }
  end
  for _, k in ipairs({ 'gryphon', 'reynard', 'questing_beast', 'bestiarist', 'leviathan', 'wyvern_twins', 'blot' }) do
    GAL[#GAL + 1] = { kind = 'boss', key = k, name = name(k), game = D.FOES[k] ~= nil or D.BOSS[k] ~= nil }
  end
  for _, k in ipairs({ 'squire', 'hedgehog', 'paladin', 'gilt_lion', 'hart', 'old_oak', 'book_worm', 'gargoyle', 'drake',
      'red_imp', 'wasp', 'grave_moth', 'owl_scribe', 'copyist' }) do
    local ck = k == 'book_worm' and 'bookworm' or k
    GAL[#GAL + 1] = { kind = 'ally', key = k, name = name(ck), game = D.CARDS[ck] ~= nil }
  end
  GAL[#GAL + 1] = { kind = 'icons', name = 'The five inks' }
  return GAL
end

local function draw_gallery()
  local G = gallery()
  S.gpage = math.max(1, math.min(S.gpage or 1, #G))
  local e = G[S.gpage]
  center(0, W, 10, e.name, 25)
  local sub = ({ foe = 'Foe', boss = 'Boss', ally = 'Ally summon', icons = 'Ink icons' })[e.kind]
  if e.kind ~= 'icons' then sub = sub .. (e.game and ', in the game' or ', not in the game yet') end
  center(0, W, 42, sub, 18)
  if not A.ok() then
    center(0, W, 300, 'The picture data could not be read: ' .. A.status, 18)
  elseif e.kind == 'foe' or e.kind == 'boss' then
    local w, h = A.size('big_' .. e.key)
    pic('big_' .. e.key, (W - w) // 2, 76)
    local y = 76 + h + 14
    center(0, W, y, 'In a lane, true size', 18)
    local ln = A.has('lane_' .. e.key) and ('lane_' .. e.key) or ('lane_' .. (D.FOE_ART[e.key] or e.key))
    local lw, lh = A.size(ln)
    if lw then pic(ln, (W - lw) // 2, y + 26) end
  elseif e.kind == 'ally' then
    center(0, W, 80, 'Card picture, true size', 18)
    pic('cardview_' .. e.key, 172, 108)
    center(0, W, 258, 'In a lane, true size', 18)
    pic('ally_' .. e.key, 209, 286)
  else
    -- all twenty icons in one picture: 96, 48 and 36 px four tone, 24 px 1 bit
    local items = {}
    for i, k in ipairs({ 'sun', 'flame', 'quill', 'leaf', 'drop' }) do
      local x = (i - 1) * 96
      items[#items + 1] = { 'icon96_' .. k, x, 0 }
      items[#items + 1] = { 'icon48_' .. k, x + 24, 108 }
      items[#items + 1] = { 'icon36_' .. k, x + 30, 168 }
      items[#items + 1] = { 'icon24_' .. k, x + 36, 216 }
    end
    pic(A.strip_name(W, 240, items), 0, 90)
    for i, n in ipairs({ 'Gilt', 'Vermilion', 'Iron Gall', 'Verdigris', 'Lampblack' }) do center((i - 1) * 96, 96, 340, n, 18) end
    rich(40, 380, 'Rows: 96, 48 and 36 px in four tone, then 24 px in black and white.', 18, 400, 'center')
  end
  center(0, W, 690, 'Page ' .. S.gpage .. ' of ' .. #G, 18)
  if S.gpage > 1 then button(30, 720, 130, 50, 'Prev', function() S.gpage = S.gpage - 1 end) end
  button(170, 720, 140, 50, 'Back', function() S.screen = 'test' end)
  if S.gpage < #G then button(320, 720, 130, 50, 'Next', function() S.gpage = S.gpage + 1 end) end
end

------------------------------------------------------------------ frame
-- one picture per row of hand size cards that holds an engraving: card frame rows y + 47 .. y + 90
-- (between the name and the keywords) with each card's vignette or engraving laid on top
-- frame timing (0.3.2): the last frame and the slowest, with what it did, for the Device Test page
U.perf = { last = 0, worst = 0, what = '', frames = 0, slow = 0 }
function U.draw(gg)
  local t0 = clock_ms()
  HITS, VEC, PICS = {}, {}, {}
  A.new_frame()
  L.built = false
  L.begin()
  if S.screen == 'title' then draw_title()
  elseif S.screen == 'encounters' then draw_encounters()
  elseif S.screen == 'combat' and S.fight then draw_combat()
  elseif S.screen == 'test' then draw_test()
  elseif S.screen == 'gallery' then draw_gallery()
  elseif S.screen == 'settings' then draw_settings()
  elseif S.screen == 'heroes' then RU.draw_heroes()
  elseif S.screen == 'inks' then RU.draw_inks()
  elseif S.screen == 'run' then if not RU.draw() then draw_combat() end
  else S.screen = 'title'; draw_title() end
  local names = {}
  for _, p in ipairs(PICS) do names[#names + 1] = p[1] end
  A.keep(names)
  L.flush(gg)
  local missed = false
  for _, p in ipairs(PICS) do
    if not A.draw(gg, p[1], p[2], p[3]) then missed = true end
  end
  -- a picture that could not be built (or had to wait for this frame's limits): draw again
  -- (a redraw asked for inside on_draw is dropped on the device, so ask from a short timer)
  if missed or A.frame.deferred then
    local ok = pcall(function() ctx:after(40, function() pcall(function() ctx:invalidate() end) end) end)
    if not ok then pcall(function() ctx:invalidate() end) end
  end
  for _, f in ipairs(VEC) do f(gg) end
  if S.screen == 'combat' or S.screen == 'run' then arm() end
  -- free memory once a frame, and only after building something
  if L.built or A.frame.builds > 0 then L.gc() end
  local P = U.perf
  local dt = clock_ms() - t0
  P.last, P.frames = dt, P.frames + 1
  if dt >= 1000 then P.slow = P.slow + 1 end
  if dt >= P.worst then
    P.worst = dt
    P.what = (S.screen == 'run' and S.run and S.run.phase or S.screen) .. ': layer ' .. (L.built and (L.last_ms .. ' ms') or 'kept') ..
      ', reads ' .. A.frame.reads .. ' (' .. A.frame.read_ms .. ' ms), pictures built ' .. A.frame.builds .. ' (' .. A.frame.build_ms .. ' ms)'
  end
  if U.cfg.timing then
    pcall(function() gg:text(4, 784, dt .. ' ms', { font = ctx.fonts.small }) end)
  end
  return #VEC
end

local function in_fight()
  return S.screen == 'combat' or (S.screen == 'run' and S.run and S.run.phase == 'combat' and not S.rv)
end
local function resolving() return in_fight() and S.fight and S.fight.res and not S.view end

function U.tap(x, y)
  if resolving() then advance() return true end
  local t = find(x, y, 'tap')
  if t then t.tap() return true end
  return false
end

function U.swipe(d) return S.screen == 'run' and RU.scroll_map(4 * d) or false end

function U.long(x, y)
  if resolving() then advance() return true end
  local t = find(x, y, 'long')
  if t then t.long() return true end
  return U.tap(x, y)
end

function U.back()
  if resolving() then advance() return true end
  if S.screen == 'gallery' then S.screen = 'test' return true end
  if S.screen == 'heroes' then S.screen = 'title' return true end
  if S.screen == 'inks' then S.screen = 'heroes' return true end
  if S.screen == 'settings' then S.screen = (S.from == 'run' and S.run) and 'run' or ((S.from == 'combat' and S.fight) and 'combat' or 'title') return true end
  if S.screen == 'run' and not in_fight() then return RU.back() end
  if S.screen == 'run' then
    if S.view then S.view = nil return true end
    if S.sel or S.vsel then S.sel = nil; S.vsel = nil return true end
    if S.fight and S.fight.pending then return true end
    S.rv = { kind = 'menu' } return true
  end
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
RU.init({ U = U, S = S, L = L, V = V, A = A, text = text, center = center, rich = rich, button = button, hit = hit, pic = pic, art_ok = art_ok,
  vec = vec, hand_card = hand_card, draw_card_view = draw_card_view, card_notes = card_notes, clock = U.clock })
U.RU = RU
return U
