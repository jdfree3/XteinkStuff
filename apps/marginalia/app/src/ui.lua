-- Screens for milestone 1: title, encounter list, combat (with card view, foe view and the
-- Proofread picker), the result page and the device test page. Each screen draws into the paper
-- layer (text and sprites), then vectors and pictures on top, and registers its tap areas.
local L = require('layer')
local UW = require('unwriter')
local V = require('vec')
local C = require('combat')
local D = require('data')
local R = require('rng')
local RU = require('runui')
local LB = require('library')

local U = {}
local VERSION = (function() local ok, v = pcall(require, 'version'); return ok and v or '?' end)()
U.VERSION = VERSION
local W, H = 480, 800

-- app state
local S = { screen = 'title', fight = nil, sel = nil, view = nil, deck = nil, enc = nil, seed = 1, msg = nil }
U.S = S

------------------------------------------------------------------ tap areas
local HITS = {}
local function hit(x, y, w, h, tap, long, label)
  HITS[#HITS + 1] = { x = x, y = y, w = w, h = h, tap = tap, long = long, label = label }
end
function U.hits() return HITS end
local function find(x, y, kind)
  for i = #HITS, 1, -1 do
    local t = HITS[i]
    if t[kind] and x >= t.x and x < t.x + t.w and y >= t.y and y < t.y + t.h then return t end
  end
  return nil
end

------------------------------------------------------------------ helpers
local VEC = {}          -- vector calls to make after the layer: functions taking gg
local function vec(f) VEC[#VEC + 1] = f end

local function text(x, y, s, size, opts) return L.text(x, y, s, size or 20, opts) end
local function center(x, w, y, s, size, bold) return L.text(x, y, s, size or 20, { align = 'center', w = w, bold = bold }) end

-- the pictures of a foe: lane size, large, and the size of a minion in the lanes of a boss (0.13.0)
local function lane_art(key) return 'lane_' .. (D.FOE_ART[key] or D.FOES[key].art or key) end
local function big_art(key) return 'big_' .. (D.FOE_BIG[key] or D.FOES[key].art or key) end
local function mini_art(f) return f.art or ('mini_' .. (D.FOES[f.key].art or f.key)) end

-- rich text: *bold* segments, wrapped to maxw; returns the height used
-- running text is set in the lower case book face; names, titles, labels and buttons keep the small capitals (0.10.0)
local BOOK = { [16] = 'r18', [18] = 'r18', [20] = 'r20', [25] = 'r22' }
-- the lines of a text with *bold* words; size is already a book size
local function lay(s, size, maxw)
  local words, bold = {}, false
  -- a mark right after a bold word ("*Ward*.") is glued to it: no space, and never a line of its own
  local open_end = false
  for part in (s .. '*'):gmatch('([^*]*)%*') do
    local first = true
    for w in part:gmatch('[^ ]+') do
      words[#words + 1] = { w, bold, nil, first and open_end and part:byte(1) ~= 32 }
      first = false
    end
    if part ~= '' then open_end = part:byte(-1) ~= 32 end
    bold = not bold
  end
  local sp = L.width(' ', size)
  local lines, line, lw = {}, {}, 0
  for _, wd in ipairs(words) do wd[3] = L.width(wd[1], size, wd[2]) end
  for i, wd in ipairs(words) do
    local ww, all = wd[3], wd[3]
    local j = i + 1
    while words[j] and words[j][4] do all = all + words[j][3]; j = j + 1 end      -- what hangs on this word must fit too
    local glue = wd[4] and #line > 0
    if not glue and #line > 0 and lw + sp + all > maxw then lines[#lines + 1] = { line, lw }; line, lw = {}, 0 end
    if glue then line[#line][4] = true end
    lw = lw + ((#line > 0 and not glue) and sp or 0) + ww
    line[#line + 1] = { wd[1], wd[2], ww }
  end
  if #line > 0 then lines[#lines + 1] = { line, lw } end
  return lines, sp
end
local function rich(x, y, s, size, maxw, align, lh, maxlines)
  size = BOOK[size or 20] or size
  lh = lh or L.lh(size)
  local lines, sp = lay(s, size, maxw)
  while maxlines and #lines > maxlines do table.remove(lines) end
  for i, ln in ipairs(lines) do
    local cx = x
    if align == 'center' then cx = x + (maxw - ln[2]) // 2 end
    for _, wd in ipairs(ln[1]) do
      L.text(cx, y + (i - 1) * lh, wd[1], size, { bold = wd[2] })
      cx = cx + wd[3] + (wd[4] and 0 or sp)
    end
  end
  return #lines * lh
end
U.rich = rich

-- a line of running text
local function say(x, y, s, size) return L.text(x, y, s, (BOOK[size or 18] or size)) end
local function say_center(x, w, y, s, size) return L.text(x, y, s, (BOOK[size or 18] or size), { align = 'center', w = w }) end

-- buttons (0.10.0). The main one of a page is solid ink with white words and a fine white line inside; the others are an
-- inked outline that wavers a little, with a nail in each corner, like the plaques of the title page
local function plaque(x, y, w, h, nails, seed)
  local k = ((seed or x + y * 3) + w) % 5
  local m = w * (4 + k) // 11
  L.fill(x + 2, y + 2, m, 2); L.fill(x + m, y + 1 + k % 2, w - m - 2, 2)
  L.fill(x + 2, y + h - 4, w - m, 2); L.fill(x + w - m, y + h - 4 + (k + 1) % 2, m - 2, 2)
  local n = h * (3 + k) // 9
  L.fill(x + 2, y + 2, 2, n); L.fill(x + 1 + k % 2, y + n, 2, h - n - 2)
  L.fill(x + w - 4, y + 2, 2, h - n); L.fill(x + w - 4 + (k // 2) % 2, y + h - n, 2, n - 2)
  if nails then
    for _, q in ipairs({ { 8, 8 }, { w - 11, 8 }, { 8, h - 11 }, { w - 11, h - 11 } }) do L.fill(x + q[1], y + q[2], 3, 3) end
  end
end
local function button(x, y, w, h, label, fn, strong, size)
  size = size or 25
  -- a finished button is kept as one picture, like a card
  local seed = strong and x // 7 + y // 5 + w or x + y * 3
  local un = label == 'End Turn' and U.stage() or 0
  L.piece('b' .. label .. size .. (strong and 's' or 'n') .. w .. ',' .. h .. ',' .. seed % 80 .. (un > 0 and ',' .. un or ''), x, y, w, h, function(x)
    if un > 0 then U.fading(x + (w - L.width(label, size, strong)) // 2, (h - L.lh(size)) // 2, label, size, strong, 1)
    else center(x, w, (h - L.lh(size)) // 2, label, size, strong) end
    if strong then
      L.fill(x + 7, 5, w - 14, 1); L.fill(x + 7, h - 6, w - 14, 1)
      L.fill(x + 6, 6, 1, h - 12); L.fill(x + w - 7, 6, 1, h - 12)
      L.invert(x, 0, w, h, 'slab', seed)
    else plaque(x, 0, w, h, h >= 44, seed) end
  end)
  hit(x, y, w, h, fn, nil, label)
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

-- a bar: solid for what is left, one clear line inside its outline
local function hatch_bar(x, y, w, h, frac)
  local fw = math.floor((w - 4) * math.max(0, math.min(1, frac)) + 0.5)
  L.piece('hb' .. w .. ',' .. h .. ',' .. fw, x, y, w, h, function(x)
    L.fill(x, 0, w, h); L.wipe(x + 1, 1, w - 2, h - 2)
    if fw > 0 then L.fill(x + 2, 2, fw, h - 4) end
  end)
end
-- a plain even line between two parts of a page
local function line(x, y, w, t) L.fill(x, y, w, t or 1) end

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
  for _, e in ipairs(D.BRAWLS) do out[#out + 1] = { name = e.name, foes = e.foes, kind = 'skirmish', vol = 1, note = true } end      -- last, in the order of the book
  FIGHTS = out
  return out
end

local function start_fight(enc)
  S.seed = (S.seed * 48271 + (U.clock() % 9973)) % 2147483647
  if S.seed <= 0 then S.seed = 17 end
  local hk = S.pick_hero or 'escargot'
  if not require('meta').hero_open(hk) then hk = 'escargot' end
  D.set_hero(hk)
  S.deck = new_deck()
  local list = fight_list()
  if not enc then
    local sk = {}
    for i, f in ipairs(list) do if f.kind == 'skirmish' and f.vol == 1 and not f.note then sk[#sk + 1] = i end end
    enc = sk[R.int(R.new(S.seed), 1, #sk)]
  end
  local e = list[enc]
  S.enc = e.name
  S.fight = C.new({ deck = S.deck, foes = e.foes, seed = S.seed, kind = e.kind, name = e.name, hero_key = D.HERO.key })
  S.sel, S.view = nil, nil
  if e.kind == 'boss' then                                           -- the boss portrait opens the fight
    S.view = { kind = 'foe', lane = 4 }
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
  if r.summary then
    C.finish(F); U.dirty = true
    if F.undone and not F.undone_seen and F.foes[4] and not F.over then F.undone_seen = true; S.view = { kind = 'foe', lane = 4 } end
    return
  end
  r.n = (r.n or 0) + 1
  if not C.step(F) then
    if F.over then C.finish(F); U.dirty = true
    else r.summary = C.summary(F); r.act = nil; r.fx = {} end     -- wait for a tap on the summary
  end
end
U.advance = advance
-- the run is saved after every input and every finished turn (never in the middle of the steps). U.dirty asks
-- for it: main.lua writes once the frame is out (0.9.2), so a tap never waits for the storage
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
      local moved = false
      local ok2, e = pcall(function()
        local G = S.fight
        if not (G and G.res and G.res.n == tok) then return end       -- a tap went on before the timer
        U.flush()
        advance()
        moved = true
      end)
      if not ok2 then U.err = tostring(e) end
      if moved or not ok2 then U.refresh() end
    end)
  end)
  if not ok then U.no_timer = true end
end

------------------------------------------------------------------ title
-- the book is the whole screen (0.13.0); tools/make_ink.py draws it: COVER is the medallion, PLAQUES the four plaques
local function draw_title()
  L.sprite('cover', 0, 0)
  -- the five inks in the medallion's roundels (the cover leaves them empty)
  for _, ic in ipairs({ { 'sun', 245, 206 }, { 'flame', 295, 243 }, { 'quill', 277, 302 }, { 'leaf', 213, 302 }, { 'drop', 195, 243 } }) do
    L.sprite('icon36_' .. ic[1], ic[2], ic[3])
  end
  center(62, 402, 44, 'The Great Codex', 20)
  L.sprite('wordmark_cover', 73, 74)
  center(62, 402, 404, 'Three Unfinished Volumes', 20)
  -- plaques are drawn in the cover sprite; labels and tap areas go on top
  local function at(x, y, w, h, fn, label) hit(x, y, w, h, function() S.tsure = nil; fn() end, nil, label) end
  local pk = RU.peek()
  if pk then
    center(103, 320, 449, 'Continue', 25, true)
    center(103, 320, 479, D.HEROES[pk.hero or 'escargot'].name .. ', ' .. pk.where .. ', ' .. pk.hp .. ' of ' .. pk.max, 18)
    at(103, 438, 320, 76, function() if not RU.resume() then RU.new_run() end end, 'Continue')
  else
    center(103, 320, 449, 'Begin a Run', 25, true)
    center(103, 320, 479, 'Choose your hero', 18)
    at(103, 438, 320, 76, function() S.screen = 'heroes' end, 'Begin a Run')
  end
  center(103, 320, 530 + (56 - L.lh(25)) // 2, 'The Library', 25)
  at(103, 530, 320, 56, function() S.screen = 'library'; S.lib = nil end, 'The Library')
  center(103, 155, 602 + (50 - L.lh(20)) // 2, 'Practice', 20)
  at(103, 602, 155, 50, function() S.screen = 'encounters' end, 'Practice')
  center(268, 155, 602 + (50 - L.lh(20)) // 2, 'Settings', 20)
  at(268, 602, 155, 50, function() S.screen = 'settings'; S.from = 'title' end, 'Settings')
  if pk then
    -- end the saved run from here: two taps, and it is counted like any other
    button(133, 674, 260, 46, S.tsure and 'Tap again to abandon' or 'Abandon run', function()
      if S.tsure then S.tsure = nil; RU.abandon_saved() else S.tsure = true end
    end, S.tsure, 20)
  else
    L.sprite('ribbon_bar', 103, 676)
    center(103, 320, 676 + (40 - L.lh(18)) // 2, 'Five heroes, five inks', 18)
  end
  local vs = 'Version ' .. VERSION
  text(422 - L.width(vs, 16), 752, vs, 16)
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
    for l = 1, 3 do if e.foes[l] then names[#names + 1] = D.FOES[e.foes[l]].name end end      -- a boss is named by its fight
    local yy = y
    vec(function(gg) V.rect(gg, 30, yy, 420, 74, e.kind == 'boss' and 3 or 2) end)
    text(46, y + 10, e.name, 25)
    local vn = 'Volume ' .. D.ROMAN[e.vol] .. '. '
    text(46, y + 42, e.kind == 'boss' and (vn .. 'Boss') or (vn .. (e.kind == 'elite' and 'Elite. ' or '') .. table.concat(names, ', ')), 18)
    local idx = i
    hit(30, y, 420, 74, function() start_fight(idx) end)
    y = y + 84
  end
  say_center(0, W, 676, 'Page ' .. S.encpage .. ' of ' .. pages .. '. Your deck: starter cards plus 6 random.', 18)
  if S.encpage > 1 then button(30, 710, 130, 50, 'Prev', function() S.encpage = S.encpage - 1 end) end
  button(170, 710, 140, 50, 'Back', function() S.screen = 'title' end)
  if S.encpage < pages then button(320, 710, 130, 50, 'Next', function() S.encpage = S.encpage + 1 end) end
end

------------------------------------------------------------------ combat pieces
local LANE_X = { 0, 160, 320 }
local CARD_POS = {}
for i = 1, 8 do
  local c, r = (i - 1) % 4, (i - 1) // 4
  CARD_POS[i] = { 4 + c * 120, 508 + r * 146 }
end

-- The line under the picture of a small card (0.9.2). It keeps inside the frame: KEY_W is the clear width between the
-- frame lines of all twelve frames (tests/fit.py measures it). A line too long for one size up is set in two: on a
-- spell below each other, on an ally the second one stands between its two numbers, where KEY_W2 is free.
local KEY_W, KEY_W2, NAME_W = 92, 46, 94
local MID = { [16] = 8, [18] = 9, [20] = 11, [25] = 13 }        -- from the top of a line to the middle of its capitals
local function key_w(parts, size)                     -- width of the ink
  local w = 0
  for i, p in ipairs(parts) do
    if i > 1 then w = w + 5 end
    if p.i then w = w + (p.t and 18 or 16) end
    if p.t then
      local a, b = L.ink(p.t, size, true)
      w = w + b - a + 1
    end
  end
  return w
end
local function key_line(cx, cy, parts, size)           -- centred on cx, the capitals on cy
  local x = cx - key_w(parts, size) // 2
  for _, p in ipairs(parts) do
    if p.i then L.sprite('i_' .. p.i, x, cy - 8); x = x + (p.t and 18 or 16) end
    if p.t then
      local a, b = L.ink(p.t, size, true)
      text(x - a, cy - MID[size], p.t, size, { bold = true })
      x = x + b - a + 1
    end
    x = x + 5
  end
end
-- the two lines of a key: broken where the text says so ('/'), else between two parts, else where the longer is shortest
local function key_split(key)
  local words, cut = {}, nil
  for pi, p in ipairs(key) do
    local ic = p.i
    for w in (p.t or ''):gmatch('[^ ]+') do
      if w == '/' then cut = #words
      else words[#words + 1] = { i = ic, t = w, part = pi }; ic = nil end
    end
    if ic then words[#words + 1] = { i = ic, part = pi } end
  end
  local function line(a, b)
    local out, last = {}, nil
    for k = a, b do
      local w = words[k]
      if last and last.part == w.part then last.t = last.t .. ' ' .. w.t
      else last = { i = w.i, t = w.t, part = w.part }; out[#out + 1] = last end
    end
    if last and last.t then last.t = last.t:gsub('[,:]$', '') end
    return out
  end
  local one = line(1, #words)
  local best, l1, l2 = nil, nil, nil
  for k = 1, #words - 1 do
    if not cut or cut == k then
      local a, b = line(1, k), line(k + 1, #words)
      local wa, wb = key_w(a, 18), key_w(b, 18)
      local s = (wa > wb and wa or wb) - (words[k].part ~= words[k + 1].part and 40 or 0)
      if not best or s < best then best, l1, l2 = s, a, b end
    end
  end
  return one, l1, l2
end
-- how the key of a card is set: size, then one or two lines
local function key_fit(key, ally)
  local one, a, b = key_split(key)
  for size = 20, ally and 16 or 18, -2 do
    if key_w(one, size) <= KEY_W then return size, one end
  end
  -- never a lone number on a line of its own
  if b and #b == 1 and not b[1].i and key_w(b, 18) < 30 and key_w(one, 16) <= KEY_W then return 16, one end
  for size = 18, 16, -2 do
    if a and key_w(a, size) <= KEY_W and key_w(b, size) <= (not ally and KEY_W or size == 18 and KEY_W2 - 4 or KEY_W2) then return size, a, b end
  end
  return 16, one
end
U.key_fit, U.key_w = key_fit, key_w             -- tests/fit.py
-- a number in the middle of a round or square mark, by its ink: the old figures hang below the line
local function number_in(cx, cy, n, size)
  local a, b, t, u = L.ink(tostring(n), size, true)
  text(cx - (a + b + 1) // 2, cy - (t + u + 1) // 2, tostring(n), size, { bold = true })
end

-- the cost in its wax seal, middle at cx, cy. On a Revised card the wax is black and the cost white (0.12.0)
local function cost_in(cx, cy, d)
  number_in(cx, cy, d.cost, 20)
  if d.plus then L.invert(cx - 9, cy - 9, 20, 20, 'disc'); L.sprite('seal28', cx - 14, cy - 14) end      -- and its edge again, whole
end

-- A small card (0.10.0), 114 x 142 at x, y: a leaf torn from the book with the wax seal of its cost, a name over a thin line,
-- the picture, what it does, and on an ally its attack and health. Painted once and kept: the corner of the kept
-- picture is 4 left and 6 above the card, whole bytes in the hand (x = 4, 124, 244, 364)
local function card_name_at(x, y, w, nm)               -- one size smaller when it is long, then with the letters closer
  local ns, tight = 18, false
  local a, b = L.ink(nm, 18)
  if b - a >= w then ns = 16; a, b = L.ink(nm, 16) end
  if b - a >= w then tight = true; a, b = L.ink(nm, 16, false, true) end
  text(x - (a + b) // 2, y + (ns == 16 and 1 or 0), nm, ns, tight and { tight = true } or nil)
end
local function stats_at(x1, x2, y, atk, hp)            -- attack at the left, health at the right; y is their middle
  L.sprite('n_sword', x1, y - 7); L.sprite('n_heart', x2 - 14, y - 7)
  local a, b = L.ink(tostring(atk), 20, true)
  number_in(x1 + 17 + (b - a + 1) // 2, y, atk, 20)
  a, b = L.ink(tostring(hp), 20, true)
  number_in(x2 - 17 - (b - a + 1) // 2, y, hp, 20)
end
-- how rare a card is, always between the seal and the ink (0.13.0): one, two or three diamonds, a hollow one on a starter
local function rarity_at(cx, y, d, size)
  if d.type == 'curse' or d.token or not d.rar then return end
  local n = 'rar_' .. d.rar .. size
  local w = L.sprite_size(n)
  if w then L.sprite(n, cx - w // 2, y) end
end
local function card_face(d, card, v)
  local x, y = 4, 6
  L.sprite('leaf_' .. v, x - 3, y - 3)
  cost_in(x + 11, y + 11, d)
  rarity_at(x + 57, y + 7, d, 0)
  if D.INK_ICON[d.ink] then L.sprite('icon18_' .. D.INK_ICON[d.ink], x + 88, y + 6) end
  card_name_at(x + 59, y + 24, NAME_W, D.card_name(card))
  L.fill(x + 14, y + 45, 90, 1)
  L.sprite('handpic_' .. (d.ckey or d.pic), x + 6, y + 47)
  local ally = d.type == 'ally'
  local ks, k1, k2 = key_fit(d.key, ally)
  key_line(x + 59, y + (ally and (ks == 20 and 109 or 110) or k2 and 109 or 118), k1, ks)
  if k2 then key_line(x + 59, y + (ally and 126 or 127), k2, ks) end
  if ally then stats_at(x + 10, x + 106, y + 128, d.atk, d.hp) end
  if d.retain then L.sprite('ribbon', x + 75, y - 3) end
end
U.card_face = card_face

local function hand_card(x, y, card, opts)
  local d = D.def(card)
  local v = (card.id or 1) % 4 + 1
  L.stamp('card ' .. card.key .. (card.up and '+' or '') .. v, x - 4, y - 6, 128, 152, function()
    card_face(d, card, v)
    L.forget_sprite('handpic_' .. (d.ckey or d.pic))       -- it is in the finished card now: room for more cards
  end)
  -- the chosen one: a heavy edge, and its name in white on black
  if opts and opts.sel then
    vec(function(gg) V.rect(gg, x - 3, y - 4, 120, 149, 3) end)
    L.invert(x + 9, y + 21, 100, 24, 'slab', 9)
  end
end
-- a large card (0.10.0), 150 x 276, with its whole rule on it: rewards. px: where it stands in the kept piece
local function large_face(d, card, v, px)
  local x, y = px or 8, 6
  L.sprite('leafmid_' .. v, x - 3, y - 3)
  cost_in(x + 11, y + 11, d)
  rarity_at(x + 75, y + 9, d, 1)
  if D.INK_ICON[d.ink] then L.sprite('icon24_' .. D.INK_ICON[d.ink], x + 116, y + 7) end
  local nm = D.card_name(card)
  if L.width(nm, 20) <= 124 then center(x + 4, 146, y + 36, nm, 20) else card_name_at(x + 77, y + 38, 124, nm) end
  L.fill(x + 20, y + 61, 116, 1)
  -- a rule of five or six lines gets the small picture, so that it is always there in full
  local pic, ty = 'mid_' .. (d.ckey or d.pic), 162
  if #lay(d.text, 'r18', 130) > 4 then pic, ty = 'handpic_' .. (d.ckey or d.pic), 125 end
  L.sprite(pic, x + (ty == 162 and 8 or 25), y + 66)
  rich(x + 12, y + ty, d.text, 18, 130, 'center', 20)
  if d.type == 'ally' then stats_at(x + 14, x + 138, y + 256, d.atk, d.hp) end
  L.forget_sprite(pic)
end
U.large_face = large_face
local function large_card(x, y, card, sel)
  local v = (card.id or 1) % 4 + 1
  L.piece('large ' .. card.key .. (card.up and '+' or '') .. v, x - 4, y - 6, 156, 288, function(o) large_face(D.def(card), card, v, o + 4) end)
  if sel then
    vec(function(gg) V.rect(gg, x - 4, y - 5, 158, 285, 4) end)
    L.invert(x + 10, y + 32, 134, 28, 'slab', 4)
  end
end
U.hand_card = hand_card

-- paint the cards of the page after this one while this one is being read, two at a time, so that turning
-- the page has little left to do (1.0). The next frame cancels it.
local PREP = nil
function U.prepare(cards)
  if U.no_timer then return end
  local tok, i = {}, 1
  PREP = tok
  local function step()
    if PREP ~= tok then return end
    local n = 0
    while i <= #cards and n < 2 do
      local c = cards[i]
      i = i + 1
      if not L.stamped('card ' .. c.key .. (c.up and '+' or '') .. (c.id or 1) % 4 + 1) then hand_card(0, 0, c, nil); n = n + 1 end
    end
    if i <= #cards then ctx:after(60, function() pcall(step) end) end
  end
  pcall(function() ctx:after(250, function() pcall(step) end) end)
end

local function chip(x, y, parts, h)
  h = h or 24
  local w = icon_text_w(parts, 18) + 8
  icon_text(x + 4, y + (h - 20) // 2 - 1, parts, 18)
  vec(function(gg) V.rect(gg, x, y, w, h, 1) end)
  return w
end
local function chip_w(parts) return icon_text_w(parts, 18) + 8 end

-- what a character does, 25 px: an icon and a number, no box
local function act_w(t) return 24 + L.width(t, 25, true) end
local function act_at(x, y, ic, t)
  L.sprite('k_' .. ic, x, y + 3)
  L.text(x + 24, y, t, 25, { bold = true })
end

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
  return out
end

-- the action of a character and its effects in boxes, centred in a lane; drops chips that do not fit. Returns where
-- the action stands
local function badge_row(x0, y, ic, t, chips)
  local w0 = act_w(t)
  local w, list = w0, {}
  for _, c in ipairs(chips) do
    local cw = chip_w(c)
    if w + 5 + cw <= 156 then list[#list + 1] = c; w = w + 5 + cw end
  end
  local x = x0 + (160 - w) // 2
  act_at(x, y, ic, t)
  local cx = x + w0 + 5
  for _, c in ipairs(list) do cx = cx + chip(cx, y + 2, c) + 5 end
  return x, w0
end

-- health: a solid bar and the number left; a foe's block sits in a shield in front of the bar
local function hp_row(x0, y, cur, mx, block)
  local t = tostring(cur)
  local bw = 0
  if block and block > 0 then bw = math.max(24, L.width(tostring(block), 18, true) + 12) + 5 end
  local barw = bw > 0 and 62 or 80
  local w = bw + barw + 6 + L.width(t, 18)
  local x = x0 + (160 - w) // 2
  if bw > 0 then
    local sw, sx = bw - 5, x
    number_in(sx + sw // 2, y + 3, block, 18)
    vec(function(gg) V.shield(gg, sx, y - 5, sw, 20) end)
    x = x + bw
  end
  hatch_bar(x, y, barw, 10, cur / mx)
  L.text(x + barw + 6, y - 5, t, 18)
end

local function sel_card(F) return S.sel and F.hand[S.sel] end

------------------------------------------------------------------ the full card view
local function draw_card_view(def, title, notes, ally, shown_name)
  center(0, W, 42, title, 20)
  local cx, cy = 90, 66
  L.sprite('leafbig', cx - 3, cy - 3)
  cost_in(cx + 11, cy + 11, def)
  if D.INK_ICON[def.ink] then L.sprite('icon36_' .. D.INK_ICON[def.ink], cx + 252, cy + 10) end
  local dn = shown_name or def.name
  local ns = L.width(dn, 32) > 200 and 25 or 32
  center(cx + 8, 292, cy + 16 + (ns == 25 and 4 or 0), dn, ns)
  L.fill(cx + 34, cy + 57, 240, 1)
  L.sprite('cardview_' .. (def.ckey or def.pic), cx + 25, cy + 65)
  local typ = ({ ally = 'Ally', spell = 'Spell', charm = 'Charm', curse = 'Curse' })[def.type]
  local rr = def.type ~= 'curse' and not def.token and ({ c = 'Common', u = 'Uncommon', r = 'Rare', s = 'Starter' })[def.rar]
  center(cx, 300, cy + 210, rr and (typ .. ' · ' .. rr) or typ, 20)
  rarity_at(cx + 150, cy + 386, def, 1)
  local atk, hp = def.atk, def.hp
  if ally then atk, hp = ally.atk, ally.hp end
  rich(cx + 26, cy + 238, def.text, 20, 248, 'center')
  if def.type == 'ally' then
    L.sprite('k_sword', cx + 24, cy + 382); number_in(cx + 60, cy + 393, atk, 25)
    L.sprite('b_heart', cx + 258, cy + 382); number_in(cx + 244, cy + 393, hp, 25)
  end
  local y = cy + 430
  for i = 1, math.min(3, #notes) do
    L.sprite('slip', 20, y)
    rich(40, y + 10, notes[i], 18, 400, nil, 20)
    y = y + 82
  end
  local function shut() U.light = true; S.view = nil end
  hit(0, 32, W, H - 32, shut, shut)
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
local draw_boss_lanes
-- words whose letters slip once the Unwriter is in the page (U.stage below); everywhere else plain small capitals
local function undone() local F = S.fight; return F and F.undone and not F.over and math.min(4, math.max(0, F.turn - F.undone)) or 0 end
U.stage = undone
-- how far the rays behind the Unwriter's head have grown: 0 to 5, one more each turn, from the moment your turn ends (0.13.1)
function U.rays(F) return F.foes[4] and F.foes[4].key == 'unwriter' and F.undone and math.max(0, math.min(5, F.turn - F.undone + (F.res and F.turn > F.undone and 1 or 0))) or 0 end
function U.fading(x, y, s, size, bold, seed)
  local n = undone()
  if n == 0 then return text(x, y, s, size, bold and { bold = true } or nil) end
  local o = bold and { bold = true } or nil
  local i, done = 0, ''
  local run, rx = '', x                                        -- letters still in their place are set together
  for c in s:gmatch('[%z\1-\127\194-\244][\128-\191]*') do
    i = i + 1
    local h = (i * 7 + seed * 5) % 11                         -- which letters go, always the same ones
    local dy = 0
    if i > 1 and c:match('%a') and h < n * 2 then dy = h < n - 1 and 99 or 3 + (h * 5) % 7 end
    if dy == 0 then run = run .. c
    else
      local cx = x + L.width(done, size, bold)
      if run ~= '' then text(rx, y, run, size, o); run = '' end
      if dy < 99 then text(cx, y + dy, c, size, o) end
      rx = x + L.width(done .. c, size, bold)
    end
    done = done .. c
  end
  if run ~= '' then text(rx, y, run, size, o) end
  return L.width(s, size, bold)
end

-- The page coming undone (0.13.0): from the turn after the Unwriter rises, a little more each turn up to the fourth. Ink runs
-- from the lines, smudges lie on pictures, lines break. Numbers, rules and bars are never covered, and no tap area moves
local function draw_undone(F, hand)
  local n = undone()
  if n == 0 then return end
  local function un(k, x, y) L.sprite('un_' .. k, x, y) end
  un('run1', 90, 367); un('run2', 394, 460)
  if n >= 2 then
    for _, q in ipairs({ { 176, 30 }, { 262, 18 } }) do L.clear(q[1], 365, q[2], 5); L.fill(q[1] + 2, 369, q[2] - 3, 2) end
    L.clear(60, 458, 44, 4); L.fill(63, 461, 40, 2)
    un('smear2', 16, 424); un('creep1', 0, 367); un('creep2', 471, 144)
  end
  if n >= 3 then
    un('run2', 44, 414); un('creep3', 0, 144)
    L.clear(300, 458, 26, 4); L.fill(300, 462, 24, 2)
    un('run2', 466, 460)
  end
  if n >= 4 then un('spat2', 54, 372); L.clear(120, 458, 20, 4); un('run3', 0, 140) end
  if not hand then return end
  local m = #F.hand
  for i = 1, m do
    local x, y = CARD_POS[i][1], CARD_POS[i][2]
    local id = F.hand[i].id or i
    if (id + i) % 2 == 0 or n >= 3 then un('run1', x + 14 + (id * 17) % 70, y + 45) end
    if n >= 2 and id % 3 == 1 then un('smear1', x + 10, y + 60) end
    if n >= 3 and id % 3 == 2 then un('thumb2', x + 20 + (id * 7) % 40, y + 50) end
    if n >= 4 and id % 3 == 0 then un('spat1', x + 30, y + 52) end
    if n >= 3 then L.clear(x + 24 + (id * 13) % 40, y + 138, 20, 6) end
  end
  if n >= 2 then un('run3', 112, 504); un('run2', 352, 506) end
  if n >= 3 then un('run5', 232, 504) end
  if n >= 4 then un('run4', 352, 506) end
  -- the empty part of the hand takes the most of it
  if m < 8 then
    local x = m <= 4 and 20 or CARD_POS[m + 1][1] + 8
    if n >= 2 then un('thumb1', x + 50, 690) end
    if m <= 6 then un('smear3', x + 70, 720 + n * 6) end
    if n >= 3 and m <= 5 then un('spat1', x + 190, 668); un('smear2', x + 200, 752) end
  end
end

local function combat_head(F)
  local X = S.run
  local tx = 205
  if X and X.fight == F then
    local wh = 'Vol. ' .. RU.where(X)
    U.fading(10, 7, wh, 20, true, 9)
    -- Vial slots: tap one to use it
    local vx = 22 + L.width(wh, 20, true)
    for i = 1, D.VIAL_SLOTS do
      local v = F.vials[i]
      local x = vx + (i - 1) * 27
      L.sprite(v and 'b_vial' or 'b_vial_empty', x, 7)
      if v then
        local slot = i
        if S.vsel == i then L.invert(x - 3, 4, 28, 29, 'slab', 3) end
        hit(x - 4, 0, 27, 37, function() S.sel = nil; S.vsel = (S.vsel ~= slot) and slot or nil end,
          function() S.sel = nil; S.vsel = slot end)
      end
    end
    tx = vx + D.VIAL_SLOTS * 27 + 10
  else
    text(10, 7, 'Practice', 20, { bold = true })
  end
  if U.rays(F) < 3 then U.fading(tx, 7, 'Turn', 20, nil, 3); tx = tx + L.width('Turn ', 20) end      -- later the word is gone, and the rays stand there
  text(tx, 7, tostring(F.turn), 20)
  local n = tostring(#F.draw + #F.discard + #F.hand)
  local nx = 428 - L.width(n, 18)
  text(nx, 8, n, 18); L.sprite('i_deck', nx - 20, 10)
  if X and X.fight == F then
    hit(nx - 26, 0, 428 - nx + 28, 37, function() S.rv = { kind = 'deck', mode = 'view', page = 1 } end, nil, 'Deck')
    -- the relics have a button of their own (0.13.0)
    local m = tostring(#X.relics)
    local mx = nx - 38 - L.width(m, 18)
    text(mx, 8, m, 18); L.sprite('b_relic', mx - 24, 9)
    hit(mx - 30, 0, nx - 26 - (mx - 30), 37, function() S.rv = { kind = 'relics' } end, nil, 'Relics')
  end
  L.sprite('b_menu', 446, 8)
  line(8, 37, W - 16, 2)
  hit(430, 0, 50, 38, function() if X and X.fight == F then S.rv = { kind = 'menu' } else S.view = { kind = 'menu' } end end)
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
  say_center(0, W, 96, 'Tap a card in your discard pile, then Return it to your hand.', 18)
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
  say_center(0, W, 96, copy and 'Tap a card in your hand to copy it.' or 'Tap a card in your hand to Erase it for this fight.', 18)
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
  local lines = win and { 'The page is clear in ' .. F.turn .. ' turns.', D.HERO.name .. ' has ' .. F.hero.hp .. ' of ' .. F.hero.max .. ' health left.' }
    or { D.HERO.name .. ' falls on turn ' .. F.turn .. '.', 'The Blot spreads a little further.' }
  for i, s in ipairs(lines) do center(0, W, 160 + (i - 1) * 26, s, 20) end
  button(90, 250, 300, 56, 'Fight again', function() start_fight(nil) end, true)
  button(90, 318, 300, 50, 'Choose Encounter', function() S.screen = 'encounters'; S.fight = nil end)
  button(90, 380, 300, 50, 'Title', function() S.screen = 'title'; S.fight = nil end)
  -- the last events of the fight
  local y = 470
  center(0, W, y, 'The last lines of the fight', 18)
  for i = math.max(1, #F.log - 5), #F.log do y = y + 22; say_center(0, W, y, F.log[i], 18) end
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
-- in the gap between the two rows, y 200 to 222. Ally to foe goes up at x + 64, across at y 215; foe to ally comes down at
-- x + 96, across at y 207. Foe to hero runs down the middle of an open lane, or along its edge past an ally
local function arrow(gg, fk, fl, tk, tl, heavy, past)
  local lw, dashed = heavy and 3 or 2, not heavy
  if fk == 'ally' and tk == 'foe' then
    local xa, xt = LANE_X[fl] + 64, LANE_X[tl] + 64
    if fl == tl then V.line(gg, xa, 221, xa, 211, lw)
    else seg(gg, xa, 221, xa, 215, lw, dashed); seg(gg, xa, 215, xt, 215, lw, dashed); seg(gg, xt, 215, xt, 211, lw, dashed) end
    head(gg, xt, 200, true, lw)
  elseif fk == 'foe' and tk == 'ally' then
    local xf, xt = LANE_X[fl] + 96, LANE_X[tl] + 96
    if fl == tl then V.line(gg, xf, 200, xf, 210, lw)
    else seg(gg, xf, 200, xf, 207, lw, dashed); seg(gg, xf, 207, xt, 207, lw, dashed); seg(gg, xt, 207, xt, 210, lw, dashed) end
    head(gg, xt, 222, false, lw)
  elseif fk == 'foe' and tk == 'hero' then
    local xf = LANE_X[fl] + (past and (fl == 3 and 153 or 160) or 80)
    seg(gg, xf, 201, xf, 348, lw, dashed)
    head(gg, xf, 361, false, lw)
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
    if e.summon then t.summon = e.rise and 'Rises' or 'Joins' end
    if e.note then t.note = e.note end
  end
  return out
end

-- the words shown on a target for this step, fitted to maxw
local function fx_words(t, maxw)
  local c = {}
  if t.dead then c = { t.k == 'foe' and 'Blotted out' or 'Falls' }
  elseif t.summon then c = { t.summon }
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
    say_center(0, W, 758, 'Tap the message above the hand to read this turn again.')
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
  say_center(0, W, 760, by_tap() and 'Tap for the next one.' or ('Next in ' .. secs(U.cfg.delay) .. '. Tap to go on now.'), 18)
end

local function draw_lastturn(F)
  local T = F.lastturn
  center(0, W, 44, T and ('Turn ' .. T.turn .. ', after End Turn') or 'Turn log', 25, true)
  local y = 84
  if not T then
    center(0, W, y, 'No turn has ended yet.', 20); y = y + 30
  else
    text(20, y, 'Health', 20, { bold = true }); y = y + 26
    if #T.changes == 0 then say(30, y, 'No one lost health.', 18); y = y + 22 end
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
      if y > 740 then say(30, y, 'and ' .. (#T.lines - i + 1) .. ' more', 18); break end
      y = y + rich(30, y, i .. '. ' .. s, 18, 420, nil, 21)
    end
  end
  say_center(0, W, 768, 'Tap to close', 18)
  local function shut() U.light = true; S.view = nil end
  hit(0, 32, W, H - 32, shut, shut)
end

------------------------------------------------------------------ a boss behind its lanes (0.13.0)
-- The boss leans over the line at BL and its minions stand in the lanes under it, a little smaller than the foes of other fights.
-- Each of them is a picture, a name and one line with what it does, its bar and its health; an ally is the same turned round.
local BL, FY, FN, FS, AS, AN, AY = 141, 145, 210, 231, 268, 284, 305      -- line; foe: figure, name, strip; ally: strip, name, figure
local function strip(x0, y, ic, t, cur, mx, falls)
  local x = x0 + 5
  if ic then L.sprite('i_' .. ic, x, y + 2); x = x + 19 end
  if t and t ~= '' then x = x + text(x, y - 1, t, 18, { bold = true }) + 6 end
  local h = falls and 'Falls' or tostring(cur)
  local hx = x0 + 155 - L.width(h, 18, falls)
  local bw = hx - 6 - x
  if falls then L.fill(x, y + 5, bw, 10); L.wipe(x + 1, y + 6, bw - 2, 8); L.hatch(x + 2, y + 7, bw - 4, 6, 5)
  else hatch_bar(x, y + 5, bw, 10, cur / mx) end
  text(hx, y, h, 18, { bold = falls })
end
-- marks beside a figure, one under the other: an icon and a number
local function side_marks(x, y, list)
  for i = 1, math.min(3, #list) do
    L.sprite('i_' .. list[i][1], x, y + 2)
    if list[i][2] then text(x + 18, y - 1, tostring(list[i][2]), 18) end
    y = y + 19
  end
end
local function marks_of(u, foe)
  local o = {}
  if u.guard then o[#o + 1] = { 'ward' } end
  if foe and u.block > 0 then o[#o + 1] = { 'wardh', u.block } end
  if (u.faded or 0) > 0 then o[#o + 1] = { 'faded', u.faded } end
  if (u.torn or 0) > 0 then o[#o + 1] = { 'torn', u.torn } end
  if (u.blot or 0) > 0 then o[#o + 1] = { 'drop', u.blot } end
  if (u.barbed or 0) > 0 then o[#o + 1] = { 'thorn', u.barbed } end
  if (u.flourish or 0) > 0 then o[#o + 1] = { 'up', u.flourish } end
  return o
end
local function small_name(x0, y, s, bold)
  local z = L.width(s, 18, bold) <= 154 and 18 or 16
  center(x0, 160, y + (18 - z) // 2, s, z, bold)
end
-- who strikes whom. Between the strips in a lane; an ally goes up through an open lane to the boss; the boss comes down an open
-- lane, or down the gap beside a held one and then across
local function boss_arrow(F, gg, fk, fl, tk, tl, heavy)
  local lw, dashed = heavy and 3 or 2, not heavy
  local function mid(l) return LANE_X[l] + 80 end
  if fk == 'ally' then
    if tl <= 3 then
      local xa, xt = mid(fl) + 14, mid(tl) + 14
      if fl ~= tl then seg(gg, xa, 267, xa, 260, lw, dashed); seg(gg, xa, 260, xt, 260, lw, dashed) end
      head(gg, xt, 254, true, lw)
    else
      local x = mid(fl) + 16
      if F.foes[4] and F.foes[5] and fl == 2 then x = mid(2) + (tl == 4 and -44 or 44) end
      seg(gg, x, 266, x, BL + 14, lw, dashed)
      head(gg, x, BL + 4, true, lw)
    end
  elseif fl <= 3 then
    if tk == 'ally' then
      local xf, xt = mid(fl) - 14, mid(tl) - 14
      if fl ~= tl then seg(gg, xf, 252, xf, 258, lw, dashed); seg(gg, xf, 258, xt, 258, lw, dashed) end
      head(gg, xt, 267, false, lw)
    else
      local x = F.allies[fl] and LANE_X[fl] + (fl == 3 and 157 or 160) or mid(fl)
      seg(gg, x, 254, x, 350, lw, dashed)
      head(gg, x, 363, false, lw)
    end
  else
    local it = F.foes[fl] and F.foes[fl].intent or {}
    local top = BL + 3
    if tk == 'ally' then
      if not F.foes[tl] then
        local x = mid(tl) - 16
        seg(gg, x, top, x, 256, lw, dashed); head(gg, x, 267, false, lw)
      else
        local g = (fl == 5 or tl == 3) and 320 or 160
        local x = mid(tl) + (g > mid(tl) and 46 or -46)
        seg(gg, g, top, g, 258, lw, dashed); seg(gg, g, 258, x, 258, lw, dashed)
        head(gg, x, 267, false, lw)
      end
    else
      local l = it.lane
      local x = (l and not F.foes[l] and not F.allies[l]) and mid(l) - 16 or ((fl == 5 or l == 3) and 320 or 160)
      seg(gg, x, top, x, 350, lw, dashed); head(gg, x, 363, false, lw)
    end
  end
end

-- the boss's own half. The Unwriter's is black: what is written there is white
local function draw_plate(F, q, t, x, w, right)
  local f = F.foes[t]
  local two = F.foes[4] and F.foes[5] or F.kind == 'boss' and F.twins
  local dark = f and f.key == 'unwriter'
  if not f then
    if q.fxs['foe' .. t] then center(x or 0, w or W, 80, 'Blotted out', 20, true) end
    return
  end
  local word = q.fxs['foe' .. t] and fx_words(q.fxs['foe' .. t], w or 118)
  local ic, v, sub = C.plate(f, F)
  local function health(hx, hw)
    local nm = two and (t == 4 and 'Left' or 'Right') or D.FOES[f.key].short or f.name
    U.fading(hx, 42, nm, L.width(nm, 20, true) <= hw and 20 or 18, true, 4)
    L.sprite('i_heart', hx, 70)
    local hp = tostring(math.max(0, f.hp))
    local bw = hw - 22 - 6 - L.width(hp, 18)
    hatch_bar(hx + 21, 71, bw, 13, math.max(0, f.hp) / f.max)
    text(hx + 21 + bw + 6, 67, hp, 18)
    -- block and effects on one line, as many as fit
    local cx = hx
    for _, m in ipairs(marks_of(f, true)) do
      local mw = 20 + (m[2] and L.width(tostring(m[2]), 18) + 8 or 0)
      if cx + mw > hx + hw then break end
      L.sprite('i_' .. m[1], cx, two and 91 or 95)
      if m[2] then text(cx + 18, two and 88 or 92, tostring(m[2]), 18) end
      cx = cx + mw
    end
  end
  local function action(ax, ay, aw, words)
    if word then center(ax, aw, ay + 3, word, L.width(word, 20, true) <= aw and 20 or 18, true) return end
    if v ~= '' or ic then
      local vz = L.width(v, 25, true) <= aw - 28 and 25 or 20
      local x1 = ax + (aw - 26 - L.width(v, vz, true)) // 2
      if ic then L.sprite('k_' .. ic, x1, ay + 3) end
      text(x1 + 26, ay + (25 - vz) // 2, v, vz, { bold = true })
    end
    if words and sub ~= '' then rich(ax, ay + 30, sub, 18, aw, 'center', 18, 3) end
  end
  if two then
    health(x, w); action(x, 108, w, false)
  else
    health(12, 118); action(354, 46, 118, true)
    if dark then L.invert(8, 41, 126, 74); L.invert(352, 41, 122, 74) end      -- white in the picture under it (unwriter.lua)
  end
end

function draw_boss_lanes(F, q)
  local tg, tkind, fxs, act, res = q.tg, q.tkind, q.fxs, q.act, q.res
  local b4, b5 = F.foes[4], F.foes[5]
  if b5 then F.twins = true end
  local function aim(t)                                  -- a tap on the boss, or on an open lane that leads to it
    if tg and tkind == 'foe' and tg[t] then U.act(F, t) else S.sel = nil end
  end
  -- portraits
  local dark = b4 and b4.key == 'unwriter'
  if F.twins then
    if b4 then L.sprite('loom_wyvern_left', 94, 38) end
    if b5 then L.sprite('loom_wyvern_right', 236, 38) end
    line(8, BL, W - 16, 2)
    draw_plate(F, q, 4, 8, 88); draw_plate(F, q, 5, 384, 88)
    for t, x in pairs({ [4] = 0, [5] = 240 }) do
      if F.foes[t] then
        if tg and tkind == 'foe' and tg[t] then vec(function(gg) V.rect(gg, x + 3, 40, 234, 100, 2) end) end
        hit(x, 38, 240, 104, function() aim(t) end, function() S.view = { kind = 'foe', lane = t } end, t == 4 and 'Boss' or 'Boss 2')
      end
    end
  else
    if dark then
      -- it moves with every card played and every step of a turn, and holds still for the rest (0.15.1)
      UW.draw(F, U.rays(F), F.turn .. ' ' .. (res and res.n or 0) .. ' ' .. (F.cards_turn or 0))
    else
      if b4 and b4.phase2 == 'unwriter' then UW.ahead(F, 0) end     -- it will have to be quick
      if b4 and b4.down then L.sprite('mini_fallen', 180, 66)
      elseif b4 then
        local n = 'loom_' .. b4.key
        local pw = L.sprite_size(n)
        if pw then L.sprite(n, (W - pw) // 2, 38) end
      end
      line(8, BL, W - 16, 2)
    end
    draw_plate(F, q, 4)
    if b4 then
      if tg and tkind == 'foe' and tg[4] then
        if dark then vec(function(gg) for _, e in ipairs({ { 3, 40, 474, 2 }, { 3, 134, 128, 2 }, { 349, 134, 128, 2 }, { 3, 40, 2, 96 }, { 475, 40, 2, 96 } }) do gg:rect(e[1], e[2], e[3], e[4], { fill = true, color = 0 }) end end)
        else vec(function(gg) V.rect(gg, 3, 40, W - 6, 100, 2) end) end
      end
      hit(0, 38, W, 104, function() aim(4) end, function() S.view = { kind = 'foe', lane = 4 } end, 'Boss')
    end
  end
  -- minions
  for l = 1, 3 do
    local f, x0, lane = F.foes[l], LANE_X[l], l
    local t = fxs['foe' .. l]
    local wd, ws = nil, 18
    if t then wd, ws = fx_words(t, 154) end
    if f then
      local n = mini_art(f)
      local pw = L.sprite_size(n)
      if pw then L.sprite(n, x0 + (160 - pw) // 2, FY) end
      side_marks(x0 + 122, FY + 4, marks_of(f, true))
      if wd then center(x0, 160, FN, wd, ws, true) else small_name(x0, FN, f.name) end
      local ic, v = C.intent(f, F)
      strip(x0, FS, ic, v, math.max(0, f.hp), f.max)
      local aimed = tg and tkind == 'foe' and tg[l]
      if aimed then vec(function(gg) V.rect(gg, x0 + 3, 144, 154, 112, 2) end) end
      hit(x0, 143, 160, 115, function() if aimed then U.act(F, lane) else S.sel = nil end end, function() S.view = { kind = 'foe', lane = lane } end)
    else
      if wd then center(x0, 160, FN, wd, ws, true); if t.dead then L.sprite('mini_fallen', x0 + 20, FY) end
      else vec(function(gg) seg(gg, x0 + 15, BL + 8, x0 + 15, 252, 1, true); seg(gg, x0 + 145, BL + 8, x0 + 145, 252, 1, true) end) end
      -- the lane is open: a tap here means what is behind it
      local b = C.behind(F, l)
      if b then hit(x0, 143, 160, 115, function() aim(b) end) end
    end
  end
  -- allies
  for l = 1, 3 do
    local a, x0, lane = F.allies[l], LANE_X[l], l
    local t = fxs['ally' .. l]
    local wd, ws = nil, 18
    if t then wd, ws = fx_words(t, 154) end
    local aimed = tg and tg[l] and (tkind == 'lane' or tkind == 'ally')
    if a then
      strip(x0, AS, 'sword', tostring(a.atk), a.hp, a.max, q.pv.falls[l] and not res)
      if wd then center(x0, 160, AN, wd, ws, true) else small_name(x0, AN, a.name) end
      L.sprite('handpic_' .. a.key, x0 + 28, AY)
      side_marks(x0 + 122, AY - 1, marks_of(a))
      if a.wet then
        L.gray(x0 + 32, AY, 96, 54); L.gray(x0 + 5, AS, 150, 18)
        local gx, gy = x0 + 63, AY + 8
        for _, c in ipairs({ { 1, 0, 32, 8 }, { 5, 8, 24, 8 }, { 10, 16, 14, 6 }, { 5, 22, 24, 8 }, { 1, 30, 32, 8 } }) do L.clear(gx + c[1], gy + c[2], c[3], c[4]) end
        L.sprite('glass', gx, gy)
      end
      if aimed then vec(function(gg) V.rect(gg, x0 + 3, 263, 154, 99, 2) end) end
      hit(x0, 260, 160, 104, function() if aimed then U.act(F, lane) else S.sel = nil end end, function() S.view = { kind = 'ally', lane = lane } end)
    elseif aimed then
      vec(function(gg) V.rect(gg, x0 + 12, 268, 136, 92, 1); V.rect(gg, x0 + 16, 272, 128, 84, 1) end)
      L.sprite('i_plus', x0 + 69, 278)
      center(x0, 160, 300, 'Open lane', 20, true)
      small_name(x0, 326, q.what or '')
      hit(x0, 260, 160, 104, function() U.act(F, lane) end)
    elseif wd then center(x0, 160, AN, wd, ws, true); if t.dead then L.sprite('mini_ally_fallen', x0 + 28, AY) end
    elseif F.fallen and F.fallen.ally[l] and not F.foes[l] then L.sprite('mini_ally_fallen', x0 + 28, AY) end
  end
  -- who strikes whom
  if act then
    for _, t in pairs(fxs) do
      if (t.hits > 0 or t.dead) and not (t.k == act[1] and t.l == act[2]) then
        local tk, tl = t.k, t.l
        vec(function(gg) boss_arrow(F, gg, act[1], act[2], tk, tl, true) end)
      end
    end
    if act[1] == 'ally' then vec(function(gg) V.rect(gg, LANE_X[act[2]] + 1, 262, 158, 102, 4) end)
    elseif act[2] <= 3 then vec(function(gg) V.rect(gg, LANE_X[act[2]] + 1, 143, 158, 113, 4) end)
    elseif not dark then vec(function(gg) V.rect(gg, F.twins and (act[2] == 5 and 241 or 1) or 1, 39, F.twins and 238 or 478, 102, 4) end) end
  elseif not res and not S.sel then
    for _, a in ipairs(q.pv.arrows or {}) do vec(function(gg) boss_arrow(F, gg, a[1], a[2], a[3], a[4], false) end) end
  end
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
          local _, _, desc = C.intent(f, F)
          notes[#notes + 1] = '*Facing:* ' .. f.name .. ', ' .. desc .. '.'
        end
        for _, n in ipairs(card_notes(a.key)) do notes[#notes + 1] = n end
        draw_card_view(D.def(a.card or a.key), C.lane_name(v.lane) .. ' lane · ' .. a.name .. ' · tap to close', notes, a, a.card and D.card_name(a.card) or a.name)
      end
    elseif v.kind == 'hero' then
      -- the hero page: full engraving, current numbers, then what is always in effect
      local h = F.hero
      center(0, W, 40, D.HERO.name, 32)
      say_center(0, W, 78, D.HERO.title, 18)
      local hk = D.HERO.key
      L.sprite(hk .. '_196', 14, 104)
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
      if h.faded == 0 and h.blot == 0 then say(x, y, 'No effects on you now.', 18); y = y + 28 end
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
        -- played once: that card's own words, which are other ones when it was Revised (0.12.0)
        local one, many = nil, 0
        for _, c in ipairs(F.charmcards or {}) do if type(c) == 'table' and D.def(c).charm == k then one, many = c, many + 1 end end
        if many == 1 then lines[#lines + 1] = '*' .. D.card_name(one) .. ' (charm, this fight):* ' .. D.def(one).text
        else lines[#lines + 1] = '*' .. (cd and cd.name or k) .. (n > 1 and (' x' .. n) or '') .. ' (charm, this fight):* ' .. tx end
      end
      local ty = math.max(388, y + 6)
      text(14, ty, 'Always in effect', 20, { bold = true }); ty = ty + 26
      for i, s0 in ipairs(lines) do
        if ty > 748 then say(20, ty, 'and ' .. (#lines - i + 1) .. ' more', 18); break end
        ty = ty + rich(20, ty, s0, 18, 440, nil, 21) + 4
      end
      say_center(0, W, 770, 'Tap to close', 18)
      hit(0, 32, W, H - 32, function() S.view = nil end, function() S.view = nil end)
    elseif v.kind == 'foe' then
      local f = F.foes[v.lane]
      if not f then S.view = nil else
        center(0, W, 60, f.name, L.width(f.name, 32) > 460 and 25 or 32)
        local ty = 206
        local bw, bh = L.sprite_size(big_art(f.key))
        local was = f.art and L.sprite_size('cardview_' .. f.art:sub(7)) and f.art:sub(7)      -- a Blank: the card it was, the wrong way round
        if was then
          L.sprite('cardview_' .. was, 115, 104)
          L.invert(115, 104, 250, 138, 'slab', 5)
          ty = 250
        elseif bw then
          L.sprite(big_art(f.key), (W - bw) // 2, 100)
          ty = 100 + bh + 6
        end
        center(0, W, ty, f.hp .. ' of ' .. f.max .. ' health', 20)
        local _, _, desc = C.intent(f, F)
        local y = ty + 44
        local lines = { '*Next:* ' .. desc .. '.' }
        -- every move it can make, since it picks them at random (0.3.4: the boss splash is this page)
        local seen, mv = {}, {}
        for _, e in ipairs(D.FOES[f.key].pattern) do
          local _, _, d2 = C.intent(setmetatable({ intent = e }, { __index = f }), F)
          local short = (d2 or ''):match('^([^:]+)') or d2
          if short and not f.down and not seen[short] then seen[short] = true; mv[#mv + 1] = short end
        end
        if f.back and not f.down then
          lines[#lines + 1] = '*Behind its lanes:* allies strike it through an open lane. Cards and Vials reach it only while a lane is open.'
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
        if f.rage > 0 then lines[#lines + 1] = '*Grows:* it gains Gilded ' .. f.rage .. ' each time it acts.' end
        for _, s in ipairs(lines) do
          if y + 76 > 768 then break end
          L.sprite('slip', 20, y)
          rich(40, y + 10, s, 18, 400, nil, 20)
          y = y + 82
        end
        if y + 30 <= 800 then say_center(0, W, y + 10, 'Tap to close', 18) end
        hit(0, 32, W, H - 32, function() S.view = nil end, function() S.view = nil end)
      end
    end
    return
  end

  local card = sel_card(F)
  local cdef = card and D.def(card)
  local tg, tkind = nil, nil
  local vkey = S.vsel and F.vials[S.vsel]
  if not vkey then S.vsel = nil end
  local vdef = vkey and D.VIALS[vkey]
  if S.sel or S.vsel or (S.psel and not C.power_ok(F)) then S.psel = nil end
  if S.psel then tg, tkind = C.targets_for(F, D.HERO.power.target)
  elseif card and C.playable(F, S.sel) then tg, tkind = C.targets(F, S.sel)
  elseif vdef and C.vial_ok(F, S.vsel) then tg, tkind = C.targets_for(F, vdef.target) end
  local pv = C.preview(F)
  local back = F.foes[4] or F.foes[5]
  local hidden = back and not back.down and not C.behind_open(F)          -- a boss no card can reach now

  local res = F.res
  local act = res and not res.summary and res.act
  local fxs = act and step_fx(res) or {}
  -- where a foe fell: the ink left of it, until the lane fills or the turn after its fall ends
  local boss = F.kind == 'boss'
  if boss then draw_boss_lanes(F, { tg = tg, tkind = tkind, pv = pv, res = res, act = act, fxs = fxs, what = (S.psel and D.HERO.power or cdef or vdef or {}).name }) end
  for l = 1, boss and 0 or 3 do
    if not F.foes[l] and F.fallen and F.fallen.foe[l] then
      L.sprite('fallen_foe', LANE_X[l] + 24, 64)
      if not fxs['foe' .. l] then center(LANE_X[l], 160, 161, 'Blotted out', 20) end   -- step words show instead
    end
  end
  for l = 1, boss and 0 or 3 do
    local f, x0 = F.foes[l], LANE_X[l]
    if f then
      local ic, t = C.intent(f, F)
      badge_row(x0, 38, ic, t, foe_chips(f))
      local n = lane_art(f.key)
      local pw, ph = L.sprite_size(n)
      if pw then L.sprite(n, x0 + (160 - pw) // 2, 65) end
      local t = fxs['foe' .. l]
      local wd, ws = nil, 20
      if t then wd, ws = fx_words(t, 156) end
      if wd then center(x0, 160, 161 + (20 - ws) // 2, wd, ws, true)
      else center(x0, 160, 161, (f.boss or f.elite) and D.FOES[f.key].short or f.name, 20) end
      hp_row(x0, 186, math.max(0, f.hp), f.max, f.block)
      local lane = l
      if tg and tkind == 'foe' and tg[l] then
        vec(function(gg) V.rect(gg, x0 + 3, 40, 154, 166, 2) end)
        hit(x0, 38, 160, 164, function() U.act(F, lane) end, function() S.view = { kind = 'foe', lane = lane } end)
      else
        hit(x0, 38, 160, 164, function() S.sel = nil end, function() S.view = { kind = 'foe', lane = lane } end)
      end
    end
  end
  for l = 1, boss and 0 or 3 do
    local t = fxs['foe' .. l]
    if t and not F.foes[l] then
      local wd, ws = fx_words(t, 156)
      if wd then center(LANE_X[l], 160, 161 + (20 - ws) // 2, wd, ws, true) end
    end
  end

  -- allies are the foes turned round (0.10.0): health next to the arrow, the name, the figure, and the action at the foot
  for l = 1, boss and 0 or 3 do
    local a, x0 = F.allies[l], LANE_X[l]
    local lane = l
    if a then
      if pv.falls[l] and not res then
        L.fill(x0 + 18, 225, 76, 10); L.wipe(x0 + 19, 226, 74, 8); L.hatch(x0 + 20, 227, 72, 6, 5)
        text(x0 + 99, 219, 'Falls', 18, { bold = true })
      else hp_row(x0, 225, a.hp, a.max) end
      local t = fxs['ally' .. l]
      local wd, ws = nil, 20
      if t then wd, ws = fx_words(t, 156) end
      if wd then center(x0, 160, 237 + (20 - ws) // 2, wd, ws, true)
      else center(x0, 160, 237, a.name, L.width(a.name, 20) > 156 and 18 or 20) end
      L.sprite('ally_' .. a.key, x0 + 24, 261)
      local ax, aw = badge_row(x0, 335, 'sword', tostring(a.atk), ally_chips(a))
      -- an ally played this turn waits: it first strikes at the end of your next turn. It is gray, with the hourglass on it
      if a.wet then
        L.gray(x0 + 32, 261, 96, 76); L.gray(ax, 336, aw, 27)
        local gx, gy = x0 + 63, 280
        for _, q in ipairs({ { 1, 0, 32, 8 }, { 5, 8, 24, 8 }, { 10, 16, 14, 6 }, { 5, 22, 24, 8 }, { 1, 30, 32, 8 } }) do L.clear(gx + q[1], gy + q[2], q[3], q[4]) end
        L.sprite('glass', gx, gy)
      end
    end
    if not a and fxs['ally' .. l] then
      local wd, ws = fx_words(fxs['ally' .. l], 156)
      if wd then center(x0, 160, 237 + (20 - ws) // 2, wd, ws, true) end
    elseif not a and F.fallen and F.fallen.ally[l] and not (tg and tg[l]) then
      -- where an ally fell: the blot, until the lane fills or the turn after its fall ends
      L.sprite('ally_fallen', x0 + 24, 261)
      center(x0, 160, 237, 'Blotted out', 20)
    end
    if tg and tg[l] and (tkind == 'lane' or tkind == 'ally') then
      if a then
        vec(function(gg) V.rect(gg, x0 + 3, 214, 154, 150, 2) end)
      else
        L.sprite('lane_open', x0 + 16, 226)
        L.sprite('i_plus', x0 + 69, 246)
        center(x0, 160, 270, 'Open lane', 20, true)
        say_center(x0, 160, 294, 'Tap to play')
        center(x0, 160, 316, (S.psel and D.HERO.power or cdef or vdef).name, 18)
      end
      hit(x0, 216, 160, 148, function() U.act(F, lane) end,
        a and function() S.view = { kind = 'ally', lane = lane } end or nil)
    elseif a then
      hit(x0, 216, 160, 148, function() S.sel = nil end, function() S.view = { kind = 'ally', lane = lane } end)
    end
  end

  -- who hits whom: heavy arrows for this step, dashed ones for the plan before End Turn
  if boss then                                          -- draw_boss_lanes has its own
  elseif act then
    for _, t in pairs(fxs) do
      if (t.hits > 0 or t.dead) and not (t.k == act[1] and t.l == act[2]) then
        local fk, fl, tk, tl = act[1], act[2], t.k, t.l
        local past = tk == 'hero' and F.allies[fl] and true
        vec(function(gg) arrow(gg, fk, fl, tk, tl, true, past) end)
      end
    end
  elseif not res and not S.sel then
    for _, a in ipairs(pv.arrows or {}) do
      local past = a[3] == 'hero' and F.allies[a[2]] and true
      vec(function(gg) arrow(gg, a[1], a[2], a[3], a[4], false, past) end)
    end
  end
  -- the character resolving now
  if act and not boss then
    local x0 = LANE_X[act[2]]
    if act[1] == 'foe' then vec(function(gg) V.rect(gg, x0 + 1, 39, 158, 168, 4) end)
    else vec(function(gg) V.rect(gg, x0 + 1, 213, 158, 152, 4) end) end
  end

  -- the hero plate
  local h = F.hero
  line(8, 366, W - 16, 2)
  L.sprite(D.HERO.key .. '_head80', 12, 373)
  local nx = 104 + L.width(D.HERO.name, 20, true)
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
    local hw = ht and fx_words(ht, 210)
    if hw then text(104, 372, hw, 20, { bold = true }) else
      U.fading(104, 372, D.HERO.name, 20, true, 6)
      local cx = nx + 6
      S.chip_box = nil
      for _, c in ipairs(chips) do if cx + chip_w(c) <= 320 then chip(cx, 372, c); cx = cx + chip_w(c) + 4 end end
      if S.charm_chip and not res then S.chip_box = { nx + 4, 368, cx - nx, 32 } end
      nx = cx
    end
  end
  L.sprite('i_heart', 104, 402)
  local ht = h.hp .. '/' .. h.max
  L.sprite('i_wardh', 104, 430)
  text(125, 426, tostring(h.ward), 20, { bold = true })
  local px = 125 + L.width(tostring(h.ward), 20, true) + 8
  for i = 1, h.inkmax do
    local nm = i <= h.ink and 'pip_on' or (i <= math.min(F.turn + 1, h.inkmax) and 'pip_off' or 'pip_cap')
    L.sprite(nm, px + (i - 1) * 17, 431)
  end
  px = px + h.inkmax * 17 + 6
  local hb = 104                 -- the health bar gives way when the loss has to stand on its line
  if not res then
    -- what End Turn will cost you, where there is room: by the ink, by the name, or by the health
    local tk = pv.loss > 0 and ('Takes ' .. pv.loss) or 'Safe'
    local tw = L.width(tk, 'r18', pv.loss > 0)
    local o = { bold = pv.loss > 0 }
    if px + tw <= 318 then text(px, 427, tk, 'r18', o)
    elseif nx + tw <= 318 then text(nx, 373, tk, 'r18', o)
    else
      hb = math.min(104, 318 - tw - L.width(ht, 18) - 12 - 125)
      text(125 + hb + 12 + L.width(ht, 18), 400, tk, 'r18', o)
    end
  end
  hatch_bar(125, 403, hb, 13, h.hp / h.max)
  text(125 + hb + 6, 399, ht, 18)
  -- hero power and end turn
  local pok = C.power_ok(F)
  local pn = D.HERO.power.name
  local off = F.hero.power or not pok and not S.psel          -- used, or too dear now
  local un, pcost = U.stage(), C.power_cost(F)
  L.piece('p' .. pn .. (off and 'g' or S.psel and 's' or 'n') .. un .. pcost, 322, 370, 152, 38, function(x)
    L.sprite('seal28', x + 5, 5)
    number_in(x + 19, 19, pcost, 18)
    local ps = L.width(pn, 20) <= 108 and 20 or (L.width(pn, 18) <= 108 and 18 or 16)
    U.fading(x + 38, 7 + (20 - ps) // 2, pn, ps, nil, 2)
    if off then L.gray(x + 4, 4, 144, 30) end
    plaque(x, 0, 152, 38)
    if S.psel then L.invert(x, 0, 152, 38, 'slab', 2) end
  end)
  hit(322, 368, 152, 40, function()
    S.sel, S.vsel = nil, nil
    if D.HERO.power.target == 'none' then C.power(F); S.psel = nil
    elseif S.psel then S.psel = nil
    elseif C.power_ok(F) then S.psel = true end            -- then tap a lane
  end)
  hit(6, 366, 314, 92, function() S.sel = nil end, function() S.view = { kind = 'hero' } end)
  button(322, 409, 152, 47, res and (res.summary and 'Your turn' or 'Next') or 'End Turn', function() local keep = S.sel; S.sel = nil; S.vsel = nil; U.end_turn(keep) end, true, 25)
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
    elseif vdef.target == 'foe' then l2 = hidden and 'Tap a minion. Open a lane to reach the boss.' or 'Tap a foe to use it. Tap the Vial again to put it back.'
    elseif vdef.target == 'empty' then l2 = 'Tap an empty lane to use it.'
    else l2 = 'Tap Use, or tap the Vial again to put it back.'; playbtn = true end
  elseif card then
    l1 = '*' .. D.card_name(card) .. ':* ' .. cdef.text
    erasebtn = C.pumice_ok(F, S.sel)
    local ok, why = C.playable(F, S.sel)
    if not ok then l2 = why
    elseif cdef.target == 'none' then l2 = 'Tap Play, or tap the card again to read it.'; playbtn = true
    elseif cdef.target == 'foe' then
      l2 = hidden and 'Tap a minion. Open a lane to reach the boss.' or 'Tap a foe to play it.'
      if card.key == 'strike' and F.hero.faded > 0 then l2 = '*Faded:* deals 4. Tap a foe to play it.' end
    elseif cdef.target == 'ally' then l2 = 'Tap an ally to play it.'
    else l2 = 'Tap a lane to play it. A full lane is overwritten.' end
  else
    local n = #F.log
    l1 = F.log[n - 1] or ''
    l2 = F.log[n] or 'Tap a card to select it. Hold to read it.'
  end
  line(8, 459, W - 16, 2)
  local maxw = (playbtn or erasebtn) and 368 or 390
  -- tap the message to read the last turn again
  if not card and not vdef and not S.psel then hit(0, 460, 400, 46, function() S.view = { kind = 'lastturn' } end) end
  local h1 = rich(12, 463, l1, 18, maxw, nil, 20, 2)
  if h1 <= 20 then rich(12, 483, l2, 18, maxw, nil, 20, 1) end
  if playbtn then
    button(388, 463, 84, 40, vdef and 'Use' or 'Play', function() U.act(F, nil) end, true, 20)
  elseif erasebtn then
    button(388, 463, 84, 40, 'Erase', function() if C.pumice(F, S.sel) then S.sel = nil end end, false, 20)
  else
    L.sprite('i_deck', 404, 474); text(423, 470, tostring(#F.draw), 18)
    L.sprite('i_discard', 441, 474); text(460, 470, tostring(#F.discard), 18)
  end

  -- the hand, or while the turn resolves, what is happening
  if res then
    draw_undone(F, false)
    draw_res_panel(F)
    return
  end
  for i, c in ipairs(F.hand) do
    local x, y = CARD_POS[i][1], CARD_POS[i][2]
    local issel = S.sel == i
    hand_card(x, y, c, { sel = issel })
    if issel and D.def(c).type == 'ally' then L.ready('ally_' .. c.key) end      -- read now, so that playing it is quick
    local idx = i
    hit(x, y, 112, 140, function()
      S.vsel = nil
      U.light = true
      if S.sel == idx then S.view = { kind = 'card', card = F.hand[idx] }
      else S.sel = idx end
    end, function() U.light = true; S.view = { kind = 'card', card = F.hand[idx] } end)
  end
  if #F.hand == 0 then center(0, W, 620, 'No cards in hand. Tap End Turn.', 20) end
  draw_undone(F, true)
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
  -- solid ink: how clean black areas are and what they leave behind on the next screen (0.5.0)
  L.sprite('big_blot', 130, y); y = y + 226
  y = y + rich(16, y, 'Solid ink. Is the black even, and does a trace of it stay on the next screen?', 18, 448, 'center', 20) + 6
  for _, s in ipairs({ 16, 18, 20, 25 }) do
    text(16, y, s .. ' px: ' .. (s >= 25 and 'Paladin, Guard. Ward 4.' or 'Paladin, Guard. First Word: Ward 4.'), s)
    y = y + L.lh(s) + 4
  end
  y = y + 4
  say(16, y, 'Last paper layer: ' .. L.last_ms .. ' ms, ' .. L.builds .. ' builds, mode ' .. L.mode, 18); y = y + 22
  text(16, y, 'Timer: ' .. (U.no_timer and 'none, taps step the turn' or 'ctx:after') .. '. Steps: '
    .. (U.cfg.manual and 'by tap' or secs(U.cfg.delay)), 18); y = y + 22
  local P = U.perf
  say(16, y, 'Frames ' .. P.frames .. ', last ' .. P.last .. ' ms, slowest ' .. P.worst .. ' ms, over 1 s: ' .. P.slow, 18); y = y + 22
  y = y + rich(16, y, 'Slowest: ' .. (P.what ~= '' and P.what or 'none yet'), 18, 448, nil, 20)
  say(16, y, 'Inputs ' .. U.inputs .. ', last save ' .. U.save_ms .. ' ms, saves written ' .. U.saves .. ', skipped ' .. U.saves_skipped, 18) ; y = y + 22
  say(16, y, 'Redraws asked again ' .. U.V.late .. ', taps held back ' .. U.V.ignored .. ', frames kept ' .. U.V.kept, 18); y = y + 22
  say(16, y, 'Pictures read ' .. L.reads .. ' (' .. L.read_ms .. ' ms), failed ' .. L.read_fail, 18); y = y + 22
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
  button(250, 742, 200, 48, 'Back', function() S.screen = 'settings' end)
end

------------------------------------------------------------------ settings
-- a choice button: the chosen one gets a 4 px frame, an inner rule and bold text
local function choice(x, y, w, h, label, fn, on)
  if on then vec(function(gg) V.rect(gg, x, y, w, h, 4); V.rect(gg, x + 6, y + 6, w - 12, h - 12, 1) end)
  else vec(function(gg) V.rect(gg, x, y, w, h, 1) end) end
  center(x, w, y + (h - L.lh(20)) // 2, label, 20, on)
  hit(x, y, w, h, fn)
end

local function leave_settings()
  S.sure = nil
  S.screen = (S.from == 'run' and S.run) and 'run' or ((S.from == 'combat' and S.fight) and 'combat' or 'title')
end
-- what a reset closes and what it leaves, before anything happens (0.15.1)
local function draw_reset(M)
  center(0, W, 10, 'Reset unlocks', 32)
  L.sprite('rule300', 90, 54)
  local y = 84
  local function part(t, list)
    text(30, y, t, 25, { bold = true }); y = y + 36
    for _, l in ipairs(list) do y = y + rich(30, y, l, 20, 420, nil, 24) + 12 end
    y = y + 16
  end
  part('These close again', { '*Heroes:* all but ' .. D.HEROES.escargot.name .. ' and ' .. D.HEROES.thistle.name .. '.',
    '*Inks:* the Pages of all five go back to 0, and the cards and relics they opened close.', '*Challenges:* all of them, with the seals and colophons they gave.',
    '*The Library:* the cards, foes and relics you have met.' })
  local stay = { 'Your past runs, your wins and your best score, and these settings.' }
  local X = S.run or RU.peek() and RU.saved()
  if X and (X.phase == 'won' or X.phase == 'dead') then X = nil end
  if X then stay[2] = '*The run in progress:* it goes on as it is, but opens no hero and no challenge.' end
  part('These stay', stay)
  rich(30, y, 'It cannot be undone.', 20, 420, nil, 24)
  button(14, 716, 132, 62, 'Reset', function()
    M.start_over(X and X.seed); S.sure, S.pick_hero, S.pick_ch = nil, nil, nil
  end, false, 20)
  button(158, 714, 308, 66, 'Keep everything', function() S.sure = nil end, true)
end
local function draw_settings()
  local M = require('meta')
  if S.sure == 'reset' then draw_reset(M) return end
  center(0, W, 10, 'Settings', 32)
  L.sprite('rule300', 90, 54)
  text(30, 74, 'Combat steps', 25, { bold = true })
  rich(30, 106, 'After End Turn, each character resolves on its own. Choose how the next one comes.', 18, 420, nil, 21)
  local auto = not U.cfg.manual
  choice(30, 156, 200, 48, 'Automatic', function() U.cfg.manual = false; save_settings() end, auto)
  choice(250, 156, 200, 48, 'Tap each step', function() U.cfg.manual = true; save_settings() end, not auto)
  text(30, 218, auto and 'Time on each step' or 'Time on each step, when Automatic', 20, { bold = true })
  for i, ms in ipairs(U.DELAYS) do
    local c, r = (i - 1) % 3, (i - 1) // 3
    local v = ms
    choice(30 + c * 145, 250 + r * 58, 130, 48, string.format('%g', ms / 1000) .. ' s',
      function() U.cfg.delay = v; U.cfg.manual = false; save_settings() end, auto and U.cfg.delay == ms)
  end
  local y = 372
  y = y + rich(30, y, (auto and ('Now each step stays ' .. secs(U.cfg.delay) .. ', then the next one comes.') or 'Now each step waits for a tap.') .. ' A tap always moves on at once.', 18, 420, nil, 21)
  if U.no_timer then rich(30, y, 'This reader gave the game no timer, so steps wait for a tap.', 18, 420, nil, 21) end
  text(30, 452, 'Frame time', 20, { bold = true })
  say(30, 476, 'Shows how long each screen took to draw, bottom left.', 18)
  choice(30, 504, 200, 48, 'Hidden', function() U.cfg.timing = false; save_settings() end, not U.cfg.timing)
  choice(250, 504, 200, 48, 'Shown', function() U.cfg.timing = true; save_settings() end, U.cfg.timing)
  text(30, 568, 'The Library', 20, { bold = true })
  local all, any = M.all_open(), M.any_open()
  rich(30, 592, all and 'Every hero, card, relic and challenge is open.' or (any and 'Heroes, cards and challenges open as you play. You can also open all of them now.' or 'Nothing has been opened yet. It opens as you play, or all at once here.'), 18, 420, nil, 21)
  if not all then button(30, 646, 200, 48, S.sure and 'Tap again' or 'Open everything', function() if S.sure then S.sure = nil; M.open_all() else S.sure = true end end, S.sure, 20) end
  if any then button(250, 646, 200, 48, 'Reset unlocks', function() S.sure = 'reset' end, false, 20) end
  button(14, 726, 150, 54, 'Device Test', function() S.sure = nil; S.screen = 'test' end, false, 20)
  button(178, 726, 288, 54, 'Back', leave_settings, true)
end

------------------------------------------------------------------ gallery: every picture at device size
-- foes and bosses one to a page, then every card, 16 to a page (tap one to read it), then the inks
local GAL = nil
local function gallery()
  if GAL then return GAL end
  GAL = { at = {} }
  local foes, bosses = {}, {}
  for k, f in pairs(D.FOES) do
    local b = big_art(k):sub(5)
    if f.boss or D.BOSS[b] then bosses[b] = D.BOSS[b] and D.BOSS[b].name or f.name
    elseif k ~= 'drip_small' then foes[b] = f.name end
  end
  local function add(t, sub)
    local ks = {}
    for b in pairs(t) do ks[#ks + 1] = b end
    table.sort(ks)
    for _, b in ipairs(ks) do GAL[#GAL + 1] = { kind = 'foe', art = b, name = t[b], sub = sub } end
  end
  GAL.at.foes = 1
  add(foes, 'Foe')
  add(bosses, 'Boss')
  GAL.at.cards = #GAL + 1
  local rank = { gilt = 1, verm = 2, gall = 3, verd = 4, lamp = 5, neu = 6 }
  local ks = {}
  for k in pairs(D.CARDS) do ks[#ks + 1] = k end
  table.sort(ks, function(a, b)
    local x, y = D.CARDS[a], D.CARDS[b]
    if x.ink ~= y.ink then return rank[x.ink] < rank[y.ink] end
    if x.name ~= y.name then return x.name < y.name end
    return a < b
  end)
  for i = 1, #ks, 16 do GAL[#GAL + 1] = { kind = 'cards', name = 'Cards', keys = { table.unpack(ks, i, math.min(i + 15, #ks)) } } end
  GAL[#GAL + 1] = { kind = 'icons', name = 'The five inks' }
  return GAL
end

local function draw_gallery()
  local G = gallery()
  S.gpage = math.max(1, math.min(S.gpage or 1, #G))
  local e = G[S.gpage]
  if S.gcard then
    draw_card_view(D.CARDS[S.gcard], 'Tap to close', card_notes(S.gcard))
    hit(0, 0, W, H, function() S.gcard = nil end)
    return
  end
  if e.kind == 'foe' then
    center(0, W, 10, e.name, 25)
    center(0, W, 42, e.sub, 18)
    local w, h = L.sprite_size('big_' .. e.art)
    L.sprite('big_' .. e.art, (W - w) // 2, 76)
    local y = 76 + h + 14
    center(0, W, y, 'In a lane, true size', 18)
    local x = 240
    local lanes = e.art == 'wyvern_twins' and { 'wyvern_left', 'wyvern_right' } or (e.art == 'leviathan' and { 'leviathan_wide' } or { e.art })
    for _, k in ipairs(lanes) do
      local lw = L.sprite_size('lane_' .. k)
      L.sprite('lane_' .. k, #lanes == 2 and (k == lanes[1] and 134 or 250) or x - lw // 2, y + 26)
    end
  elseif e.kind == 'cards' then
    for i, k in ipairs(e.keys) do
      local x, y = 4 + (i - 1) % 4 * 120, 14 + (i - 1) // 4 * 162
      hand_card(x, y, { id = i, key = k }, {})
      hit(x, y, 112, 140, function() S.gcard = k end)
    end
  else
    center(0, W, 10, e.name, 25)
    for i, k in ipairs(D.INKS) do
      local x, ic = (i - 1) * 96, D.INK_ICON[k]
      L.sprite('icon96_' .. ic, x, 90)
      L.sprite('icon36_' .. ic, x + 30, 210)
      L.sprite('icon26_' .. ic, x + 35, 262)
      L.sprite('icon18_' .. ic, x + 39, 304)
      center(x, 96, 340, D.INK_NAME[k], 18)
    end
  end
  center(0, W, 676, 'Page ' .. S.gpage .. ' of ' .. #G, 18)
  if S.gpage > 1 then button(6, 706, 90, 44, 'Prev', function() S.gpage = S.gpage - 1 end) end
  button(102, 706, 90, 44, 'Foes', function() S.gpage = G.at.foes end)
  button(198, 706, 84, 44, 'Back', function() S.screen = 'test' end)
  button(288, 706, 90, 44, 'Cards', function() S.gpage = G.at.cards end)
  if S.gpage < #G then button(384, 706, 90, 44, 'Next', function() S.gpage = S.gpage + 1 end) end
end

------------------------------------------------------------------ frame
-- frame timing (0.3.2): the last frame and the slowest, with what it did, for the Device Test page
U.perf = { last = 0, worst = 0, what = '', frames = 0, slow = 0 }
function U.draw(gg)
  local t0 = clock_ms()
  HITS, VEC, U.whole = {}, {}, false
  PREP = nil
  UW.still(S.fight)
  local reads0, read_ms0, fail0 = L.reads, L.read_ms, L.read_fail
  L.built = false
  L.begin()
  if S.screen == 'title' then draw_title()
  elseif S.screen == 'encounters' then draw_encounters()
  elseif S.screen == 'combat' and S.fight then draw_combat()
  elseif S.screen == 'test' then draw_test()
  elseif S.screen == 'gallery' then draw_gallery()
  elseif S.screen == 'settings' then draw_settings()
  elseif S.screen == 'heroes' then RU.draw_heroes()
  elseif S.screen == 'challenges' then LB.draw_challenges()
  elseif S.screen == 'library' then LB.draw()
  elseif S.screen == 'news' then LB.draw_news(function() S.screen = S.after or 'title' end)
  elseif S.screen == 'run' then if not RU.draw() then draw_combat() end
  else S.screen = 'title'; draw_title() end
  L.flush(gg)
  -- a picture could not be read: draw again shortly, at most three times in a row (from a timer: a redraw
  -- asked for inside on_draw is dropped on the device)
  if L.read_fail > fail0 then
    U.retry = (U.retry or 0) + 1
    if U.retry <= 3 then pcall(function() ctx:after(400, function() pcall(U.refresh) end) end) end
  else U.retry = 0 end
  for _, f in ipairs(VEC) do f(gg) end
  if S.screen == 'combat' or S.screen == 'run' then arm() end
  -- free memory once a frame, and only after building something
  if L.built then L.gc() end
  local P = U.perf
  local dt = clock_ms() - t0
  P.last, P.frames = dt, P.frames + 1
  if dt >= 1000 then P.slow = P.slow + 1 end
  if dt >= P.worst then
    P.worst = dt
    P.what = (S.screen == 'run' and S.run and S.run.phase or S.screen) .. ': layer ' .. (L.built and (L.last_ms .. ' ms') or 'kept') ..
      ', pictures read ' .. (L.reads - reads0) .. ' (' .. (L.read_ms - read_ms0) .. ' ms)'
  end
  if U.cfg.timing then vec(function(g2) pcall(function() g2:text(4, 784, dt .. ' ms', { font = ctx.fonts.small }) end) end); VEC[#VEC](gg) end
  U.whole = true
  return #VEC
end
-- the frame drawn last, once more, when nothing has changed since: no layout, no painting (0.9.2)
function U.again(gg)
  if not U.whole or not L.again(gg) then return false end
  for _, f in ipairs(VEC) do f(gg) end
  return true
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
  if S.screen == 'gallery' then if S.gcard then S.gcard = nil else S.screen = 'test' end return true end
  if S.screen == 'test' then S.screen = 'settings' return true end
  if S.screen == 'library' then return LB.back() end
  if S.screen == 'challenges' then if S.pad then S.pad = nil else S.screen = 'heroes' end return true end
  if S.screen == 'news' then return true end
  if S.screen == 'heroes' then S.screen = 'title' return true end
  if S.screen == 'settings' then if S.sure == 'reset' then S.sure = nil else leave_settings() end return true end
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
local KIT = { U = U, S = S, L = L, V = V, RU = RU, text = text, center = center, rich = rich, button = button, hit = hit, bar = hatch_bar,
  say = say, say_center = say_center, line = line, plaque = plaque, large_card = large_card, number_in = number_in,
  vec = vec, hand_card = hand_card, draw_card_view = draw_card_view, card_notes = card_notes, clock = U.clock, lane_art = lane_art, big_art = big_art }
RU.init(KIT)
LB.init(KIT)
U.RU = RU
return U
