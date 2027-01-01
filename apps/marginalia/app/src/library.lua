-- The Library (1.0): heroes with their seals and Colophons, the inks and what their Pages open, every
-- card, foe and relic met, and the last 20 runs. Also the page of challenges before a run and the
-- pages that tell of something newly opened. ui.lua passes its drawing helpers in K (LB.init).
local D = require('data')
local C = require('combat')
local M = require('meta')
local Lore = require('lore')
local LB = {}
local K, S, L, V
local W = 480
local function U_light() K.U.light = true end            -- reading the Library changes nothing in a run

function LB.init(k) K = k; S = k.S; L = k.L; V = k.V end

local function title(t, sub)
  K.center(0, W, 10, t, 32)
  L.sprite('rule300', 90, 54)
  if sub then K.say_center(0, W, 71, sub, 18) end
end

-- Prev, Back, Next along the foot of a page
local function turner(page, pages, set, back, label)
  if page > 1 then K.button(20, 730, 130, 54, 'Prev', function() U_light(); set(page - 1) end, false, 20) end
  K.button(165, 730, 150, 54, label or 'Back', function() U_light(); back() end, true, 20)
  if page < pages then K.button(330, 730, 130, 54, 'Next', function() U_light(); set(page + 1) end, false, 20) end
end


local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end

------------------------------------------------------------------ the lists the Library shows
local CARDS, FOES, RELICS = nil, nil, nil
-- pages of cards: each ink on two pages (16 to a page), then the neutral cards and curses
local function card_pages()
  if CARDS then return CARDS end
  CARDS = { first = {} }
  for _, ik in ipairs({ 'gilt', 'verm', 'gall', 'verd', 'lamp', 'neu' }) do
    local ks = {}
    for k, d in pairs(D.CARDS) do if d.ink == ik or (ik == 'neu' and not D.INK_NAME[d.ink]) then ks[#ks + 1] = k end end
    table.sort(ks, function(a, b)
      local x, y = D.CARDS[a], D.CARDS[b]
      local cx, cy = x.type == 'curse' and 1 or 0, y.type == 'curse' and 1 or 0
      if cx ~= cy then return cx < cy end
      if x.name ~= y.name then return x.name < y.name end
      return a < b
    end)
    CARDS.first[ik] = #CARDS + 1
    for i = 1, #ks, 16 do CARDS[#CARDS + 1] = { ink = ik, keys = { table.unpack(ks, i, math.min(i + 15, #ks)) } } end
  end
  return CARDS
end
-- foes in the order a run meets them
local function foe_list()
  if FOES then return FOES end
  FOES = { 'margin_snail', 'pipe_monkey', 'hooded_hare', 'creeping_vine', 'paper_wasp', 'inkling',
    'mitred_fox', 'faithful_goose', 'toll_troll', 'clerk_troll', 'snail_squire', 'hedge_knight', 'green_man',
    'gryphon', 'gryphlet', 'reynard', 'grimbert', 'cutpurse', 'questing_beast', 'belly_hound', 'blemmye', 'sciapod', 'manticore_cub', 'basilisk_chick', 'bonnacon', 'cloister_shade',
    'mad_abbot', 'leucrota', 'bestiarist', 'leviathan', 'coil', 'wyvern_left', 'wyvern_right', 'hatchling', 'drip', 'drip_small', 'ink_hound', 'strikethrough',
    'erratum', 'the_unwritten', 'the_smear', 'corrector', 'index', 'blot', 'unwriter', 'blank', 'editor' }
  return FOES
end
LB.foe_list = foe_list
local function relic_list()
  if RELICS then return RELICS end
  RELICS = {}
  for k in pairs(D.RELICS) do RELICS[#RELICS + 1] = k end
  local rank = { c = 1, u = 2, r = 3, b = 4 }
  table.sort(RELICS, function(a, b)
    local x, y = D.RELICS[a], D.RELICS[b]
    if x.rar ~= y.rar then return rank[x.rar] < rank[y.rar] end
    return x.name < y.name
  end)
  return RELICS
end
local RAR = { c = 'common', u = 'uncommon', r = 'rare', b = 'boss' }

------------------------------------------------------------------ the front page
local function open(page) U_light(); S.lib = { page = page, n = 1 } end
local function draw_front(t)
  title('The Library', t.runs == 0 and 'Nothing is written here yet.' or (t.runs .. (t.runs == 1 and ' run' or ' runs') .. ', best score ' .. t.best))
  local nh, nf = 0, 0
  for _, k in ipairs(D.HERO_ORDER) do if t.heroes[k] then nh = nh + 1 end end
  for _, k in ipairs(foe_list()) do if t.foes[k] then nf = nf + 1 end end
  local nc, all = 0, 0
  for k in pairs(D.CARDS) do all = all + 1; if t.cards[k] then nc = nc + 1 end end
  local lv = 0
  for _, ink in ipairs(D.INKS) do lv = lv + M.level(ink) end
  local rows = {
    { 'Heroes', nh .. ' of 5 open. Seals and Colophons.', 'heroes' },
    { 'Inks', lv .. ' of 25 levels. What Pages have opened.', 'inks' },
    { 'Cards', nc .. ' of ' .. all .. ' seen, each with its Revised form.', 'cards' },
    { 'Bestiary', nf .. ' of ' .. #foe_list() .. ' met.', 'foes' },
    { 'Relics', count(t.relics) .. ' of ' .. #relic_list() .. ' found.', 'relics' },
    { 'Runs', #t.hist == 0 and 'The last 20 are kept here.' or ('The last ' .. #t.hist .. '.'), 'runs' },
  }
  for i, r in ipairs(rows) do
    local y = 100 + (i - 1) * 100
    K.vec(function(gg) V.rect(gg, 30, y, 420, 84, 2); V.rect(gg, 35, y + 5, 410, 74, 1) end)
    L.sprite('lib_' .. r[3], 48, y + 14)
    K.text(118, y + 14, r[1], 25, { bold = true })
    K.say(118, y + 46, r[2], 18)
    K.hit(30, y, 420, 84, function() open(r[3]) end)
  end
  K.button(165, 730, 150, 54, 'Back', function() U_light(); S.lib = nil; S.screen = 'title' end, true, 20)
  -- the first page of cards is the dearest one to open: begin it now
  local ahead = {}
  for i, k in ipairs(card_pages()[1].keys) do if t.cards[k] then ahead[#ahead + 1] = { id = i, key = k } end end
  K.U.prepare(ahead)
end

------------------------------------------------------------------ heroes, seals, Colophon
local function draw_heroes(t, lb)
  local k = D.HERO_ORDER[lb.n]
  local h = D.HEROES[k]
  local set = function(n) S.lib.n = n end
  if lb.colo then
    title(h.name, 'Colophon')
    local n = t.colo[k] or 0
    local y = 120
    if n == 0 then K.rich(50, y, 'A Colophon is what a scribe writes at the very end of a book, when the work is done and nobody is checking. A win with a challenge on adds a line to this one.', 20, 380, 'center', 26)
    else for i = 1, n do y = y + K.rich(50, y, Lore.COLOPHON[k][i], 20, 380, 'center', 26) + 20 end end
    K.button(165, 730, 150, 54, 'Back', function() U_light(); lb.colo = nil end, true, 20)
    return
  end
  if not t.heroes[k] then
    title('A sealed page', nil)
    L.sprite('sealed_' .. k, 142, 80)
    K.rich(50, 380, Lore.SEALED[k], 20, 380, 'center', 26)
    K.rich(50, 460, '*To break the seal:* ' .. M.HERO_FEAT[k], 20, 380, 'center', 26)
    turner(lb.n, 5, set, function() S.lib = {} end)
    return
  end
  K.text(16, 10, h.name, 32)
  L.sprite(k .. '_196', 16, 54)
  local x, y = 226, 60
  K.text(x, y, h.title, 20); y = y + 30
  L.sprite('icon26_' .. D.INK_ICON[h.ink], x, y); K.text(x + 32, y + 3, D.INK_NAME[h.ink], 20); y = y + 40
  local wins = t.wins[k] or 0
  K.text(x, y, wins == 0 and 'Not yet a win.' or (wins .. (wins == 1 and ' win' or ' wins')), 20, { bold = wins > 0 }); y = y + 34
  y = y + K.rich(x, y, '*' .. h.power.name .. ':* ' .. h.power.text, 18, 240, nil, 21) + 8
  K.rich(x, y, '*' .. h.trait.name .. ':* ' .. h.trait.text, 18, 240, nil, 21)
  -- the seals: one for each challenge that was on in a win
  K.text(16, 338, 'Seals', 20, { bold = true })
  local got = t.seals[k] or {}
  K.text(464 - L.width(count(got) .. ' of 10', 18), 340, count(got) .. ' of 10', 18)
  for i, c in ipairs(M.CH) do
    local cx, cy = 16 + (i - 1) % 5 * 90, 366 + (i - 1) // 5 * 128
    if got[c[1]] then L.sprite('seal_' .. c[1], cx + 13, cy)
    else K.vec(function(gg) gg:circle(cx + 45, cy + 32, 28, { line_width = 1 }) end) end
    K.rich(cx + 2, cy + 68, c[2], 16, 86, 'center', 18)
  end
  local n = t.colo[k] or 0
  K.vec(function(gg) V.rect(gg, 16, 628, 448, 84, 1) end)
  K.text(30, 636, 'Colophon', 18, { bold = true })
  K.rich(30, 660, n > 0 and Lore.COLOPHON[k][n] or 'Win with a challenge on to add a line.', 18, 420, nil, 21, 2)
  K.hit(16, 628, 448, 84, function() U_light(); lb.colo = true end)
  turner(lb.n, 5, set, function() S.lib = {} end)
end

------------------------------------------------------------------ inks and their levels
local function list_names(ink, lv)
  local cards, relic = M.opens(ink, lv)
  local n = {}
  for _, k in ipairs(cards) do n[#n + 1] = D.CARDS[k].name end
  return table.concat(n, ', '), relic and D.RELICS[relic].name or ''
end

local function draw_inks(t, lb)
  if lb.ink then
    local ink = lb.ink
    local lv, p = M.level(ink), t.pages[ink] or 0
    title(D.INK_NAME[ink], p .. ' Pages')
    L.sprite('icon96_' .. D.INK_ICON[ink], 192, 92)
    local y = 200
    for i, need in ipairs(M.LEVELS) do
      local on = lv >= i
      local yy = y
      K.vec(function(gg) V.rect(gg, 24, yy, 432, 92, on and 3 or 1) end)
      K.text(40, y + 10, 'Level ' .. i, 20, { bold = true })
      K.text(440 - L.width(need .. ' Pages', 18), y + 12, need .. ' Pages', 18)
      local cards, relic = list_names(ink, i)
      K.say(40, y + 38, on and cards or 'Two cards of this ink', 18)
      K.say(40, y + 62, on and ('Relic: ' .. relic) or 'and a relic', 18)
      y = y + 100
    end
    K.button(165, 730, 150, 54, 'Back', function() U_light(); lb.ink = nil end, true, 20)
    return
  end
  title('Inks', 'A run earns Pages for each ink you carry.')
  for i, ink in ipairs(D.INKS) do
    local y = 100 + (i - 1) * 118
    local lv, p = M.level(ink), t.pages[ink] or 0
    L.sprite('icon36_' .. D.INK_ICON[ink], 30, y + 10)
    K.text(80, y + 8, D.INK_NAME[ink], 25, { bold = true })
    K.text(450 - L.width('Level ' .. lv .. ' of 5', 18), y + 14, 'Level ' .. lv .. ' of 5', 18)
    local from, to = M.LEVELS[lv] or 0, M.LEVELS[lv + 1]
    K.bar(80, y + 44, 370, 18, to and (p - from) / (to - from) or 1)
    K.say(80, y + 70, to and (p .. ' Pages. Level ' .. (lv + 1) .. ' at ' .. to .. ': 2 cards, 1 relic.') or (p .. ' Pages. All of its cards are open.'), 18)
    K.vec(function(gg) V.line(gg, 30, y + 104, 450, y + 104, 1) end)
    local ik = ink
    K.hit(20, y, 440, 104, function() U_light(); lb.ink = ik end)
  end
  K.say_center(0, W, 696, 'Tap an ink to see its levels.', 18)
  K.button(165, 730, 150, 54, 'Back', function() U_light(); S.lib = {} end, true, 20)
end

------------------------------------------------------------------ every card
local function draw_cards(t, lb)
  local P = card_pages()
  if lb.card then
    local c = { key = lb.card, up = lb.up }
    local can = D.CARDS[lb.card].up ~= nil
    K.draw_card_view(D.def(c), D.card_name(c) .. (can and not lb.up and ' · tap for its Revised form' or ' · tap to close'), K.card_notes(lb.card), nil, D.card_name(c))
    K.hit(0, 0, W, 800, function() U_light(); if can and not lb.up then lb.up = true else lb.card, lb.up = nil, nil end end)
    return
  end
  local e = P[lb.n]
  -- the inks along the top jump to their first page
  local x = 20
  for _, ink in ipairs({ 'gilt', 'verm', 'gall', 'verd', 'lamp', 'neu' }) do
    local on, xx, ik = e.ink == ink, x, ink
    if D.INK_ICON[ink] then L.sprite('icon36_' .. D.INK_ICON[ink], x + 17, 8) else K.vec(function(gg) gg:polygon({ xx + 35, 12, xx + 49, 26, xx + 35, 40, xx + 21, 26 }, { line_width = 2 }) end) end
    if on then K.vec(function(gg) V.rect(gg, xx + 4, 48, 62, 4, 2) end) end
    K.hit(x, 0, 72, 54, function() U_light(); lb.n = P.first[ik] end)
    x = x + 74
  end
  for i, k in ipairs(e.keys) do
    local cx, cy = 4 + (i - 1) % 4 * 120, 62 + (i - 1) // 4 * 154
    if t.cards[k] then
      K.hand_card(cx, cy, { id = i, key = k }, {})
      K.hit(cx, cy, 112, 146, function() U_light(); lb.card = k end, function() U_light(); lb.card = k end)
    else
      -- not met yet: an empty leaf, marked when an ink level still has to open it
      K.vec(function(gg) V.rect(gg, cx + 2, cy + 2, 108, 136, 1) end)
      local d = D.CARDS[k]
      if d.lock and M.level(d.ink) < d.lock then K.center(cx, 112, cy + 48, 'Level ' .. d.lock, 18); K.center(cx, 112, cy + 72, 'opens it', 16)
      else K.center(cx, 112, cy + 56, 'Not met', 18) end
    end
  end
  local nx = P[lb.n + 1]
  if nx then
    local ahead = {}
    for i, k in ipairs(nx.keys) do if t.cards[k] then ahead[#ahead + 1] = { id = i, key = k } end end
    K.U.prepare(ahead)
  end
  K.center(0, W, 690, D.INK_NAME[e.ink] .. ', page ' .. lb.n .. ' of ' .. #P, 18)
  turner(lb.n, #P, function(n) lb.n = n end, function() S.lib = {} end)
end

------------------------------------------------------------------ the Bestiary
local function foe_moves(f)
  local out, seen = {}, {}
  for _, e in ipairs(f.pattern) do
    local _, _, desc = C.intent({ intent = e, atk = f.atk or 0, gilded = 0 }, nil)
    if not seen[desc] then seen[desc] = true; out[#out + 1] = desc end
  end
  return table.concat(out, '. ') .. '.'
end

local function draw_foes(t, lb)
  local F = foe_list()
  if lb.foe then
    local k = lb.foe
    local f = D.FOES[k]
    K.center(0, W, 10, f.name, 25)
    K.say_center(0, W, 42, (f.boss and 'Boss' or (f.elite and 'Elite' or 'Foe')) .. ', ' .. f.hp .. ' health', 18)
    local art = K.big_art(k)
    local w, h = L.sprite_size(art)
    L.sprite(art, (W - w) // 2, 72)
    local y = 72 + math.max(h, 120) + 16
    y = y + K.rich(40, y, Lore.FOE[k] or '', 20, 400, 'center', 26) + 14
    L.sprite('rule300', 90, y); y = y + 20
    K.rich(30, y, '*It does:* ' .. foe_moves(f), 18, 420, nil, 21)
    K.button(165, 730, 150, 54, 'Back', function() U_light(); lb.foe = nil end, true, 20)
    return
  end
  title('Bestiary')
  local per = 16
  local pages = (#F + per - 1) // per
  for i = (lb.n - 1) * per + 1, math.min(#F, lb.n * per) do
    local j = i - (lb.n - 1) * per - 1
    local x, y = 4 + (j % 4) * 120, 76 + (j // 4) * 156
    local k = F[i]
    K.vec(function(gg) V.rect(gg, x, y, 112, 146, 1) end)
    if t.foes[k] then
      local art = k == 'leviathan' and 'lane_leviathan' or K.lane_art(k)      -- the wide Leviathan does not fit a frame
      local w, h = L.sprite_size(art)
      L.sprite(art, x + (112 - w) // 2, y + 6 + (96 - h) // 2)
      K.rich(x + 3, y + 106, D.FOES[k].short or D.FOES[k].name, 16, 106, 'center', 18, 2)
      K.hit(x, y, 112, 146, function() U_light(); lb.foe = k end)
    else K.center(x, 112, y + 60, 'Not met', 18) end
  end
  K.center(0, W, 702, 'Page ' .. lb.n .. ' of ' .. pages, 18)
  turner(lb.n, pages, function(n) lb.n = n end, function() S.lib = {} end)
end

------------------------------------------------------------------ relics
local function draw_relics(t, lb)
  local R = relic_list()
  title('Relics')
  local per = 8
  local pages = (#R + per - 1) // per
  local y = 72
  for i = (lb.n - 1) * per + 1, math.min(#R, lb.n * per) do
    local k = R[i]
    local r = D.RELICS[k]
    if t.relics[k] then
      if L.sprite_size('rl_' .. k) then L.sprite('rl_' .. k, 20, y + 4) end
      K.rich(96, y + 2, '*' .. r.name .. '* (' .. RAR[r.rar] .. '): ' .. r.text, 18, 366, nil, 21, 3)
    else
      local lk = r.lock and M.level(r.lock[1]) < r.lock[2]
      L.sprite('i_lock', 42, y + 22)
      K.say(96, y + 23, lk and ('Sealed: ' .. D.INK_NAME[r.lock[1]] .. ', level ' .. r.lock[2] .. '.') or ('Not found yet (' .. RAR[r.rar] .. ').'), 18)
    end
    y = y + 78
  end
  K.center(0, W, 702, 'Page ' .. lb.n .. ' of ' .. pages, 18)
  turner(lb.n, pages, function(n) lb.n = n end, function() S.lib = {} end)
end

------------------------------------------------------------------ the last 20 runs
local function draw_runs(t, lb)
  title('Runs', #t.hist == 0 and 'No run has ended yet.' or 'Tap a run to play its seed again.')
  local per = 8
  local pages = math.max(1, (#t.hist + per - 1) // per)
  local y = 96
  for i = (lb.n - 1) * per + 1, math.min(#t.hist, lb.n * per) do
    local r = t.hist[i]
    local yy, on = y, lb.sel == i
    K.vec(function(gg) V.rect(gg, 20, yy, 440, 66, on and 3 or 1) end)
    K.text(34, y + 8, D.HEROES[r.hero].name, 20, { bold = true })
    local ix = 40 + L.width(D.HEROES[r.hero].name, 20, true)
    L.sprite('icon18_' .. D.INK_ICON[D.HEROES[r.hero].ink], ix, y + 11)
    if D.INK_ICON[r.second] then L.sprite('icon18_' .. D.INK_ICON[r.second], ix + 22, y + 11) end
    K.text(446 - L.width(tostring(r.score), 20, true), y + 8, tostring(r.score), 20, { bold = true })
    K.say(34, y + 36, (r.won and 'Won' or ((r.quit and 'Left at Volume ' or 'Fell at Volume ') .. D.ROMAN[r.vol] .. ', floor ' .. r.floor)) .. (r.ch > 0 and (', ' .. r.ch .. (r.ch == 1 and ' challenge' or ' challenges')) or ''), 18)
    K.text(446 - L.width('seed ' .. r.seed, 16), y + 38, 'seed ' .. r.seed, 16)
    local ii = i
    K.hit(20, y, 440, 66, function() U_light(); lb.sel = lb.sel ~= ii and ii or nil end)
    y = y + 74
  end
  local r = lb.sel and t.hist[lb.sel]
  if r then
    K.button(20, 730, 190, 54, 'Back', function() U_light(); S.lib = {} end, false, 20)
    if K.RU.peek() then K.rich(224, 734, 'Finish or abandon the run you have first.', 18, 236, nil, 21)
    else K.button(224, 730, 236, 54, 'Play this seed', function() K.RU.new_run(r.hero, nil, r.seed) end, true, 20) end
  else turner(lb.n, pages, function(n) lb.n = n; lb.sel = nil end, function() S.lib = {} end) end
end

function LB.draw()
  local t = M.get()
  S.lib = S.lib or {}
  local lb = S.lib
  local p = lb.page
  if p == 'heroes' then draw_heroes(t, lb)
  elseif p == 'inks' then draw_inks(t, lb)
  elseif p == 'cards' then draw_cards(t, lb)
  elseif p == 'foes' then draw_foes(t, lb)
  elseif p == 'relics' then draw_relics(t, lb)
  elseif p == 'runs' then draw_runs(t, lb)
  else draw_front(t) end
end

-- the back key: out of a card, a foe, an ink or a Colophon first, then to the front page, then out
function LB.back()
  U_light()
  local lb = S.lib or {}
  if lb.card then lb.card, lb.up = nil, nil
  elseif lb.foe then lb.foe = nil
  elseif lb.ink then lb.ink = nil
  elseif lb.colo then lb.colo = nil
  elseif lb.page then S.lib = {}
  else S.lib = nil; S.screen = 'title' end
  return true
end

------------------------------------------------------------------ challenges and the seed, before a run
function LB.draw_challenges()
  local t = M.get()
  S.pick_ch = S.pick_ch or {}
  if S.pad then
    -- a keypad for the seed
    title('Seed', 'The same seed gives the same maps and offers.')
    K.vec(function(gg) V.rect(gg, 90, 110, 300, 60, 2) end)
    K.center(90, 300, 122, S.pad == '' and 'random' or S.pad, 32)
    for i, k in ipairs({ '1', '2', '3', '4', '5', '6', '7', '8', '9', 'Clear', '0', 'Undo' }) do
      local x, y = 90 + (i - 1) % 3 * 104, 200 + (i - 1) // 3 * 90
      K.button(x, y, 92, 78, k, function()
        U_light()
        if k == 'Clear' then S.pad = ''
        elseif k == 'Undo' then S.pad = S.pad:sub(1, -2)
        elseif #S.pad < 8 then S.pad = (S.pad == '0' and '' or S.pad) .. k; if tonumber(S.pad) > 16777213 then S.pad = '16777213' end end
      end, false, #k > 1 and 20 or 32)
    end
    K.button(90, 730, 300, 54, 'Done', function() U_light(); S.pick_seed = tonumber(S.pad); if S.pick_seed == 0 then S.pick_seed = nil end; S.pad = nil end, true)
    return
  end
  title('Challenges', 'Each one adds to the score, and a win leaves its seal.')
  local y = 94
  for _, c in ipairs(M.CH) do
    local key, is, on = c[1], t.ch[c[1]], S.pick_ch[c[1]]
    local yy = y
    K.vec(function(gg)
      V.rect(gg, 14, yy, 452, 52, on and 3 or 1)
      if is then V.rect(gg, 24, yy + 15, 22, 22, 2) end
      if on then V.line(gg, 28, yy + 26, 34, yy + 33, 3); V.line(gg, 34, yy + 33, 43, yy + 19, 3) end
    end)
    if is then
      K.text(58, y + 5, c[2], 20, { bold = true })
      K.text(456 - L.width('+' .. c[4] .. '%', 20), y + 5, '+' .. c[4] .. '%', 20)
      K.say(58, y + 29, c[3], L.width(c[3], 18) <= 400 and 18 or 16)
      K.hit(14, y, 452, 52, function() U_light(); S.pick_ch[key] = (not S.pick_ch[key]) or nil end)
    else
      L.sprite('i_lock', 26, y + 17)
      K.text(58, y + 5, c[2], 20)
      K.say(58, y + 29, 'To open: ' .. c[5], 18)
    end
    y = y + 57
  end
  K.vec(function(gg) V.rect(gg, 14, 672, 452, 44, 1) end)
  K.text(28, 684, 'Seed: ' .. (S.pick_seed and tostring(S.pick_seed) or 'random'), 20)
  K.text(456 - L.width('Tap to change', 18), 685, 'Tap to change', 18)
  K.hit(14, 672, 452, 44, function() U_light(); S.pad = S.pick_seed and tostring(S.pick_seed) or '' end)
  local b = M.bonus(S.pick_ch)
  K.button(90, 730, 300, 54, b > 0 and ('Done, score +' .. b .. '%') or 'Done', function() U_light(); S.screen = 'heroes' end, true)
end

------------------------------------------------------------------ something new is open
function LB.draw_news(after)
  local n = M.news[1]
  if not n then after() return end
  local function go() table.remove(M.news, 1); if #M.news == 0 then after() end end
  local label = 'Continue'
  if n.kind == 'hero' then
    title('A seal is broken')
    L.sprite(n.key .. '_196', 142, 76)
    local h = D.HEROES[n.key]
    K.center(0, W, 370, h.name, 32)
    K.center(0, W, 410, h.title, 20)
    K.rich(50, 452, Lore.UNSEALED[n.key], 20, 380, 'center', 26)
    K.rich(50, 560, 'Open to you from your next run on.', 18, 380, 'center', 21)
  elseif n.kind == 'ch' then
    local c = M.CHD[n.key]
    title('A new challenge')
    L.sprite('seal_' .. n.key, 208, 130)
    K.center(0, W, 220, c[2], 32)
    K.rich(50, 276, c[3], 20, 380, 'center', 26)
    K.rich(50, 366, 'It adds ' .. c[4] .. ' percent to the score. Switch it on where you choose your hero.', 18, 380, 'center', 21)
  else
    local cards, relic = M.opens(n.key, n.n)
    title(D.INK_NAME[n.key] .. ', level ' .. n.n, 'New pages have been bound in.')
    L.sprite('icon96_' .. D.INK_ICON[n.key], 192, 100)
    for i, k in ipairs(cards) do
      local x = 240 - #cards * 70 + (i - 1) * 140 + 14
      K.hand_card(x, 220, { id = i, key = k }, {})
    end
    local y = 380
    for _, k in ipairs(cards) do y = y + K.rich(40, y, '*' .. D.CARDS[k].name .. ':* ' .. D.CARDS[k].text, 18, 400, nil, 21) + 10 end
    if relic then K.rich(40, y + 6, '*' .. D.RELICS[relic].name .. '* (relic): ' .. D.RELICS[relic].text, 18, 400, nil, 21) end
    K.say_center(0, W, 690, 'They can turn up in any run from now on.', 18)
  end
  K.button(90, 730, 300, 54, label, go, true)
end

return LB
