-- What carries over between runs (milestone 4, 1.0): Pages and ink levels, sealed heroes, challenges,
-- and the records of the Library. Kept in storage under 'meta', apart from the run, and written only
-- when it changed. Nothing here makes a hero stronger: it opens more cards, relics, heroes and rules.
local D = require('data')
local Run = require('run')
local Lore = require('lore')
local M = {}

M.LEVELS = { 20, 50, 90, 140, 200 }
-- the challenges: key, name, what it does, the share it adds to the score, and the feat that opens it
M.CH = {
  { 'thick_hides', 'Thick Hides', 'Foes have 15 percent more health.', 10, 'Win a run.' },
  { 'short_candles', 'Short Candles', 'Candles heal 15 percent instead of 30.', 10, 'Rest at 6 Candles in one run.' },
  { 'dry_well', 'Dry Well', 'The first turn of each fight gives 1 ink less.', 10, 'Win a fight by its second turn.' },
  { 'lean_pickings', 'Lean Pickings', 'Card rewards show 1 card fewer.', 15, 'Win a run with 20 cards or fewer.' },
  { 'heavy_tome', 'Heavy Tome', 'Start with a Regret in your deck.', 10, 'Remove 3 cards in one run.' },
  { 'fierce_margins', 'Fierce Margins', 'Elites gain Gilded 2, Barbed 3 or more health.', 15, 'Defeat 6 elites in one run.' },
  { 'hard_bargains', 'Hard Bargains', "The Pedlar's prices are 25 percent higher.", 10, 'Hold 300 leaf at once.' },
  { 'wounded_start', 'Wounded Start', 'Start at 75 percent of your health.', 10, 'Win a fight with less than 10 health.' },
  { 'faint_intents', 'Faint Intents', 'Foes hide their numbers on the first turn of each fight.', 15, 'Win a run with the Cracked Lens.' },
  { 'second_author', 'The Second Author', 'The last fight goes on for longer than you would like.', 25, 'Win a run with 5 challenges on.' },
}
M.CHD = {}
for _, c in ipairs(M.CH) do M.CHD[c[1]] = c end
M.HERO_FEAT = { cinnabar = 'Defeat a Volume I boss.', gloss = 'Play 4 spells in one turn.', scraper = 'Reach Volume III.' }

local T = nil              -- the records
local dirty = false
M.news = {}                -- things opened and not yet told: { kind = 'hero' | 'ch' | 'level', key, n }

local function fresh()
  return { v = 1, pages = { gilt = 0, verd = 0, verm = 0, gall = 0, lamp = 0 }, heroes = { escargot = true, thistle = true },
           ch = {}, seals = {}, wins = {}, runs = 0, best = 0, colo = {}, cards = {}, foes = {}, relics = {}, hist = {} }
end

function M.save()
  if not dirty or not T then return end
  local ok, s = pcall(function() return require('ser').encode(T) end)
  if ok and s then pcall(function() ctx.storage:write('meta', s) end); dirty = false end
end

function M.get()
  if T then return T end
  local ok, s = pcall(function() return ctx.storage:read('meta') end)
  if ok and type(s) == 'string' and s ~= '' then
    local ok2, t = pcall(function() return require('ser').decode(s) end)
    if ok2 and type(t) == 'table' and t.pages then T = t end
  end
  if not T then
    T = fresh()
    dirty = true
    -- the first start of 1.0: a run saved by an older version keeps its hero and what it has reached
    local X = require('runui').saved()
    if X then
      T.heroes[X.hero or 'escargot'] = true
      if (X.volume or 1) >= 2 then T.heroes.cinnabar = true end
      if (X.volume or 1) >= 3 then T.heroes.scraper = true end
      for _, c in ipairs(X.deck or {}) do T.cards[c.key] = true end
      for _, k in ipairs(X.relics or {}) do T.relics[k] = true end
      for _, k in ipairs(X.slain or {}) do T.foes[D.FOES[k] and D.FOES[k].base or k] = true end
    end
  end
  return M.fill()
end
-- records from an older version get what they lack
function M.fill()
  for k, v in pairs(fresh()) do if T[k] == nil then T[k] = v end end
  return T
end
-- for the tests, and after the storage was changed under us
function M.reset(t) T = t; dirty = t ~= nil; M.news = {}; if t then M.fill() end end

------------------------------------------------------------------ what is open
function M.level(ink)
  local p, n = M.get().pages[ink] or 0, 0
  for i, need in ipairs(M.LEVELS) do if p >= need then n = i end end
  return n
end
function M.levels()
  local out = {}
  for _, ink in ipairs(D.INKS) do out[ink] = M.level(ink) end
  return out
end
function M.hero_open(k) return M.get().heroes[k] == true end
function M.ch_open(k) return M.get().ch[k] == true end
function M.any_ch() return next(M.get().ch) ~= nil end
function M.bonus(set)
  local n = 0
  for k, on in pairs(set or {}) do if on and M.CHD[k] then n = n + M.CHD[k][4] end end
  return n
end
function M.count(set) local n = 0 for _, on in pairs(set or {}) do if on then n = n + 1 end end return n end

-- the cards and the relic an ink's level opens
function M.opens(ink, lv)
  local cards, relic = {}, nil
  for k, d in pairs(D.CARDS) do if d.lock == lv and d.ink == ink then cards[#cards + 1] = k end end
  table.sort(cards)
  for k, r in pairs(D.RELICS) do if r.lock and r.lock[1] == ink and r.lock[2] == lv then relic = k end end
  return cards, relic
end

function M.see(kind, key)
  local t = M.get()
  local set = kind == 'card' and t.cards or (kind == 'foe' and t.foes or t.relics)
  if set[key] ~= true then set[key] = true; dirty = true end
end
Run.on_see = M.see

-- a run that was under way when the unlocks were reset opens nothing (0.15.1)
local mute = false
local function hush(X) mute = X ~= nil and M.get().skip == X.seed end

-- one hero a run (0.13.0): the first seal to break is the only one; what else the run does for a hero counts again in the next
local function open_hero(k, X)
  if mute then return end
  local t = M.get()
  if not t.heroes[k] and not (X and X.unsealed) then
    if X then X.unsealed = k end
    t.heroes[k] = true; dirty = true; M.news[#M.news + 1] = { kind = 'hero', key = k } end
end
local function open_ch(k)
  if mute then return end
  local t = M.get()
  if not t.ch[k] then t.ch[k] = true; dirty = true; M.news[#M.news + 1] = { kind = 'ch', key = k } end
end

-- the feats a run has done so far; called after each page and each turn, so it only compares numbers
function M.check(X)
  local s = X.stats
  hush(X)
  if (X.volume or 1) >= 2 or (s.bosses or 0) >= 1 then open_hero('cinnabar', X) end
  if (X.volume or 1) >= 3 then open_hero('scraper', X) end
  if (s.top_spells or 0) >= 4 or (X.fight and (X.fight.maxspells or 0) >= 4) then open_hero('gloss', X) end
  if (s.rests or 0) >= 6 then open_ch('short_candles') end
  if s.quick then open_ch('dry_well') end
  if (s.removed or 0) >= 3 then open_ch('heavy_tome') end
  if (s.elites or 0) >= 6 then open_ch('fierce_margins') end
  if (s.top_leaf or 0) >= 300 then open_ch('hard_bargains') end
  if s.narrow then open_ch('wounded_start') end
end

------------------------------------------------------------------ the end of a run
-- counts the run once: Pages for its inks (one in Volume I, then two), records, seals. X.result holds what the last page shows.
function M.finish(X)
  if X.result then return X.result end
  local t = M.get()
  M.check(X)
  local won = X.phase == 'won'
  local bonus = M.bonus(X.ch)
  local rows, total = Run.score(X, bonus)
  local res = { rows = rows, total = total, pages = Run.pages(X), inks = {}, seals = {}, best = total > (t.best or 0) and total > 0 }
  X.result = res
  dirty = true
  t.runs = t.runs + 1
  if res.best then t.best = total end
  for _, ik in ipairs({ D.HEROES[X.hero].ink, X.second or nil }) do
    local before = M.level(ik)
    t.pages[ik] = (t.pages[ik] or 0) + res.pages
    local after = M.level(ik)
    res.inks[#res.inks + 1] = { ink = ik, had = t.pages[ik] - res.pages, now = t.pages[ik], from = before, to = after }
    for lv = before + 1, after do M.news[#M.news + 1] = { kind = 'level', key = ik, n = lv } end
  end
  if won then
    t.wins[X.hero] = (t.wins[X.hero] or 0) + 1
    local on = M.count(X.ch)
    local set = t.seals[X.hero] or {}
    for _, c in ipairs(M.CH) do
      if X.ch and X.ch[c[1]] then
        if not set[c[1]] then res.seals[#res.seals + 1] = c[1] end
        set[c[1]] = true
      end
    end
    t.seals[X.hero] = set
    if on > 0 and (t.colo[X.hero] or 0) < #Lore.COLOPHON[X.hero] then
      t.colo[X.hero] = (t.colo[X.hero] or 0) + 1
      res.colophon = Lore.COLOPHON[X.hero][t.colo[X.hero]]
    end
    open_ch('thick_hides')
    if #X.deck <= 20 then open_ch('lean_pickings') end
    if Run.owned(X, 'cracked_lens') then open_ch('faint_intents') end
    if on >= 5 then open_ch('second_author') end
  end
  table.insert(t.hist, 1, { hero = X.hero, second = X.second or nil, vol = X.volume or 1, floor = X.floor or 0, won = won, quit = X.quit or false,
                            score = total, ch = M.count(X.ch), seed = X.seed })
  while #t.hist > 20 do t.hist[#t.hist] = nil end
  if mute then t.skip = nil end
  M.save()
  return res
end

-- Settings: open everything at once (cards, relics, heroes and challenges)
function M.open_all()
  local t = M.get()
  for _, k in ipairs(D.HERO_ORDER) do t.heroes[k] = true end
  for _, c in ipairs(M.CH) do t.ch[c[1]] = true end
  for _, ink in ipairs(D.INKS) do t.pages[ink] = math.max(t.pages[ink] or 0, M.LEVELS[#M.LEVELS]) end
  dirty = true
  M.news = {}
  M.save()
end
-- Settings: what play has opened closes again, as on the first day (0.15.1). Past runs, wins and the best score stay. seed: the run
-- under way, which opens nothing from here on
function M.start_over(seed)
  local t, n = M.get(), fresh()
  n.runs, n.best, n.wins, n.hist, n.skip = t.runs, t.best, t.wins, t.hist, seed
  T, dirty, M.news = n, true, {}
  M.save()
end
function M.any_open()
  local t = M.get()
  for _, k in ipairs(D.HERO_ORDER) do if t.heroes[k] and not fresh().heroes[k] then return true end end
  for _, k in ipairs(D.INKS) do if (t.pages[k] or 0) > 0 then return true end end
  for _, k in ipairs({ 'ch', 'seals', 'colo', 'cards', 'foes', 'relics' }) do if next(t[k]) ~= nil then return true end end
  return false
end
function M.all_open()
  for _, k in ipairs(D.HERO_ORDER) do if not M.hero_open(k) then return false end end
  for _, c in ipairs(M.CH) do if not M.ch_open(c[1]) then return false end end
  for _, ink in ipairs(D.INKS) do if M.level(ink) < #M.LEVELS then return false end end
  return true
end

return M
