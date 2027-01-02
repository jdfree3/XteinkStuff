-- A run: the Volume map, the deck, health, leaf, relics and Vials, and what each node does.
-- Everything is plain data in one table (saved with ser.lua after every node and combat turn).
-- Three Volumes (milestone 3): each 8 floors and a boss; the Blot ends Volume III and the run.
local D = require('data')
local R = require('rng')
local C = require('combat')
local Run = {}

-- floors before the boss: 10, 12 and 14 by Volume (0.3.4; saves from before keep their 8)
local COLS = 4
Run.FLOORS_BY_VOL = { 10, 12, 14 }
local function floors(X) return (X.map and X.map.floors) or 8 end
Run.floors = floors

------------------------------------------------------------------ helpers
local function rint(X, lo, hi) return R.int(X.rng, lo, hi) end
local function pick(X, list) return list[rint(X, 1, #list)] end
local function owned(X, relic) for _, r in ipairs(X.relics) do if r == relic then return true end end return false end
Run.owned = owned
local function relic_set(X) local s = {} for _, r in ipairs(X.relics) do s[r] = true end return s end
Run.relic_set = relic_set

function Run.heal(X, n)
  local before = X.hp
  X.hp = math.min(X.max, X.hp + n)
  return X.hp - before
end

-- what the player has met, for the Library: the UI sets Run.on_see(kind, key); nil for the bots
Run.on_see = nil
local function see(kind, key)
  if kind == 'foe' and key and D.FOES[key] then key = D.FOES[key].base or key end
  if Run.on_see and key then Run.on_see(kind, key) end
end

-- challenges on in this run (X.ch), and the ink levels it was started with (X.lv; nil: everything is open)
local function ch(X, k) return X.ch ~= nil and X.ch[k] == true end
local function open(X, d)
  local lk = d.lock
  if not lk or not X.lv then return true end
  if type(lk) == 'table' then return (X.lv[lk[1]] or 0) >= lk[2] end
  return (X.lv[d.ink] or 0) >= lk
end

-- finding leaf: the Monk's Vow turns it all away. Returns what was found.
local function add_leaf(X, n)
  X.leaf = math.max(0, X.leaf + n)
  X.stats.top_leaf = math.max(X.stats.top_leaf or 0, X.leaf)
  return n
end
Run.add_leaf = add_leaf

function Run.max_hp(X, n)
  X.max = math.max(10, X.max + n)
  if n > 0 then X.hp = X.hp + n end
  X.hp = math.min(X.hp, X.max)
end

function Run.add_card(X, key, up)
  see('card', key)
  X.deck[#X.deck + 1] = { key = key, up = up or false }
  X.stats.cards = X.stats.cards + 1
end

------------------------------------------------------------------ the map
-- nodes: id = floor * 10 + col; next = ids on the floor above; t = node type
-- types: S skirmish, E elite, N note, C candle, P pedlar, T reliquary (treasure), B boss
local function crosses(edges, a, b)
  for _, e in ipairs(edges) do
    if (a - e[1]) * (b - e[2]) < 0 then return true end
  end
  return false
end

local function gen_paths(X, FLOORS)
  local nodes, edges = {}, {}
  for f = 1, FLOORS - 1 do edges[f] = {} end
  local starts = { 0, 1, 2, 3 }
  R.shuffle(X.rng, starts)
  for p = 1, 4 do
    local c = (p <= 2) and starts[p] or rint(X, 0, COLS - 1)
    nodes[10 + c] = true
    for f = 1, FLOORS - 1 do
      local opts = { c - 1, c, c + 1 }
      R.shuffle(X.rng, opts)
      local nc = c
      for _, o in ipairs(opts) do
        if o >= 0 and o < COLS and not crosses(edges[f], c, o) then nc = o; break end
      end
      local dup = false
      for _, e in ipairs(edges[f]) do if e[1] == c and e[2] == nc then dup = true end end
      if not dup then edges[f][#edges[f] + 1] = { c, nc } end
      c = nc
      nodes[(f + 1) * 10 + c] = true
    end
  end
  return nodes, edges
end

local function all_paths(map)
  local out = {}
  local function walk(id, acc)
    acc[#acc + 1] = map.nodes[id].t
    local n = map.nodes[id]
    if n.f == map.floors then out[#out + 1] = table.concat(acc)
    else for _, nx in ipairs(n.next) do walk(nx, acc) end end
    acc[#acc] = nil
  end
  for _, id in ipairs(map.order) do if map.nodes[id].f == 1 then walk(id, {}) end end
  return out
end

-- every path avoids two Elites, two Pedlars or two Candles in a row; some path meets no Elite and
-- some path meets two or more
local function valid(map)
  local paths = all_paths(map)
  if #paths > 400 then return false end
  local zero, two = false, false
  for _, p in ipairs(paths) do
    if p:find('EE') or p:find('PP') or p:find('CC') then return false end
    local _, ne = p:gsub('E', '')
    if ne == 0 then zero = true end
    if ne >= 2 then two = true end
  end
  return zero and two
end

function Run.gen_map(X)
  local FLOORS = Run.FLOORS_BY_VOL[X.volume or 1] or 10
  local mid = FLOORS // 2 + 1                    -- the Reliquary: floor 5 of 8, 6 of 10, 7 of 12, 8 of 14
  for _ = 1, 300 do
    local nodes, edges = gen_paths(X, FLOORS)
    local map = { nodes = {}, order = {}, floors = FLOORS }
    for f = 1, FLOORS do
      for c = 0, COLS - 1 do
        local id = f * 10 + c
        if nodes[id] then
          -- y is for the first screen of the map (floor 1 at the bottom); the map scrolls by whole floors
          map.nodes[id] = { id = id, f = f, c = c, next = {}, t = 'S',
                            x = 80 + c * 107 + rint(X, -14, 14), y = 668 - (f - 1) * 68 + rint(X, -7, 7) }
          map.order[#map.order + 1] = id
        end
      end
    end
    for f = 1, FLOORS - 1 do
      for _, e in ipairs(edges[f]) do
        local n = map.nodes[f * 10 + e[1]]
        n.next[#n.next + 1] = (f + 1) * 10 + e[2]
      end
    end
    for _, id in ipairs(map.order) do table.sort(map.nodes[id].next) end
    -- node types: fixed floors first, then notes, the Pedlars, extra Candles, the Elites
    local free = {}
    for _, id in ipairs(map.order) do
      local n = map.nodes[id]
      if n.f == 1 then n.t = 'S'
      elseif n.f == mid then n.t = 'T'
      elseif n.f == FLOORS then n.t = 'C'
      else
        n.t = (rint(X, 1, 100) <= 30) and 'N' or 'S'
        free[#free + 1] = id
      end
    end
    local late = {}
    for _, id in ipairs(free) do if map.nodes[id].f >= 3 then late[#late + 1] = id end end
    local pedlars = FLOORS >= 12 and 2 or 1
    local candles = FLOORS >= 14 and 2 or 1
    local elites = ({ [8] = { 2, 3 }, [10] = { 3, 3 }, [12] = { 3, 4 }, [14] = { 4, 5 } })[FLOORS] or { 3, 4 }
    if #late >= pedlars + candles + elites[2] then
      R.shuffle(X.rng, late)
      for _ = 1, pedlars do map.nodes[table.remove(late, 1)].t = 'P' end
      for _ = 1, candles do
        local k = 1
        while k <= #late and map.nodes[late[k]].f == FLOORS - 1 do k = k + 1 end
        if k <= #late then map.nodes[table.remove(late, k)].t = 'C' end
      end
      local ne = rint(X, elites[1], elites[2])
      for i = 1, math.min(ne, #late) do map.nodes[late[i]].t = 'E' end
      if valid(map) then
        map.boss = { x = 240, y = 92 }
        return map
      end
    end
  end
  error('no valid map')
end

-- the nodes you can go to next
function Run.reachable(X)
  local out = {}
  if X.at == nil then
    for _, id in ipairs(X.map.order) do if X.map.nodes[id].f == 1 then out[id] = true end end
  elseif X.at == 'boss' then
    -- none
  else
    local n = X.map.nodes[X.at]
    if n.f == floors(X) then out.boss = true
    else for _, nx in ipairs(n.next) do out[nx] = true end end
  end
  return out
end

------------------------------------------------------------------ a new run
-- hero: a key of D.HEROES; second: the second ink. A run begins with the hero's ink alone and second is left out (0.11.0);
-- Run.choose_ink adds it after Volume I
-- opts (1.0): ch = the set of challenges, lv = the ink levels that unlock cards and relics
function Run.new(seed, hero, second, opts)
  D.set_hero(hero or 'escargot', second or false)
  local X = { v = 3, seed = seed, rng = R.new(seed), hp = D.HERO.hp, max = D.HERO.hp, leaf = 60,
              hero = D.HERO.key, second = D.SECOND,
              deck = {}, relics = {}, vials = {}, volume = 1, floor = 0, at = nil, phase = 'map',
              removals = 0, rare_bonus = 0, vial_chance = 40, last_enc = 0, last_elite = 0, seen = {},
              stats = { fights = 0, elites = 0, turns = 0, cards = 0 }, slain = {} }
  for _, k in ipairs(D.starter(D.HERO.ink, D.SECOND)) do X.deck[#X.deck + 1] = { key = k, up = false } end
  if opts then X.ch, X.lv = opts.ch, opts.lv end
  if ch(X, 'heavy_tome') then X.deck[#X.deck + 1] = { key = 'regret', up = false } end
  if ch(X, 'wounded_start') then X.hp = X.hp * 3 // 4 end
  for _, c in ipairs(X.deck) do see('card', c.key) end
  X.map = Run.gen_map(X)
  X.boss = pick(X, D.BOSSES[1])
  return X
end

-- after the boss of Volume I: two of the other four inks, always the same two for a run
function Run.ink_offer(X)
  local others = {}
  for _, ink in ipairs(D.INKS) do if ink ~= D.HERO.ink then others[#others + 1] = ink end end
  R.shuffle(R.new(X.seed * 31 + 7), others)
  return { others[1], others[2] }
end
-- the second ink joins the run: its starter ally goes into the deck, its cards into rewards and shops
function Run.choose_ink(X, ink)
  if X.second then return false end
  X.second = ink
  D.set_hero(X.hero, ink)
  local k = D.STARTER_ALLY[ink]
  X.deck[#X.deck + 1] = { key = k, up = false }
  see('card', k)
  return true
end

Run.TURN_HEAL = 75
-- the next Volume: a new map and boss; the hero heals 75 percent of the health they are missing
function Run.next_volume(X)
  X.volume = X.volume + 1
  local h = Run.heal(X, (X.max - X.hp) * Run.TURN_HEAL // 100)
  X.map = Run.gen_map(X)
  X.boss = pick(X, D.BOSSES[X.volume])
  X.at, X.floor, X.path, X.phase = nil, 0, {}, 'map'
  X.last_enc, X.last_elite = 0, 0
  X.reward, X.event = nil, nil
  return h
end

------------------------------------------------------------------ fights
local function fight(X, foes, kind, name, deck)
  X.stats.fights = X.stats.fights + 1
  X.fight = C.new({ deck = deck or X.deck, foes = foes, seed = R.next(X.rng), hero = { hp = X.hp, max = X.max }, hero_key = X.hero,
                    relics = relic_set(X), vials = X.vials, kind = kind, name = name, slain = X.slain, ch = X.ch })
  for l = 1, 5 do if X.fight.foes[l] then see('foe', X.fight.foes[l].key) end end
  X.phase = 'combat'
end

local function skirmish(X, f)
  local list = {}
  for i, e in ipairs(D.ENCOUNTERS) do
    if e.vol == (X.volume or 1) and (f <= 2 and e.tier == 'easy' or f > 2 and e.tier == 'normal') and i ~= X.last_enc then list[#list + 1] = i end
  end
  local i = pick(X, list)
  X.last_enc = i
  fight(X, D.ENCOUNTERS[i].foes, 'skirmish', D.ENCOUNTERS[i].name)
end

------------------------------------------------------------------ cards for rewards and shops
local function card_pool(X, rar, ink)
  local out = {}
  for _, k in ipairs(D.POOL) do
    local d = D.CARDS[k]
    if d.rar == rar and (ink == nil or d.ink == ink) and (d.ink == D.HERO.ink or d.ink == D.SECOND or d.ink == 'neu') and open(X, d) then
      out[#out + 1] = k
    end
  end
  return out
end
Run.card_pool = card_pool

local function roll_rarity(X, odds)
  local r = rint(X, 1, 100)
  local rare = odds[3] + X.rare_bonus
  if r <= rare then return 'r' end
  if r <= rare + odds[2] then return 'u' end
  return 'c'
end

-- the ink of one reward card: about 60 percent the hero's ink, 30 the second ink, 10 neutral. With one ink: 75 and 25
local function roll_ink(X)
  local r = rint(X, 1, 100)
  if not D.SECOND then return r <= 75 and D.HERO.ink or 'neu' end
  if r <= 60 then return D.HERO.ink elseif r <= 90 then return D.SECOND else return 'neu' end
end

local function card_offer(X, kind, n)
  local odds = D.ODDS[kind] or D.ODDS.skirmish
  local out, got_rare = {}, false
  for i = 1, n do
    local key
    for _try = 1, 20 do
      local rar = roll_rarity(X, odds)
      -- every reward has a card of the hero's ink, and one of the second ink once it is chosen (0.11.0)
      local ink = i == 1 and D.HERO.ink or i == 2 and D.SECOND or roll_ink(X)
      local pool = card_pool(X, rar, ink)
      if #pool == 0 then pool = card_pool(X, 'c', ink) end
      if #pool == 0 then pool = card_pool(X, rar) end
      key = pick(X, pool)
      local dup = false
      for _, o in ipairs(out) do if o == key then dup = true end end
      if not dup then if rar == 'r' then got_rare = true end break end
    end
    out[#out + 1] = key
  end
  -- shuffle so the hero ink card is not always first
  R.shuffle(X.rng, out)
  for _, k in ipairs(out) do see('card', k) end
  if got_rare then X.rare_bonus = 0 else X.rare_bonus = X.rare_bonus + 1 end
  return out
end

Run.card_offer = card_offer

-- a card after a fight or at the Pedlar may come Revised already: never in Volume I, more often in III than in II (0.15.0)
local function revised(X, key)
  local p = D.REVISED[X.volume or 1] or 0
  return p > 0 and D.can_revise({ key = key }) and rint(X, 1, 100) <= p
end
local function revise_offer(X, rw)
  rw.ups = {}
  for i, k in ipairs(rw.cards) do rw.ups[i] = revised(X, k) end
end

local function relic_offer(X)
  local free = {}
  for _, k in ipairs(D.RELIC_POOL) do if not owned(X, k) and open(X, D.RELICS[k]) then free[#free + 1] = k end end
  if #free == 0 then return nil end
  -- rarity: common 50, uncommon 33, rare 17, falling back to whatever is left
  local r = rint(X, 1, 100)
  local want = r <= 50 and 'c' or (r <= 83 and 'u' or 'r')
  local same = {}
  for _, k in ipairs(free) do if D.RELICS[k].rar == want then same[#same + 1] = k end end
  return pick(X, #same > 0 and same or free)
end
Run.relic_offer = relic_offer

local revise_random
local function give_relic(X, k)
  X.relics[#X.relics + 1] = k
  see('relic', k)
  if k == 'pedlars_purse' then add_leaf(X, 120)
  elseif k == 'fine_sand' then Run.max_hp(X, 8)
  elseif k == 'masters_proof' then X.proofed = revise_random(X, #X.deck) end
end
Run.give_relic = give_relic

------------------------------------------------------------------ after a fight
-- how many cards a reward shows
local function reward_cards(X)
  return math.max(1, 3 - (ch(X, 'lean_pickings') and 1 or 0))
end

-- the Inkwell: one more card, of an ink you do not carry
local function inkwell_card(X)
  if not owned(X, 'inkwell') then return nil end
  local list = {}
  for _, k in ipairs(D.POOL) do
    local d = D.CARDS[k]
    if d.ink ~= 'neu' and d.ink ~= D.HERO.ink and d.ink ~= D.SECOND and open(X, d) then list[#list + 1] = k end
  end
  if #list == 0 then return nil end
  local k = pick(X, list)
  see('card', k)
  return k
end

local function rares_only(X, n)
  local rares, out = card_pool(X, 'r'), {}
  R.shuffle(X.rng, rares)
  for i = 1, math.min(#rares, n) do out[i] = rares[i]; see('card', rares[i]) end
  return out
end

-- called when the fight is over; sets up the reward or the end of the run
function Run.after_fight(X)
  local F = X.fight
  X.hp = math.max(0, F.hero.hp)
  X.vials = F.vials
  X.stats.turns = X.stats.turns + F.turn
  X.stats.top_spells = math.max(X.stats.top_spells or 0, F.maxspells or 0)
  for k in pairs(F.met or {}) do see('foe', k) end
  for _, k in ipairs(F.slain or {}) do see('foe', k) end
  -- foes beaten this run, for the Index (each kind once)
  X.slain = X.slain or {}
  for _, k in ipairs(F.slain or {}) do
    local seen = false
    for _, o in ipairs(X.slain) do if o == k then seen = true end end
    if not seen then X.slain[#X.slain + 1] = k end
  end
  if F.over == 'lose' then
    X.phase = 'dead'
    X.fight = nil
    return
  end
  local kind = F.kind
  if F.over == 'win' then
    if F.turn <= 2 then X.stats.quick = true end
    if X.hp < 10 then X.stats.narrow = true end
  end
  if kind == 'boss' then X.stats.bosses = (X.stats.bosses or 0) + 1 end
  local rw = { kind = kind, lines = {}, cards = nil, card_taken = false }
  local function note(t) rw.lines[#rw.lines + 1] = t end
  if (F.found_leaf or 0) > 0 and add_leaf(X, F.found_leaf) > 0 then note('Found in the fight: ' .. F.found_leaf .. ' leaf.') end
  if owned(X, 'pressed_flower') then
    local h = Run.heal(X, 5)
    if h > 0 then note('The Pressed Flower heals ' .. h .. '.') end
  end
  if owned(X, 'black_candle') then
    local h = Run.heal(X, (X.max - X.hp + 3) // 4)
    if h > 0 then note('The Black Candle heals ' .. h .. '.') end
  end
  if owned(X, 'saints_knuckle') and (kind == 'elite' or kind == 'boss') then
    local h = Run.heal(X, 15)
    if h > 0 then note("The Saint's Knuckle heals " .. h .. '.') end
  end
  if kind == 'duel' then
    local rares = card_pool(X, 'r')
    rw.cards = { pick(X, rares) }
    rw.title = 'The Snail bows'
  elseif kind == 'boss' and (X.volume or 1) >= 3 then
    -- the Blot is beaten: the run is won
    X.phase = 'won'
    X.fight = nil
    return
  elseif kind == 'boss' then
    local leaf = 80
    if F.over == 'escape' then
      leaf = 40
      rw.lines[#rw.lines + 1] = 'Reynard escaped with ' .. F.stolen .. ' leaf.'
      X.leaf = math.max(0, X.leaf - F.stolen)
    end
    if owned(X, 'leaf_press') then leaf = leaf + 10 end
    rw.leaf = add_leaf(X, leaf)
    rw.title = F.over == 'escape' and 'The Fox has fled' or 'The boss is beaten'
    local opts = {}
    for _, k in ipairs(D.BOSS_RELICS) do if not owned(X, k) then opts[#opts + 1] = k end end
    R.shuffle(X.rng, opts)
    rw.boss_relics = { opts[1], opts[2], opts[3] }
    for _, k in ipairs(rw.boss_relics) do see('relic', k) end
    -- a boss offers rare cards only (0.3.4)
    rw.cards = rares_only(X, reward_cards(X))
    rw.cards[#rw.cards + 1] = inkwell_card(X)
  else
    local lr = D.LEAF[kind] or D.LEAF.skirmish
    local leaf = rint(X, lr[1], lr[2])
    if owned(X, 'leaf_press') then leaf = leaf + 10 end
    rw.leaf = add_leaf(X, leaf)
    rw.title = kind == 'elite' and 'The elite falls' or 'Victory'
    if kind == 'elite' then X.stats.elites = X.stats.elites + 1; rw.relic = relic_offer(X) end
    -- a fight picked in a Marginal Note
    if kind == 'brawl' then rw.relic = relic_offer(X); rw.title = F.title or rw.title end
    if rw.relic then see('relic', rw.relic) end
    if rint(X, 1, 100) <= X.vial_chance then
      rw.vial = pick(X, D.VIAL_POOL)
      X.vial_chance = math.max(10, X.vial_chance - 10)
    else
      X.vial_chance = math.min(90, X.vial_chance + 10)
    end
    rw.cards = card_offer(X, kind, reward_cards(X))
    rw.cards[#rw.cards + 1] = inkwell_card(X)
  end
  if rw.cards then revise_offer(X, rw) end
  if rw.cards and kind ~= 'duel' and owned(X, 'misprinted_plate') then rw.redraw = true end
  -- who stood with you at the end, for the foot of the page
  rw.stood = {}
  for l = 1, 3 do local a = X.fight and X.fight.allies[l]; if a then rw.stood[#rw.stood + 1] = a.key end end
  X.reward = rw
  X.fight = nil
  X.phase = 'reward'
end

-- reward actions
function Run.take_vial(X)
  local rw = X.reward
  if not rw.vial or #X.vials >= D.VIAL_SLOTS then return false end
  X.vials[#X.vials + 1] = rw.vial
  rw.vial = nil
  return true
end
function Run.take_relic(X)
  local rw = X.reward
  if not rw.relic then return false end
  give_relic(X, rw.relic)
  rw.relic = nil
  return true
end
function Run.take_card(X, i)
  local rw = X.reward
  if rw.card_taken or not rw.cards or not rw.cards[i] then return false end
  Run.add_card(X, rw.cards[i], rw.ups and rw.ups[i])
  rw.card_taken = true
  return true
end
function Run.take_boss_relic(X, i)
  local rw = X.reward
  if not rw.boss_relics or rw.boss_taken then return false end
  give_relic(X, rw.boss_relics[i])
  rw.boss_taken = true
  return true
end
-- the Misprinted Plate: the same offer again, once
function Run.redraw(X)
  local rw = X.reward
  if not rw or not rw.redraw or rw.card_taken then return false end
  rw.redraw = nil
  local n = reward_cards(X)
  rw.cards = rw.kind == 'boss' and rares_only(X, n) or card_offer(X, rw.kind, n)
  rw.cards[#rw.cards + 1] = inkwell_card(X)
  revise_offer(X, rw)
  return true
end
function Run.finish_reward(X)
  local was_boss = X.reward and X.reward.kind == 'boss'
  if X.reward and X.reward.cards and not X.reward.card_taken and owned(X, 'magpie_nest') then add_leaf(X, 20) end
  X.reward = nil
  X.event = nil
  if was_boss then X.phase = 'cleared' else X.phase = 'map' end
end

------------------------------------------------------------------ entering a node
function Run.enter(X, id)
  if not Run.reachable(X)[id] then return false end
  X.at = id
  if id == 'boss' then
    X.floor = floors(X) + 1
    local b = D.BOSS[X.boss]
    fight(X, b.foes, 'boss', b.name)
    return true
  end
  local n = X.map.nodes[id]
  X.floor = n.f
  local t = n.t
  if t == 'S' then skirmish(X, n.f)
  elseif t == 'E' then
    local list = {}
    for k, e in ipairs(D.ELITES) do if e.vol == (X.volume or 1) then list[#list + 1] = k end end
    -- alternate the Volume's elites, starting with a random one
    local i = list[rint(X, 1, #list)]
    if X.last_elite ~= 0 then for k, e in ipairs(list) do if e == X.last_elite then i = list[k % #list + 1] end end end
    X.last_elite = i
    fight(X, D.ELITES[i].foes, 'elite', D.ELITES[i].name)
  elseif t == 'N' then
    -- about 1 in 4 notes is an ambush, unless the Reading Lamp shows what is in the margin
    if not owned(X, 'reading_lamp') and rint(X, 1, 100) <= D.AMBUSH then
      skirmish(X, n.f)
      X.fight.enc = 'Ambush'
      C.log(X.fight, 'The Marginal Note was an ambush!')
      X.stats.ambushes = (X.stats.ambushes or 0) + 1
    else Run.start_event(X) end
  elseif t == 'C' then X.phase = 'candle'; X.candle = { done = false }
  elseif t == 'P' then Run.open_shop(X)
  elseif t == 'T' then
    local k = relic_offer(X)
    if k then see('relic', k) end
    X.chest = { relic = k, leaf = k == nil and 50 or nil, taken = false }
    X.phase = 'chest'
  end
  return true
end

function Run.take_chest(X)
  local ct = X.chest
  if ct.taken then return false end
  if ct.relic then give_relic(X, ct.relic) else add_leaf(X, ct.leaf or 0) end
  ct.taken = true
  return true
end

------------------------------------------------------------------ the Candle
-- what a rest would heal: 30 percent (15 with Short Candles), 12 more with the Candle Stub
function Run.rest_amount(X)
  return X.max * (ch(X, 'short_candles') and 15 or 30) // 100 + (owned(X, 'candle_stub') and 12 or 0)
end
-- the Twin Candle allows a Rest and a Revise; candle.did says which was done
local function candle_used(X, what)
  local cd = X.candle
  cd.did = cd.did or {}
  cd.did[what] = true
  cd.done = not owned(X, 'twin_candle') or (cd.did.rest and cd.did.revise) or false
end
Run.candle_used = candle_used
function Run.can_rest(X) return not X.candle.done and not (X.candle.did and X.candle.did.rest) end
function Run.rest(X)
  if not Run.can_rest(X) then return 0 end
  candle_used(X, 'rest')
  X.stats.rests = (X.stats.rests or 0) + 1
  return Run.heal(X, Run.rest_amount(X))
end

function Run.revise(X, i)
  local c = X.deck[i]
  if not c or not D.can_revise(c) then return false end
  c.up = true
  return true
end

------------------------------------------------------------------ the Pedlar
-- plus or minus 10 percent; the Merchant's Seal takes a quarter off, Hard Bargains adds a quarter
local function deal(X, n)
  if owned(X, 'merchants_seal') then n = n * 3 // 4 end
  if ch(X, 'hard_bargains') then n = (n * 5 + 3) // 4 end
  return n
end
local function price(X, base) return deal(X, base + rint(X, -base // 10, base // 10)) end

function Run.open_shop(X)
  local shop = { cards = {}, relics = {}, vials = {}, removal = deal(X, 75 + 25 * X.removals), removed = false }
  local inks = { D.HERO.ink, D.HERO.ink, D.SECOND or D.HERO.ink, D.SECOND or 'neu', 'neu' }
  local seen = {}
  for _, ink in ipairs(inks) do
    local key
    for _try = 1, 20 do
      local rar = roll_rarity(X, D.ODDS.skirmish)
      local pool = card_pool(X, rar, ink)
      if #pool == 0 then pool = card_pool(X, 'c', ink) end
      if #pool == 0 then pool = card_pool(X, 'u', ink) end
      key = pick(X, pool)
      if not seen[key] then break end
    end
    seen[key] = true
    local up = revised(X, key)                             -- a Revised card costs half as much again
    shop.cards[#shop.cards + 1] = { key = key, up = up, price = price(X, D.CARD_PRICE[D.CARDS[key].rar] * (up and 3 or 2) // 2), sold = false }
  end
  local sale = rint(X, 1, #shop.cards)
  shop.cards[sale].price = shop.cards[sale].price // 2
  shop.cards[sale].sale = true
  local free = {}
  for _, k in ipairs(D.RELIC_POOL) do if not owned(X, k) and open(X, D.RELICS[k]) then free[#free + 1] = k end end
  R.shuffle(X.rng, free)
  for i = 1, math.min(3, #free) do
    shop.relics[#shop.relics + 1] = { key = free[i], price = price(X, D.RELIC_PRICE[D.RELICS[free[i]].rar]), sold = false }
  end
  for _ = 1, 3 do shop.vials[#shop.vials + 1] = { key = pick(X, D.VIAL_POOL), price = price(X, D.VIAL_PRICE), sold = false } end
  for _, it in ipairs(shop.cards) do see('card', it.key) end
  for _, it in ipairs(shop.relics) do see('relic', it.key) end
  X.shop = shop
  X.phase = 'pedlar'
end

-- kind: 'cards' | 'relics' | 'vials'; returns ok, reason
function Run.buy(X, kind, i)
  local item = X.shop[kind][i]
  if not item or item.sold then return false, 'Sold.' end
  if X.leaf < item.price then return false, 'Not enough leaf.' end
  if kind == 'vials' and #X.vials >= D.VIAL_SLOTS then return false, 'Your Vial slots are full.' end
  X.leaf = X.leaf - item.price
  item.sold = true
  if kind == 'cards' then Run.add_card(X, item.key, item.up)
  elseif kind == 'relics' then give_relic(X, item.key)
  else X.vials[#X.vials + 1] = item.key end
  return true
end

local function removed(X, n) X.stats.removed = (X.stats.removed or 0) + (n or 1) end

function Run.buy_removal(X, i)
  local shop = X.shop
  if shop.removed then return false, 'The Pedlar removes one card a visit.' end
  if X.leaf < shop.removal then return false, 'Not enough leaf.' end
  if not X.deck[i] then return false end
  X.leaf = X.leaf - shop.removal
  table.remove(X.deck, i)
  removed(X)
  shop.removed = true
  X.removals = X.removals + 1
  return true
end

function Run.leave(X)
  X.phase = 'map'
  X.shop, X.candle, X.chest, X.event = nil, nil, nil, nil
end

------------------------------------------------------------------ Marginal Notes
function Run.start_event(X)
  local list = {}
  for _, k in ipairs(D.EVENT_POOL) do if not X.seen[k] then list[#list + 1] = k end end
  if #list == 0 then for _, k in ipairs(D.EVENT_POOL) do list[#list + 1] = k end end
  local k = pick(X, list)
  X.seen[k] = true
  X.event = { key = k, stage = 'choose' }
  X.phase = 'event'
end

local function revisable(X)
  local out = {}
  for i, c in ipairs(X.deck) do if D.can_revise(c) then out[#out + 1] = i end end
  return out
end
Run.revisable = revisable

-- Revise up to n random cards; returns their names
function revise_random(X, n, only)
  local list = {}
  for _, i in ipairs(revisable(X)) do if not only or X.deck[i].key == only then list[#list + 1] = i end end
  R.shuffle(X.rng, list)
  local names = {}
  for i = 1, math.min(n, #list) do local c = X.deck[list[i]]; c.up = true; names[#names + 1] = D.card_name(c) end
  return names
end

------------------------------------------------------------------ the Marginal Notes of 1.0 (events.lua)
-- a choice is { label, line, ops, say, need }; each op is { name, ... } and adds what it did to the
-- event's record: ev.c card names, ev.r relic, ev.v Vials, ev.n healed. say uses {c} {r} {v} {n}.
local function join(t)
  if #t == 0 then return 'nothing' elseif #t == 1 then return t[1] end
  return table.concat(t, ', ', 1, #t - 1) .. ' and ' .. t[#t]
end

-- a random card that fits the filter f; relaxes the rarity, then the type, when nothing does
local function rand_card(X, f)
  local inks = nil
  if f.ink then inks = { [f.ink] = true }
  elseif f.hero then inks = { [D.HERO.ink] = true }
  elseif f.mine then inks = { [D.HERO.ink] = true, [D.SECOND] = true }
  elseif f.third then
    inks = {}
    for _, k in ipairs(D.INKS) do if k ~= D.HERO.ink and k ~= D.SECOND then inks[k] = true end end
  else inks = { [D.HERO.ink] = true, [D.SECOND] = true, neu = true } end
  for pass = 1, 3 do
    local list = {}
    for _, k in ipairs(D.POOL) do
      local d = D.CARDS[k]
      if inks[d.ink] and open(X, d) and (not f.rar or pass > 1 or d.rar == f.rar) and (not f.type or pass > 2 or d.type == f.type) then list[#list + 1] = k end
    end
    if #list > 0 then return pick(X, list) end
  end
  return 'strike'
end

local OP = {}
function OP.hp(X, ev, n) X.hp = math.max(1, math.min(X.max, X.hp + n)) end
function OP.heal(X, ev, n) ev.n = (ev.n or 0) + Run.heal(X, n) end
function OP.maxhp(X, ev, n) Run.max_hp(X, n) end
function OP.leaf(X, ev, n) add_leaf(X, n) end
function OP.card(X, ev, key, up) Run.add_card(X, key, up); ev.c[#ev.c + 1] = D.card_name(X.deck[#X.deck]); ev.cards[#ev.cards + 1] = { key = key, up = up or false } end
function OP.rand(X, ev, f) OP.card(X, ev, rand_card(X, f), f.up or false) end
function OP.relic(X, ev)
  local k = relic_offer(X)
  if k then give_relic(X, k); ev.r = D.RELICS[k].name; ev.relic = k else ev.r = 'last of its leaf'; add_leaf(X, 50) end
end
function OP.vial(X, ev)
  if #X.vials >= D.VIAL_SLOTS then return end
  local v = pick(X, D.VIAL_POOL)
  X.vials[#X.vials + 1] = v
  ev.v[#ev.v + 1] = D.VIALS[v].name
end
function OP.revise(X, ev, n) for _, s in ipairs(revise_random(X, n)) do ev.c[#ev.c + 1] = s end end
function OP.revise_key(X, ev, key, n) for _, s in ipairs(revise_random(X, n, key)) do ev.c[#ev.c + 1] = s end end
function OP.absolve(X, ev)
  for i, c in ipairs(X.deck) do
    if D.CARDS[c.key].type == 'curse' then table.remove(X.deck, i); removed(X); ev.c[#ev.c + 1] = D.CARDS[c.key].name return end
  end
end

local function run_ops(X, ev, ops)
  for _, o in ipairs(ops) do
    if o[1] == 'chance' then
      local won = rint(X, 1, 100) <= o[2]
      run_ops(X, ev, won and o[3] or o[5])
      ev.say = won and o[4] or o[6]
    elseif o[1] == 'weigh' then
      local heavy = X.hp * 2 > X.max
      run_ops(X, ev, heavy and o[2] or o[4])
      ev.say = heavy and o[3] or o[5]
    elseif OP[o[1]] then OP[o[1]](X, ev, o[2], o[3]) end
  end
end

-- the text of the result, with the names filled in
local function tell(ev, say)
  local t = ev.say or say or 'You walk on.'
  t = t:gsub('{c}', function() return join(ev.c) end):gsub('{r}', function() return ev.r or 'relic' end)
       :gsub('{v}', function() return join(ev.v) end):gsub('{n}', function() return tostring(ev.n or 0) end)
  return t
end

local function find_op(ops, name) for _, o in ipairs(ops) do if o[1] == name then return o end end end

local function need_ok(X, need)
  if not need then return true end
  if need.hp and X.hp <= need.hp then return false, 'Too weak to lose ' .. need.hp .. ' health.' end
  if need.leaf and X.leaf < need.leaf then return false, 'Not enough leaf.' end
  if need.deck and #X.deck < need.deck then return false, 'Your deck is too thin.' end
  if need.vial and #X.vials >= D.VIAL_SLOTS then return false, 'Your Vial slots are full.' end
  if need.vial2 and #X.vials > D.VIAL_SLOTS - 2 then return false, 'You need two empty Vial slots.' end
  if need.revise and #revisable(X) == 0 then return false, 'No card to Revise.' end
  if need.has then
    for _, i in ipairs(revisable(X)) do if X.deck[i].key == need.has then return true end end
    return false, 'You have none left to Revise.'
  end
  return true
end

-- take choice i of a 1.0 Note
local function choose_new(X, i)
  local ev = X.event
  local c = D.EVENTS[ev.key].choices[i]
  if not need_ok(X, c[5]) then return false end
  ev.c, ev.v, ev.cards, ev.choice = {}, {}, {}, i
  local f = find_op(c[3], 'fight')
  if f then
    ev.stage = 'fight'
    -- the foes are the ones in the picture, in every Volume (0.12.0); f: 'fight', foes, name, reward title, first line
    local foes = {}
    for l = 1, 3 do foes[l] = D.brawl_foe(f[2][l], X.volume or 1) end
    fight(X, foes, 'brawl', f[3])
    X.fight.title = f[4]
    if f[5] then C.log(X.fight, f[5]) end
    return true
  end
  local pk = find_op(c[3], 'pick')
  if pk then ev.stage = 'pick'; ev.pick = { why = pk[2], count = pk[3], chosen = {}, new = true }
  else
    run_ops(X, ev, c[3])
    ev.stage = 'result'; ev.result = tell(ev, c[4])
  end
  return true
end

local PICK_NEW = {}
function PICK_NEW.drop(X, ev, i) local c = table.remove(X.deck, i); removed(X); ev.c[#ev.c + 1] = D.card_name(c) end
function PICK_NEW.revise(X, ev, i) local c = X.deck[i]; c.up = true; ev.c[#ev.c + 1] = D.card_name(c); ev.cards[#ev.cards + 1] = { key = c.key, up = true } end
function PICK_NEW.dup(X, ev, i) local c = X.deck[i]; Run.add_card(X, c.key, c.up); ev.c[#ev.c + 1] = D.card_name(c); ev.cards[#ev.cards + 1] = { key = c.key, up = c.up } end
function PICK_NEW.to_rare(X, ev, i)
  local ink = D.CARDS[X.deck[i].key].ink
  local k = rand_card(X, { ink = D.INK_NAME[ink] and ink or 'neu', rar = 'r' })
  X.deck[i] = { key = k, up = false }
  see('card', k)
  ev.c[#ev.c + 1] = D.CARDS[k].name
  ev.cards[#ev.cards + 1] = { key = k, up = false }
end

-- whether a choice can be taken now, and why not; act is a choice's third field: an action name, or
-- the ops of a 1.0 Note
local function choice_at(X, act)
  for i, c in ipairs(D.EVENTS[X.event.key].choices) do if c[3] == act then return i, c end end
end
function Run.choice_ok(X, action)
  if type(action) == 'table' then local _, c = choice_at(X, action); return need_ok(X, c and c[5]) end
  if action == 'spring_dip' then
    if X.hp <= 8 then return false, 'Too weak to lose 8 health.' end
    if #revisable(X) == 0 then return false, 'No card to Revise.' end
  elseif action == 'spring_vial' then
    if #X.vials >= D.VIAL_SLOTS then return false, 'Your Vial slots are full.' end
  elseif action == 'misprint_two' then
    if #X.deck < 2 then return false, 'Not enough cards.' end
  elseif action == 'margin_add' then
    if #X.deck <= 5 or X.max <= 10 then return false, 'Your deck is too thin.' end
  end
  return true
end

-- carry out a choice; sets X.event.result (text), or X.event.pick for a deck choice, or a fight
function Run.choose(X, action)
  local ev = X.event
  if type(action) == 'table' then return choose_new(X, (choice_at(X, action))) end
  local ok = Run.choice_ok(X, action)
  if not ok then return false end
  if action == 'leave' then ev.stage = 'result'; ev.result = 'You walk on.'
  elseif action == 'monk_wake' then
    local list = revisable(X)
    R.shuffle(X.rng, list)
    local names = {}
    for i = 1, math.min(2, #list) do
      local c = X.deck[list[i]]; c.up = true; names[#names + 1] = D.card_name(c)
    end
    ev.stage = 'result'
    ev.result = #names > 0 and ('He blinks, takes your cards and returns them improved: ' .. table.concat(names, ' and ') .. '.')
      or 'He blinks at your cards and finds nothing to improve.'
  elseif action == 'monk_rob' then
    add_leaf(X, 40)
    Run.add_card(X, 'regret')
    ev.stage = 'result'; ev.result = 'You take 40 leaf. The weight of it settles into your deck as a Regret.'
  elseif action == 'duel' then
    local deck = {}
    for _, c in ipairs(X.deck) do
      for _, s in ipairs(D.starter(D.HERO.ink, D.SECOND)) do if c.key == s then deck[#deck + 1] = c; break end end
    end
    if #deck == 0 then deck = { { key = 'strike' }, { key = 'parry' } } end
    ev.stage = 'fight'
    fight(X, { false, 'margin_snail', false }, 'duel', 'A Snail Duel', deck)
  elseif action == 'misprint_one' then ev.stage = 'pick'; ev.pick = { why = 'misprint_one', count = 1, chosen = {} }
  elseif action == 'misprint_two' then ev.stage = 'pick'; ev.pick = { why = 'misprint_two', count = 2, chosen = {} }
  elseif action == 'spring_drink' then
    X.max = X.max + 6; X.hp = X.hp + 6
    ev.stage = 'result'; ev.result = 'The ink is cold and tastes of iron. Your maximum health rises by 6.'
  elseif action == 'spring_dip' then ev.stage = 'pick'; ev.pick = { why = 'dip', count = 1, chosen = {} }
  elseif action == 'spring_vial' then
    local v = pick(X, D.VIAL_POOL)
    X.vials[#X.vials + 1] = v
    ev.stage = 'result'; ev.result = 'You fill a ' .. D.VIALS[v].name .. '.'
  elseif action == 'cage' then
    local key = pick(X, { 'hedgehog', 'hart', 'old_oak' })
    Run.add_card(X, key)
    ev.stage = 'result'; ev.result = 'A ' .. D.CARDS[key].name .. ' steps out of the cage and follows you.'
  elseif action == 'margin_read' then
    local h = Run.heal(X, 10)
    ev.stage = 'result'; ev.result = D.LORE .. ' (You heal ' .. h .. '.)'
  elseif action == 'margin_add' then ev.stage = 'pick'; ev.pick = { why = 'remove', count = 1, chosen = {} }
  end
  return true
end

-- the cards a deck choice may take
function Run.pick_ok(X, why, i)
  local c = X.deck[i]
  if not c then return false end
  if why == 'dip' or why == 'revise' then return D.can_revise(c) end
  return true
end

-- finish an event deck choice with the chosen deck indexes
function Run.finish_pick(X)
  local ev = X.event
  local p = ev.pick
  local idx = {}
  for i in pairs(p.chosen) do idx[#idx + 1] = i end
  table.sort(idx, function(a, b) return a > b end)
  if #idx < p.count then return false end
  local names = {}
  if p.new then
    local c = D.EVENTS[ev.key].choices[ev.choice]
    run_ops(X, ev, c[3])                                 -- what it costs, then the cards
    for _, i in ipairs(idx) do PICK_NEW[p.why](X, ev, i) end
    ev.result = tell(ev, c[4])
  elseif p.why == 'misprint_one' then
    local c = X.deck[idx[1]]
    local ink = D.CARDS[c.key].ink
    local pool = {}
    for _, k in ipairs(D.POOL) do if D.CARDS[k].ink == ink and k ~= c.key and open(X, D.CARDS[k]) then pool[#pool + 1] = k end end
    if #pool == 0 then pool = card_pool(X, 'c') end
    local nk = pick(X, pool)
    names[1] = D.card_name(c)
    X.deck[idx[1]] = { key = nk, up = false }
    ev.result = 'The ' .. names[1] .. ' comes back as ' .. D.CARDS[nk].name .. '.'
  elseif p.why == 'misprint_two' then
    local pool = {}
    for _, k in ipairs(D.POOL) do if D.CARDS[k].ink == 'neu' and open(X, D.CARDS[k]) then pool[#pool + 1] = k end end
    local got = {}
    for _, i in ipairs(idx) do
      local nk = pick(X, pool)
      got[#got + 1] = D.CARDS[nk].name
      X.deck[i] = { key = nk, up = false }
    end
    ev.result = 'Two cards come back as ' .. table.concat(got, ' and ') .. '.'
  elseif p.why == 'dip' then
    X.hp = X.hp - 8
    local c = X.deck[idx[1]]
    c.up = true
    ev.result = 'The quill bites. ' .. D.card_name(c) .. ' is Revised. You lose 8 health.'
  elseif p.why == 'remove' then
    local c = table.remove(X.deck, idx[1])
    removed(X)
    X.max = X.max - 5
    X.hp = math.min(X.hp, X.max)
    ev.result = 'You strike out ' .. D.card_name(c) .. '. Your maximum health falls by 5.'
  end
  ev.pick = nil
  ev.stage = 'result'
  return true
end

-- after an event fight (the duel) the reward screen leads back to the map
function Run.event_fight_done(X) X.event = nil end

------------------------------------------------------------------ the end of the run
-- floors cleared, not counting bosses
function Run.cleared_floors(X)
  local n = 0
  for v = 1, (X.volume or 1) - 1 do n = n + Run.FLOORS_BY_VOL[v] end
  local f = math.min(X.floor or 0, floors(X))
  if X.phase ~= 'won' and X.phase ~= 'cleared' and X.phase ~= 'map' and (X.floor or 0) <= floors(X) then f = math.max(0, f - 1) end
  return n + f
end
-- bosses beaten (runs saved before 1.0 have no count)
function Run.bosses(X)
  return (X.volume or 1) - 1 + ((X.phase == 'won' or X.phase == 'cleared' or (X.reward and X.reward.kind == 'boss')) and 1 or 0)
end
-- the score: 10 a floor, 25 an elite, 100 a boss, 300 for the Blot, 1 for each 10 leaf left, then the
-- challenges' share on top. Returns the lines of the sum and the total.
function Run.score(X, bonus)
  local f, e, b = Run.cleared_floors(X), X.stats.elites or 0, Run.bosses(X)
  local rows = { { 'Floors cleared', f, f * 10 }, { 'Elites', e, e * 25 }, { 'Bosses', b, b * 100 } }
  if X.phase == 'won' then rows[#rows + 1] = { 'The Blot unwritten', nil, 300 } end
  if X.leaf >= 10 then rows[#rows + 1] = { 'Leaf left', X.leaf, X.leaf // 10 } end
  local t = 0
  for _, r in ipairs(rows) do t = t + r[3] end
  if (bonus or 0) > 0 then rows[#rows + 1] = { 'Challenges', '+' .. bonus .. '%', t * bonus // 100 }; t = t + t * bonus // 100 end
  return rows, t
end
-- Pages earned for each ink of the run: 1 a floor, 5 a boss, 10 for a win
function Run.pages(X) return Run.cleared_floors(X) + 5 * Run.bosses(X) + (X.phase == 'won' and 10 or 0) end

function Run.summary(X)
  local s = X.stats
  return {
    'Volume ' .. D.ROMAN[X.volume or 1] .. ', floor ' .. math.min(X.floor, floors(X) + 1) .. ' of ' .. (floors(X) + 1),
    'Fights won: ' .. (s.fights - (X.phase == 'dead' and 1 or 0)) .. ', elites: ' .. s.elites,
    'Turns taken: ' .. s.turns,
    'Deck: ' .. #X.deck .. ' cards, ' .. #X.relics .. (#X.relics == 1 and ' relic' or ' relics'),
    'Health: ' .. X.hp .. ' of ' .. X.max .. ', leaf: ' .. X.leaf,
  }
end

return Run
