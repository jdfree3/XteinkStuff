-- The combat engine. All state is plain data in one table S (deep copyable, so the screen can
-- preview the foe turn exactly, and serializable, so a run saves mid fight). Rules follow the
-- design doc: three lanes, ink 2 then +1 a turn to 5, draw 5, allies strike at the end of your turn
-- (not on the turn they are played), foes act left to right, a multi hit attack resolves hit by
-- hit, Guard pulls attacks from the lanes beside (for allies and foes alike), Volley hits every
-- lane, Pierce goes past allies to the hero.
-- Bosses stand behind their lanes as the hero stands behind his (0.13.0). S.foes holds the three lanes in 1 to 3 and
-- what stands behind them in 4 and 5: the boss in 4, and the Wyvern's second head in 5. An ally strikes the minion in
-- its lane, or the boss where the lane is open; cards, powers and Vials reach the boss only while a lane is open.
local D = require('data')
local R = require('rng')
local C = {}

local HAND_MAX = 8

local function log(S, s)
  local l = S.log
  l[#l + 1] = s
  if #l > 8 then table.remove(l, 1) end
  local r = S.res                       -- the end of turn keeps every line of its own
  if r and r.lines then r.lines[#r.lines + 1] = s end
end
C.log = log

-- what happened to whom during one step of the end of turn (S.res.fx), for the screen:
-- { k = 'foe' | 'ally' | 'hero', l = lane, n = damage, b = blocked, w = warded, dead, block, ward, grow, summon }
local function fx(S, e)
  local r = S.res
  if r and r.fx then r.fx[#r.fx + 1] = e end
end

function C.def(card) return D.def(card) end

local function newcard(S, key, up)
  S.seq = S.seq + 1
  return { id = S.seq, key = key, up = up or false }
end

local function deepcopy(t)
  if type(t) ~= 'table' then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = deepcopy(v) end
  return o
end
C.copy = deepcopy

local function has(S, relic) return S.relics[relic] == true end
C.has = has

-- the hero of this fight (milestone 3: five heroes)
local function hero(S) return D.HEROES[S.hero.key or 'escargot'] or D.HEROES.escargot end
C.hero_def = hero
local function trait(S, k) return (S.hero.key or 'escargot') == k end
-- Fervor: at or below half health (Mother Cinnabar: 60 percent)
function C.fervor(S)
  local h = S.hero
  local pct = (trait(S, 'cinnabar') and 60 or 50) + (has(S, 'cinnabar_cake') and 10 or 0)
  return h.hp * 100 <= h.max * pct
end
-- the sum of a charm's numbers (each copy adds its own)
local function charm_n(S, k) return (S.charmn and S.charmn[k]) or 0 end

-- the challenges that are on in this run (1.0): S.ch is a set of keys of meta.lua's CHALLENGES
local function ch(S, k) return S.ch ~= nil and S.ch[k] == true end

-- heal the hero; returns how much
local function heal(S, n, why)
  local h = S.hero
  if S.over or h.hp <= 0 then return 0 end
  local got = math.min(n, h.max - h.hp)
  if got > 0 then
    h.hp = h.hp + got
    fx(S, { k = 'hero', note = 'Heals ' .. got })
    if why then log(S, why .. ': you heal ' .. got .. '.') end
  end
  return got
end

------------------------------------------------------------------ piles
local on_erase            -- Palimpsest triggers, defined with the allies
local blot_all, burn_add, ward_hero, blot_foe, random_foe, attack_foe      -- defined below
local function erase(S, c)
  S.erased[#S.erased + 1] = c
  S.erased_n = (S.erased_n or 0) + 1
  if on_erase then on_erase(S) end
end
C.erase = erase

local function draw(S, n)
  for _ = 1, n do
    local c
    repeat
      if #S.hand >= HAND_MAX then return end
      if #S.draw == 0 then
        if #S.discard == 0 then return end
        S.draw, S.discard = S.discard, {}
        R.shuffle(S.rng, S.draw)
      end
      c = table.remove(S.draw)
      if c.key == 'smudge' then
        -- a Smudge is erased as it is drawn and costs a card next turn; it does not use up this draw
        erase(S, c)
        S.smudged = (S.smudged or 0) + 1
        log(S, 'A Smudge is erased. Next turn you draw 1 fewer.')
        c = nil
      end
    until c
    S.hand[#S.hand + 1] = c
    if c.key == 'stain' and has(S, 'blotting_paper') then ward_hero(S, 4) end
  end
end
C.drawcards = draw

------------------------------------------------------------------ charms
-- how many of a charm are in effect (saves from before 0.3.4 hold true for one)
function C.charm(S, k)
  local v = S.charms and S.charms[k]
  if v == true then return 1 end
  return v or 0
end

------------------------------------------------------------------ lanes
local ALL = 5                                     -- three lanes and two places behind them
local LANE = { 'left', 'middle', 'right' }
local function lane_free(S, m) return not S.foes[m] end
C.lane_free = lane_free
local function free_lanes(S)
  local out = {}
  for m = 1, 3 do if lane_free(S, m) then out[#out + 1] = m end end
  return out
end
-- is there a boss behind the lanes (a Blot that has fallen and not yet risen counts)
local function has_boss(S) return (S.foes[4] or S.foes[5]) and true or false end
C.has_boss = has_boss
-- what an open lane leads to: of the Wyvern's heads the left one from the left lane, the right one from the right lane,
-- and from the middle the one with less health. nil when nothing there can be struck
function C.behind(S, l)
  local a, b = S.foes[4], S.foes[5]
  if a and a.down then a = nil end
  if b and b.down then b = nil end
  if a and b then
    if l == 1 then return 4 elseif l == 3 then return 5 end
    return b.hp < a.hp and 5 or 4
  end
  return a and 4 or (b and 5) or nil
end
-- can a card, a power or a Vial reach foe t now: any foe in a lane, and a boss while a lane that leads to it is open
function C.reach(S, t)
  local f = S.foes[t]
  if not f or f.down then return false end
  if t <= 3 then return true end
  for l = 1, 3 do
    if not S.foes[l] and (l == 2 or C.behind(S, l) == t) then return true end
  end
  return false
end
local function reachable(S)
  local out = {}
  for t = 1, ALL do if C.reach(S, t) then out[#out + 1] = t end end
  return out
end
C.reachable = reachable
-- the way from foe t to the hero's lanes, for the arrows: the lane a boss can be struck through (nil: none is open)
function C.way(S, t)
  if t <= 3 then return t end
  for _, l in ipairs({ 2, 1, 3 }) do if not S.foes[l] and (l == 2 or C.behind(S, l) == t) then return l end end
  return nil
end

------------------------------------------------------------------ damage
local function check_win(S)
  for l = 1, ALL do if S.foes[l] then return end end
  if not S.over then S.over = 'win'; log(S, 'The page is clear.') end
end

local function hurt_hero(S, n, no_ward, from_foe)
  local h = S.hero
  local w = 0
  if not no_ward then
    w = math.min(h.ward, n)
    h.ward = h.ward - w
    n = n - w
  end
  if from_foe and n > 0 and has(S, 'dragon_scale') then n = n - 1 end
  fx(S, { k = 'hero', n = n, w = w })
  if n > 0 then
    h.hp = h.hp - n
    if S.myturn and h.hp > 0 then S.wrath = (S.wrath or 0) + 1 end       -- Red Wrath answers after
    if h.hp <= 0 then
      if has(S, 'wax_seal') and not S.wax_used then
        S.wax_used = true; h.hp = 1
        log(S, 'The Wax Seal holds you at 1.')
      else
        h.hp = 0
        if not S.over then S.over = 'lose' end
      end
    end
  end
  return n
end

local new_foe, roll_intent      -- defined with the foe setup below

-- a lane where something was blotted out shows the blot until the lane fills or the turn after ends
local function fallen(S, side, l, name)
  S.fallen = S.fallen or { foe = {}, ally = {} }
  S.fallen[side][l] = { name = name, t = S.turn }
end

local function foe_dies(S, l)
  local f = S.foes[l]
  log(S, f.name .. ' is blotted out.')
  -- the Blot stays where it fell until its own turn comes (C.step), and the page is not clear while it lies there
  if f.phase2 then
    f.down, f.hp, f.block, f.blot, f.faded, f.torn = true, 0, 0, 0, 0, 0
    f.intent = { k = 'down' }
  else
    S.foes[l] = false
    if l <= 3 then fallen(S, 'foe', l, f.name) end
  end
  -- Mother Cinnabar: each foe blotted out heals her 2 (3 before her foes brought minions)
  if trait(S, 'cinnabar') and S.hero.hp > 0 and S.hero.hp < S.hero.max then
    S.hero.hp = math.min(S.hero.max, S.hero.hp + 2); log(S, 'Burning Hand: you heal 2.')
  end
  -- the Scraper: the fallen foe's Blot moves to the nearest foe
  if trait(S, 'scraper') and f.blot > 0 and l <= 3 then
    local m = nil
    for d = 1, 2 do
      m = m or (l - d >= 1 and S.foes[l - d] and l - d) or (l + d <= 3 and S.foes[l + d] and l + d) or nil
    end
    m = m or C.behind(S, l)
    local g = m and S.foes[m]
    if g and not g.noblot then g.blot = g.blot + f.blot; log(S, 'Its Blot spreads to ' .. g.name .. ': ' .. f.blot .. '.') end
  end
  -- things that feed on a fallen foe
  if has(S, 'angels_trumpet') then
    if S.myturn then S.hero.ink = S.hero.ink + 1 else S.ink_next = (S.ink_next or 0) + 1 end
  end
  local mm = C.charm(S, 'memento')
  if mm > 0 then
    if S.myturn then S.hero.ink = S.hero.ink + mm else S.ink_next = (S.ink_next or 0) + mm end
    draw(S, mm); log(S, 'Memento: 1 ink and a card.')
  end
  for m = 1, 3 do
    local a = S.allies[m]
    if a and (a.carrion or 0) > 0 then a.atk = a.atk + a.carrion; a.hp = a.hp + a.carrion; a.max = a.max + a.carrion; log(S, a.name .. ' feeds.') end
  end
  if f.boss and not f.phase2 and S.stolen and S.stolen > 0 then log(S, 'You take back ' .. S.stolen .. ' leaf.'); S.stolen = 0 end
  if not f.boss and not f.elite and not f.summoned then S.slain[#S.slain + 1] = f.key end
  -- the Wyvern Twins: the head that is left rages
  if f.twin then
    for m = 4, ALL do
      local o = S.foes[m]
      if o and o.twin then o.gilded = o.gilded + 4; log(S, o.name .. ' rages: Gilded 4.'); fx(S, { k = 'foe', l = m, note = 'Gilded 4' }) end
    end
  end
  -- with the boss gone its minions scatter, and the page is clear
  if l > 3 and not has_boss(S) then
    local n = 0
    for m = 1, 3 do if S.foes[m] then S.foes[m] = false; n = n + 1 end end
    if n > 0 then log(S, n == 1 and 'The last of its kin runs.' or 'Its kin scatter.') end
  end
  check_win(S)
end

-- the lane a card or ally attack aimed at lane l lands on: a foe with Guard beside it takes it
local function foe_guard(S, l)
  local f = S.foes[l]
  if l > 3 or f and f.guard then return l end
  for _, k in ipairs({ l - 1, l + 1 }) do
    local g = k >= 1 and k <= 3 and S.foes[k]
    if g and g.guard then return k end
  end
  return l
end
C.foe_guard = foe_guard

-- damage to a foe; returns the damage dealt to its health and the amount blocked
local function hit_foe(S, l, n)
  local f = S.foes[l]
  if not f or f.down then return 0, 0 end
  if f.torn > 0 then n = n * 3 // 2 end
  local b = math.min(f.block, n)
  f.block = f.block - b
  n = n - b
  f.hp = f.hp - n
  if f.gild_half and not f.gild_done and f.hp > 0 and f.hp * 2 <= f.max then
    f.gild_done = true
    f.gilded = f.gilded + f.gild_half
    log(S, f.name .. ' is Gilded: +' .. f.gild_half .. ' damage to each attack.')
  end
  local dead = f.hp <= 0
  fx(S, { k = 'foe', l = l, n = n, b = b, dead = dead })
  if dead then foe_dies(S, l)
  elseif f.split and n >= 8 then
    -- a Drip hit hard splits: it shrinks, and a Small Drip runs into an open lane
    f.split = false
    f.hp = math.min(f.hp, 8); f.max = math.min(f.max, 8)
    local fr = free_lanes(S)
    if #fr > 0 then
      local m = fr[R.int(S.rng, 1, #fr)]
      local g = new_foe(S, 'drip_small')
      g.summoned = true
      S.foes[m] = g
      roll_intent(S, g)
      fx(S, { k = 'foe', l = m, summon = true })
    end
    log(S, f.name .. ' splits in two.')
  end
  return n, b
end

-- the reason a hit was smaller than printed, for the log
local function why_less(blocked, faded)
  local r = {}
  if faded then r[#r + 1] = 'Faded' end
  if blocked > 0 then r[#r + 1] = blocked .. ' blocked' end
  if #r == 0 then return '.' end
  return ' (' .. table.concat(r, ', ') .. ').'
end

-- an attack from a card or Vial at lane l, through foe Guard
function attack_foe(S, l, n, what, faded)
  local t = foe_guard(S, l)
  local f = S.foes[t]
  if not f then return end
  if f.spellhalf then n = n // 2 end           -- the Blemmye shrugs off half of any spell
  local dealt, blocked = hit_foe(S, t, n)
  log(S, what .. ' hits ' .. f.name .. ' for ' .. dealt .. why_less(blocked, faded))
end

local function ally_leaves(S, l, how, keep)
  local a = S.allies[l]
  if not a then return end
  S.allies[l] = false
  if a.card then
    if a.phoenix and #S.hand < HAND_MAX then
      -- the Phoenix comes back to the hand, dearer each time
      a.card.tax = (a.card.tax or 0) + 1
      S.hand[#S.hand + 1] = a.card
      log(S, a.name .. ' returns to your hand in a burst of red.')
    else S.discard[#S.discard + 1] = a.card end
  end
  log(S, a.name .. (how or ' is blotted out.'))
  if not keep then
    fallen(S, 'ally', l, a.name)
    S.lost = S.lost or {}                                     -- the Unwriter writes them back, empty
    S.lost[#S.lost + 1] = { key = a.key, name = a.name, atk = a.atk, hp = a.max }
    if #S.lost > 6 then table.remove(S.lost, 1) end
  end
  if a.lastword and a.lastword > 0 then draw(S, a.lastword) end
  if (a.lw_ward or 0) > 0 then ward_hero(S, a.lw_ward) end
  if (a.lw_burn or 0) > 0 then burn_add(S, a.lw_burn) end
  if (a.lw_blot or 0) > 0 then blot_all(S, a.lw_blot) end
  if (a.lw_ink or 0) > 0 then S.ink_next = (S.ink_next or 0) + a.lw_ink end
  if (a.lw_lose or 0) > 0 and not S.over then hurt_hero(S, a.lw_lose, true); log(S, a.name .. ': you lose ' .. a.lw_lose .. ' health.') end
  if (a.lw_hit or 0) > 0 and not S.over then local t = random_foe(S); if t then attack_foe(S, t, a.lw_hit, a.name, false) end end
  if (a.lw_blot1 or 0) > 0 and not S.over then
    local t = random_foe(S)
    if t then blot_foe(S, t, a.lw_blot1); log(S, a.name .. ' leaves Blot on ' .. S.foes[t].name .. '.') end
  end
  if has(S, 'nesting_box') and not S.over then draw(S, 1) end
end

local function hit_ally(S, l, n)
  local a = S.allies[l]
  if (a.torn or 0) > 0 then n = n * 3 // 2 end
  a.hp = a.hp - n
  if a.hp <= 0 and has(S, 'paw_print') and not S.paw_used then
    S.paw_used = true; a.hp = 1
    log(S, 'The Paw Print holds ' .. a.name .. ' at 1.')
  end
  fx(S, { k = 'ally', l = l, n = n, dead = a.hp <= 0 })
  if (a.burn_hit or 0) > 0 and n > 0 then burn_add(S, a.burn_hit) end
  if a.hp <= 0 then ally_leaves(S, l) end
end

-- the foe an ally in lane l strikes: across, through an open lane the boss, or else the nearest (left first)
function C.strike_target(S, l)
  if S.foes[l] then return foe_guard(S, l) end
  local b = C.behind(S, l)
  if b then
    local g = foe_guard(S, l)
    return S.foes[g] and g or b
  end
  for d = 1, 2 do
    if l - d >= 1 and S.foes[l - d] then return foe_guard(S, l - d) end
    if l + d <= 3 and S.foes[l + d] then return foe_guard(S, l + d) end
  end
  return nil
end

local function strike(S, l)
  local a = S.allies[l]
  if not a or S.over then return end
  local targets = {}
  local fv = C.fervor(S)
  if a.sweep or (a.fervor_sweep and fv) then
    targets = reachable(S)
  else
    targets[1] = C.strike_target(S, l)
  end
  for _, t in ipairs(targets) do
    local f = S.foes[t]
    if f and S.allies[l] == a and not S.over then
      local n = a.atk + ((a.fervor_atk and fv) and a.fervor_atk or 0) + (has(S, 'falconers_glove') and 1 or 0)
      if (a.pack_atk or 0) > 0 then for m = 1, 3 do if m ~= l and S.allies[m] then n = n + a.pack_atk end end end
      local dealt, blocked = hit_foe(S, t, n)
      log(S, a.name .. ' strikes ' .. f.name .. ' for ' .. dealt .. why_less(blocked, false))
      if (a.blotstrike or 0) > 0 and S.foes[t] == f and not f.noblot then blot_foe(S, t, a.blotstrike) end
      if (a.fadestrike or 0) > 0 and S.foes[t] == f then f.faded = f.faded + a.fadestrike end
      if (a.lifestrike or 0) > 0 then heal(S, a.lifestrike, a.name) end
      if f.barbed > 0 and S.allies[l] then hit_ally(S, l, f.barbed) end
    end
  end
end

local function allies_strike(S, ignore_wet)
  for l = 1, 3 do
    local a = S.allies[l]
    if a and (ignore_wet or not a.wet) then strike(S, l) end
    if S.over then return end
  end
end
C.allies_strike = allies_strike

------------------------------------------------------------------ allies
-- keyword numbers of the 1.0 cards, copied onto the ally when it is played (absent: none)
local MORE_KW = { 'healturn', 'fadestrike', 'lifestrike', 'pack_atk', 'spellward', 'giveturn', 'freespell', 'burn_hit',
                  'palimp_draw', 'carrion', 'lw_ink', 'lw_hit', 'lw_lose', 'lw_blot1' }
local function place(S, l, key, card)
  local d = D.def(card or key)
  if S.allies[l] then ally_leaves(S, l, ' is overwritten.', true) end
  S.seq = S.seq + 1
  local kw = d.kw or {}
  local first = card and not S.ally_played                -- the first ally you play this fight
  if card then S.ally_played = true end
  local swift = kw.swift or (card and C.charm(S, 'wild_hunt') > 0) or (key == 'kit' and trait(S, 'thistle'))
    or (first and has(S, 'heralds_horn'))
  local a = { uid = S.seq, key = key, name = d.name, card = card or false, atk = d.atk, hp = d.hp, max = d.hp,
              wet = not swift, guard = kw.guard or false, barbed = kw.barbed or 0, flourish = kw.flourish or 0,
              lion = kw.lion or false, lastword = kw.lastword or 0, sweep = kw.sweep or false, blot = 0,
              blotstrike = kw.blotstrike or 0, fervor_atk = kw.fervor_atk or false, fervor_sweep = kw.fervor_sweep or false,
              lw_ward = kw.lw_ward or 0, lw_burn = kw.lw_burn or 0, lw_blot = kw.lw_blot or 0, phoenix = kw.phoenix or false,
              owl = kw.owl or false, owl_bonus = 0, drawturn = kw.drawturn or 0, palimp_grow = kw.palimp_grow or 0 }
  for _, k in ipairs(MORE_KW) do if kw[k] then a[k] = kw[k] end end
  local hr = C.charm(S, 'heraldry')
  if card and hr > 0 then a.atk = a.atk + hr; a.hp = a.hp + hr; a.max = a.max + hr end
  if has(S, 'brass_clasp') then a.hp = a.hp + 2; a.max = a.max + 2 end
  if first and has(S, 'beetle_brooch') then a.atk = a.atk + 2; a.hp = a.hp + 2; a.max = a.max + 2 end
  if has(S, 'thorn_ring') then a.barbed = a.barbed + 1 end
  if card and has(S, 'golden_bough') then a.flourish = a.flourish + 1 end
  a.barbed = a.barbed + charm_n(S, 'thicket')
  S.allies[l] = a
  return a
end

------------------------------------------------------------------ setup
-- the next move: random among the foe's moves, never the same move twice in a row; the Questing
-- Beast always charges the turn after it aims, and the Green Man summons only into a free lane
function roll_intent(S, f)
  if f.down then f.intent = { k = 'down' } return end
  local p = D.FOES[f.key].pattern
  local pick = nil
  if f.aim then
    for i, e in ipairs(p) do if e.k == 'charge' then pick = i end end
  end
  -- a boss that stands bare calls for help first, but never twice in a row
  if not pick and f.back and #free_lanes(S) >= 2 then
    for i, e in ipairs(p) do if e.k == 'summon' and i ~= f.last then pick = i end end
  end
  if not pick then
    local free = #free_lanes(S) > 0
    local opts = {}
    for i, e in ipairs(p) do
      local ok = e.k ~= 'charge' and not (e.k == 'summon' and not free)
      if ok and #p > 1 and i == f.last then ok = false end
      if ok and f.back and S.turn == 0 and e.volley then ok = false end      -- no boss opens with a Volley
      if ok then opts[#opts + 1] = i end
    end
    if #opts == 0 then for i, e in ipairs(p) do if e.k ~= 'charge' and e.k ~= 'summon' then opts[#opts + 1] = i end end end
    if #opts == 0 then opts = { 1 } end
    pick = opts[R.int(S.rng, 1, #opts)]
  end
  f.last = pick
  f.intent = deepcopy(p[pick])
  local it = f.intent
  if it.k == 'charge' then it.lane = f.aim or 2
  elseif f.back and it.dmg and not it.volley and not it.pierce then
    -- a boss strikes at a lane it has picked; a head of the Wyvern reaches the two lanes beside it
    local a, b = 1, 3
    if S.foes[4] and S.foes[5] then if f.back == 4 then b = 2 else a = 2 end end
    it.lane = R.int(S.rng, a, b)
  end
end

C._roll = roll_intent   -- for the tests

function new_foe(S, k, hp)
  local fd = D.FOES[k]
  hp = hp or (fd.hp + R.int(S.rng, -2, 2))
  if hp < 4 then hp = fd.hp end
  if ch(S, 'thick_hides') then hp = (hp * 115 + 99) // 100 end
  local f = { key = k, name = fd.name, hp = hp, max = hp, block = 0, atk = fd.atk or 0, barbed = fd.barbed or 0,
              dash = fd.dash or false, guard = fd.guard or false, blot = 0, faded = 0, torn = 0, gilded = 0,
              boss = fd.boss or false, elite = fd.elite or false, escape = fd.escape or false,
              gild_half = fd.gild_half or false, gild_done = false, aim = false,
              last = nil, spellhalf = fd.spellhalf or false, hop = fd.hop or false, split = fd.split or false,
              noblot = fd.noblot or false, twin = fd.twin or false, back = false, down = false, art = false,
              phase2 = fd.phase2 or false, rage = fd.rage or 0, summoned = false }
  if k == 'unwriter' and ch(S, 'second_author') then f.phase2 = 'editor' end
  if has(S, 'cracked_lens') then f.torn = 3 end
  if S.met then S.met[k] = true end                         -- for the Bestiary
  return f
end

-- a foe called into lane m by f: one named in it.foe, or one of the list it.kin
local function call_foe(S, f, it, m)
  local key, hp, lost = it.foe, it.hp, nil
  if it.kin then key = it.kin[R.int(S.rng, 1, #it.kin)] end
  if key == 'vol2' then key = D.VOL2_COMMONS[R.int(S.rng, 1, #D.VOL2_COMMONS)]; hp = D.FOES[key].hp * (it.pct or 67) // 100
  elseif key == 'slain' then
    local pool = S.index_pool
    key = (#pool > 0) and pool[R.int(S.rng, 1, #pool)] or 'inkling'
    hp = math.max(4, D.FOES[key].hp // 3)
  elseif key == 'blank' then
    -- an ally of yours that fell in this fight; a Small Drip once there is none left
    if S.lost and #S.lost > 0 then lost = table.remove(S.lost, R.int(S.rng, 1, #S.lost)) else key = 'drip_small' end
  end
  local g = new_foe(S, key, hp)
  if lost then
    local fd = D.FOES.blank
    g.name = 'Blank ' .. lost.name
    g.art = 'blank_' .. lost.key
    g.atk = math.max(fd.atk, math.min(fd.atk * 3, lost.atk))
    g.hp = math.max(fd.hp, math.min(fd.hp * 3, lost.hp)); g.max = g.hp
  end
  g.summoned = true
  S.foes[m] = g
  roll_intent(S, g)
  fx(S, { k = 'foe', l = m, summon = true })
  log(S, f.name .. (lost and ' writes ' or ' calls ') .. g.name .. ' into the ' .. LANE[m] .. ' lane.')
  return g
end

-- opts: deck (list of { key, up }), foes (3 keys or false), seed, hero ({ hp, max }), relics (set),
-- vials (list), kind ('skirmish' | 'elite' | 'boss' | 'duel' | 'practice'), name
function C.new(opts)
  local S = { turn = 0, over = nil, seq = 0, rng = R.new(opts.seed), log = {}, charms = {}, charmcards = {},
              relics = deepcopy(opts.relics or {}), vials = deepcopy(opts.vials or {}), kind = opts.kind or 'practice',
              enc = opts.name or '', stolen = 0, smudged = 0, pumice_used = false, wax_used = false, stylus = false,
              slain = {}, index_pool = deepcopy(opts.slain or {}), tax_next = 0, errata_next = 0, strike_next = false,
              last_spell = false, fallen = { foe = {}, ally = {} },
              hero = { key = opts.hero_key or D.HERO.key, hp = opts.hero and opts.hero.hp or D.HERO.hp, max = opts.hero and opts.hero.max or D.HERO.hp,
                       ward = 0, ink = 0, inkmax = 5, power = false, faded = 0, blot = 0 },
              ch = opts.ch or nil, found_leaf = 0, spells_fight = 0, maxspells = 0,
              charmn = {}, burn = 0, spells_turn = 0, myturn = false, erased_n = 0, ink_next = 0, free_spell = false,
              draw = {}, hand = {}, discard = {}, erased = {}, met = {}, foes = { false, false, false, false, false }, allies = { false, false, false } }
  for _, c in ipairs(opts.deck) do
    local key, up = c, false
    if type(c) == 'table' then key, up = c.key, c.up end
    S.draw[#S.draw + 1] = newcard(S, key, up)
  end
  R.shuffle(S.rng, S.draw)
  for l = 1, ALL do
    local k = opts.foes[l]
    if k then
      S.foes[l] = new_foe(S, k)
      if l > 3 then S.foes[l].back = l elseif opts.foes[4] then S.foes[l].summoned = true end
    end
  end
  for l = 1, ALL do if S.foes[l] then roll_intent(S, S.foes[l]) end end
  S.ink_bonus = 0
  for _, k in ipairs(D.INK_RELICS) do if has(S, k) then S.ink_bonus = S.ink_bonus + 1 end end
  -- Fierce Margins: each elite has one of three buffs
  if ch(S, 'fierce_margins') then
    for l = 1, 3 do
      local f = S.foes[l]
      if f and f.elite then
        local r = R.int(S.rng, 1, 3)
        if r == 1 then f.gilded = f.gilded + 2 elseif r == 2 then f.barbed = f.barbed + 3 else f.hp = f.hp * 5 // 4; f.max = f.hp end
        log(S, f.name .. ' is fiercer: ' .. ({ 'Gilded 2', 'Barbed 3', 'a quarter more health' })[r] .. '.')
      end
    end
  end
  for l = 1, ALL do
    local f = S.foes[l]
    if f then
      if has(S, 'oak_gall') and not f.noblot then f.blot = f.blot + 2 end
      if has(S, 'silver_bell') and (f.elite or f.boss) then f.faded = f.faded + 2 end
    end
  end
  S.hero.inkmax = 5 + S.ink_bonus
  if has(S, 'silver_stylus') then S.stylus = true end
  C.start_turn(S)
  if has(S, 'bookweight') then S.hero.ward = S.hero.ward + 6; log(S, 'The Bookweight gives 6 Ward.') end
  if has(S, 'overgrown_page') then place(S, 1, 'kit', nil); place(S, 3, 'kit', nil)
  end
  if has(S, 'tin_whistle') then place(S, 2, 'kit', nil) end
  return S
end

function C.start_turn(S)
  local h = S.hero
  S.turn = S.turn + 1
  -- blots of the fallen fade once the turn after their fall has ended
  for _, side in ipairs({ 'foe', 'ally' }) do
    for l = 1, 3 do
      local m = S.fallen and S.fallen[side][l]
      if m and m.t < S.turn - 1 then S.fallen[side][l] = nil end
    end
  end
  -- Ward ends as your turn starts (Sir Escargot keeps half; Bulwark keeps it all)
  if not S.charms.bulwark then h.ward = trait(S, 'escargot') and h.ward // 2 or 0 end
  if (S.ward_next or 0) > 0 then h.ward = h.ward + S.ward_next; log(S, 'The Vigil gives ' .. S.ward_next .. ' Ward.'); S.ward_next = 0 end
  -- Burn: damage to each foe, then it ends (Wildfire: half of it stays)
  if (S.burn or 0) > 0 then
    local b = S.burn
    S.burn = C.charm(S, 'wildfire') > 0 and b // 2 or 0
    for l = 1, ALL do
      local f = S.foes[l]
      if f and not f.down and not S.over then
        local dealt = hit_foe(S, l, b)
        log(S, f.name .. ' burns for ' .. dealt .. '.')
      end
    end
    if S.over then return end
  end
  if h.blot > 0 then hurt_hero(S, h.blot, true); h.blot = h.blot - 1 end
  if S.over then return end
  for l = 1, 3 do
    local a = S.allies[l]
    if a then
      if a.blot > 0 then local b = a.blot; a.blot = b - 1; hit_ally(S, l, b) end
      a = S.allies[l]
      if a then
        local g = a.flourish + C.charm(S, 'greening')
        if g > 0 then a.atk = a.atk + g; a.hp = a.hp + g; a.max = a.max + g end
      end
    end
  end
  if has(S, 'ivy_crown') then
    local w = nil
    for l = 1, 3 do local a = S.allies[l]; if a and (not w or a.hp < w.hp) then w = a end end
    if w then w.atk = w.atk + 1; w.hp = w.hp + 1; w.max = w.max + 1 end
  end
  h.ink = math.min(S.turn + 1, 5) + (S.ink_bonus or 0) + (S.ink_next or 0)
  if S.turn == 1 then
    if has(S, 'inkstone') then h.ink = h.ink + 1 end
    if ch(S, 'dry_well') then h.ink = math.max(1, h.ink - 1) end
  end
  if S.turn >= 4 and has(S, 'long_quill') then h.ink = h.ink + 1 end
  S.ink_next = 0
  h.power, h.rung = false, false
  if has(S, 'monks_vow') then ward_hero(S, 4); log(S, "The Monk's Vow gives 4 Ward.") end
  S.spells_turn, S.free_spell, S.cards_turn, S.last_play, S.spare_used = 0, false, 0, nil, false
  for l = 1, 3 do local a = S.allies[l]; if a and (a.owl_bonus or 0) > 0 then a.atk = a.atk - a.owl_bonus; a.owl_bonus = 0 end end
  local n = (has(S, 'chained_tome') and 7 or 5) - (S.smudged or 0) + charm_n(S, 'folio')
  if S.turn == 1 and has(S, 'goose_feather') then n = n + 2 end
  for l = 1, 3 do local a = S.allies[l]; if a then n = n + (a.drawturn or 0) end end
  S.smudged = 0
  draw(S, math.max(0, n))
  if charm_n(S, 'cathedral') > 0 then ward_hero(S, charm_n(S, 'cathedral')); log(S, 'The Cathedral gives ' .. charm_n(S, 'cathedral') .. ' Ward.') end
  if C.charm(S, 'crimson_vow') > 0 and C.fervor(S) then
    h.ink = h.ink + C.charm(S, 'crimson_vow'); draw(S, C.charm(S, 'crimson_vow'))
    log(S, 'The Crimson Vow: ink and a card.')
  end
  -- allies and charms that give something each turn
  local st = 0
  for l = 1, 3 do
    local a = S.allies[l]
    if a then
      st = st + charm_n(S, 'standard')
      if a.healturn then heal(S, a.healturn, a.name) end
      if a.giveturn and #S.hand < HAND_MAX then S.hand[#S.hand + 1] = newcard(S, a.giveturn) end
      if a.freespell then S.free_spell = true end
    end
  end
  if st > 0 then ward_hero(S, st); log(S, 'The Standard gives ' .. st .. ' Ward.') end
  S.myturn = true
  for l = 1, 3 do local a = S.allies[l]; if a and (a.torn or 0) > 0 then a.torn = a.torn - 1 end end
  -- the Mad Abbot's curse: cards in the new hand cost 1 more for the rest of the fight
  for _ = 1, S.tax_next or 0 do
    local opts = {}
    for i, c in ipairs(S.hand) do if not D.def(c).unplayable then opts[#opts + 1] = i end end
    if #opts > 0 then
      local c = S.hand[opts[R.int(S.rng, 1, #opts)]]
      c.tax = (c.tax or 0) + 1
      log(S, D.card_name(c) .. ' is cursed: it costs 1 more this fight.')
    end
  end
  S.tax_next = 0
  -- Errata: a card in the new hand is rewritten as a Stain for the rest of the fight
  for _ = 1, S.errata_next or 0 do
    local opts = {}
    for i, c in ipairs(S.hand) do if c.key ~= 'stain' and D.def(c).type ~= 'curse' then opts[#opts + 1] = i end end
    if #opts > 0 then
      local i = opts[R.int(S.rng, 1, #opts)]
      local c = S.hand[i]
      S.erased[#S.erased + 1] = c
      S.hand[i] = newcard(S, 'stain')
      log(S, D.card_name(c) .. ' is rewritten as a Stain.')
    end
  end
  S.errata_next = 0
  -- the Codex: Proofread 2 (per copy) and draw 1 as the turn starts
  local cx = C.charm(S, 'codex')
  if cx > 0 then
    local cards = {}
    if #S.draw == 0 and #S.discard > 0 then S.draw, S.discard = S.discard, {}; R.shuffle(S.rng, S.draw) end
    for _ = 1, 2 * cx + (has(S, 'reading_stone') and 2 or 0) do if #S.draw > 0 then cards[#cards + 1] = table.remove(S.draw) end end
    if #cards > 0 then S.pending = { kind = 'proofread', cards = cards, marked = {}, after = cx } end
  end
end

------------------------------------------------------------------ playing cards
function C.cost(S, c)
  local d = D.def(c)
  if S.stylus and not d.unplayable then return 0 end
  if c.key == 'stain' and has(S, 'titivillus_sack') then return 0 end
  local cost = d.cost
  if d.fervor_cost and C.fervor(S) then cost = d.fervor_cost end
  if S.free_spell and d.type == 'spell' then cost = 0 end
  cost = cost + (c.tax or 0)
  if c.ret and c.ret == S.turn and trait(S, 'gloss') then cost = cost - 1 end      -- Marginal Notes
  return math.max(0, cost)
end

function C.playable(S, i)
  local c = S.hand[i]
  if not c then return false, 'No card.' end
  if S.over or S.pending then return false, '' end
  local d = D.def(c)
  if d.unplayable then return false, 'It cannot be played.' end
  if C.cost(S, c) > S.hero.ink then return false, 'Not enough ink.' end
  if d.target == 'ally' then
    local any = false
    for l = 1, 3 do if S.allies[l] then any = true end end
    if not any then return false, 'Needs an ally on the board.' end
  end
  if d.target == 'foe' and #reachable(S) == 0 then return false, 'No foe to target.' end
  if d.fx == 'redraft' and #S.discard == 0 then return false, 'Your discard is empty.' end
  if d.fx == 'ibid' and not S.last_play then return false, 'No spell to repeat this turn.' end
  if d.target == 'unwrite' then
    local any = false
    for _, l in ipairs(reachable(S)) do local f = S.foes[l]; if f.hp <= 15 or f.blot >= f.hp then any = true end end
    if not any then return false, 'No foe is weak enough.' end
  end
  if d.target == 'empty' then
    local any = false
    for l = 1, 3 do if not S.allies[l] then any = true end end
    if not any then return false, 'Needs an empty lane.' end
  end
  return true
end

-- where a card can be played: kind is 'foe' (lanes 1 to 3, and 4 and 5 behind them), 'ally' or 'lane'; nil for untargeted cards
function C.targets(S, i)
  local d = D.def(S.hand[i])
  return C.targets_for(S, d.target)
end
function C.targets_for(S, target)
  local out = {}
  for _, l in ipairs((target == 'foe' or target == 'unwrite') and reachable(S) or {}) do
    if target == 'foe' or S.foes[l].hp <= 15 or S.foes[l].blot >= S.foes[l].hp then out[l] = true end
  end
  for l = 1, 3 do
    if target == 'ally' and S.allies[l] then out[l] = true end
    if target == 'lane' then out[l] = true end
    if target == 'empty' and not S.allies[l] then out[l] = true end
  end
  if target == 'none' or target == nil then return nil end
  return out, (target == 'empty' and 'lane') or (target == 'unwrite' and 'foe') or target
end

local function ward(S, n) S.hero.ward = S.hero.ward + n; fx(S, { k = 'hero', ward = n }) end
function ward_hero(S, n) ward(S, n) end
function burn_add(S, n) if has(S, 'ember_jar') then n = n + 2 end S.burn = (S.burn or 0) + n; log(S, 'Burn ' .. S.burn .. ' waits for your next turn.') end
function blot_foe(S, l, n)
  local f = S.foes[l]
  if not f or f.down then return end
  if f.noblot then log(S, f.name .. ' is all ink: Blot does not stick.') return end
  f.blot = f.blot + n + (has(S, 'black_feather') and 1 or 0)
end
function blot_all(S, n)
  for _, l in ipairs(reachable(S)) do blot_foe(S, l, n) end
  log(S, (has_boss(S) and not C.behind_open(S) and 'Every foe in a lane takes ' or 'Every foe takes ') .. n .. ' Blot.')
end
-- is anything behind the lanes within reach
function C.behind_open(S) return C.reach(S, 4) or C.reach(S, 5) end
-- every foe in a lane, and the boss if a lane stood open when it began
local function deal_all(S, n, what)
  for _, l in ipairs(reachable(S)) do
    local f = S.foes[l]
    if f and not S.over then
      local m = f.spellhalf and n // 2 or n
      local dealt = hit_foe(S, l, m)
      log(S, what .. ' hits ' .. f.name .. ' for ' .. dealt .. '.')
    end
  end
end
function random_foe(S)
  local ls = reachable(S)
  return #ls > 0 and ls[R.int(S.rng, 1, #ls)] or nil
end
local function lose_hp(S, n, what)
  hurt_hero(S, n, true)
  log(S, what .. ': you lose ' .. n .. ' health.')
end
local function proofread(S, n, after)
  local cards = {}
  if #S.draw == 0 and #S.discard > 0 then S.draw, S.discard = S.discard, {}; R.shuffle(S.rng, S.draw) end
  for _ = 1, math.min(8, n + (has(S, 'reading_stone') and 2 or 0)) do if #S.draw > 0 then cards[#cards + 1] = table.remove(S.draw) end end
  if #cards > 0 then S.pending = { kind = 'proofread', cards = cards, marked = {}, after = after or 0 }
  elseif (after or 0) > 0 then draw(S, after) end
end
C.proofread = proofread
-- Palimpsest: whenever you Erase a card
function on_erase(S)
  local v = charm_n(S, 'vellum')
  if v > 0 and not S.over then
    ward(S, v)
    deal_all(S, 2 * C.charm(S, 'vellum'), 'Vellum')
  end
  if has(S, 'palimpsest_strip') and not S.over then ward(S, 3) end
  for l = 1, 3 do
    local a = S.allies[l]
    if a and a.palimp_draw and not S.over then draw(S, a.palimp_draw) end
    if a and (a.palimp_grow or 0) > 0 then a.atk = a.atk + a.palimp_grow; a.hp = a.hp + a.palimp_grow; a.max = a.max + a.palimp_grow end
  end
end

local FX = {}
function FX.strike(S, l, d)
  local n = d.n
  if d.ckey == 'strike' and has(S, 'sharpened_nib') then n = n + 3 end
  local faded = S.hero.faded > 0
  if faded then n = n * 3 // 4 end
  attack_foe(S, l, n, d.name .. (d.plus and '+' or ''), faded)
end
function FX.ward(S, l, d) ward(S, d.n + ((d.ckey == 'parry' and has(S, 'thick_parchment')) and 3 or 0)) end
function FX.candle(S, l, d) proofread(S, d.n, 1) end
function FX.redraft(S)
  S.pending = { kind = 'redraft' }
end
function FX.shield_wall(S, l, d)
  ward(S, d.n)
  for k = 1, 3 do local a = S.allies[k]; if a and a.guard then a.hp = a.hp + 2; a.max = a.max + 2 end end
end
function FX.gild(S, l, d)
  local a = S.allies[l]
  a.atk = a.atk + d.n; a.hp = a.hp + d.n; a.max = a.max + d.n
  ward(S, 4)
end
function FX.warren(S)
  local n = 0
  for l = 1, 3 do if not S.allies[l] then place(S, l, 'kit', nil); n = n + 1 end end
  log(S, n == 1 and 'A Kit runs in.' or (n .. ' Kits run in.'))
end
function FX.bramble(S, l, d)
  local a = S.allies[l]
  a.hp = a.hp + d.n; a.max = a.max + d.n; a.barbed = a.barbed + 3
end
function FX.burrow(S, l, d)
  local a = S.allies[l]
  S.allies[l] = false
  if a.card then
    if #S.hand < HAND_MAX then S.hand[#S.hand + 1] = a.card else S.discard[#S.discard + 1] = a.card end
  end
  log(S, a.name .. ' burrows back to your hand.')
  ward(S, d.n)
end
function FX.stampede(S) allies_strike(S, true) end
local function nm(d) return d.name .. (d.plus and '+' or '') end
local function gloss(S) return (S.spells_turn or 0) >= 2 end          -- this spell is already counted
function FX.ink(S, l, d) S.hero.ink = S.hero.ink + d.n; log(S, nm(d) .. ': ' .. d.n .. ' ink.') end
function FX.draw(S, l, d) draw(S, d.n) end
function FX.strike_draw(S, l, d) FX.strike(S, l, d); draw(S, 1) end
function FX.bastion(S, l, d)
  local g = false
  for k = 1, 3 do if S.allies[k] and S.allies[k].guard then g = true end end
  ward(S, g and d.m or d.n)
end
function FX.strike_ward(S, l, d) FX.strike(S, l, d); ward(S, d.m) end
function FX.illumine(S, l, d)
  local a = S.allies[l]
  a.atk = a.atk + d.n; a.hp = a.hp + d.n; a.max = a.max + d.n
end
function FX.oath(S, l, d)
  local n = 0
  for k = 1, 3 do if S.allies[k] and S.allies[k].guard then n = n + 1 end end
  ward(S, n * d.n)
end
function FX.illumine_all(S, l, d)
  for k = 1, 3 do local a = S.allies[k]; if a then a.atk = a.atk + d.n; a.hp = a.hp + d.n; a.max = a.max + d.n end end
  ward(S, d.m)
end
function FX.sun_disk(S, l, d) attack_foe(S, l, S.hero.ward, nm(d), false) end
function FX.pack_strike(S, l, d)
  local n = 0
  for k = 1, 3 do if S.allies[k] then n = n + 1 end end
  if n > 0 then attack_foe(S, l, n * d.n, nm(d), false) else log(S, nm(d) .. ' finds no allies to rally.') end
end
function FX.moss(S, l, d) local a = S.allies[l]; a.flourish = a.flourish + d.n end
function FX.fade(S, l, d)
  local t = foe_guard(S, l)
  local f = S.foes[t]
  if f then f.faded = f.faded + d.n; log(S, f.name .. ' is Faded ' .. d.n .. '.') end
end
function FX.bloom(S, l, d)
  for k = 1, 3 do local a = S.allies[k]; if a then a.atk = a.atk + d.n; a.hp = a.hp + d.n; a.max = a.max + d.n end end
end
function FX.scorch(S, l, d) deal_all(S, d.n, nm(d)) end
function FX.bloodlet(S, l, d) lose_hp(S, d.m, nm(d)); S.hero.ink = S.hero.ink + d.n end
function FX.underline(S, l, d)
  local n = C.fervor(S) and d.m or d.n
  if S.hero.faded > 0 then n = n * 3 // 4 end
  attack_foe(S, l, n, nm(d), S.hero.faded > 0)
end
function FX.rubric(S, l, d) FX.strike(S, l, d); burn_add(S, d.m) end
function FX.burn(S, l, d) burn_add(S, d.n) end
function FX.red_ruling(S, l, d) FX.strike(S, l, d); lose_hp(S, d.m, nm(d)) end
function FX.martyr(S, l, d) lose_hp(S, d.m, nm(d)); draw(S, d.n) end
function FX.fire_line(S, l, d) deal_all(S, C.fervor(S) and d.m or d.n, nm(d)) end
function FX.footnote(S, l, d) draw(S, gloss(S) and d.m or d.n) end
function FX.quill_jab(S, l, d)
  FX.strike(S, l, d)
  if gloss(S) and not S.over then FX.strike(S, l, d) end
end
function FX.skim(S, l, d) proofread(S, d.n, 1) end
function FX.cross_ref(S, l, d)
  draw(S, d.n)
  if gloss(S) then S.hero.ink = S.hero.ink + 1; log(S, nm(d) .. ', Gloss: 1 ink.') end
end
function FX.double_entry(S, l, d)
  for _ = 1, gloss(S) and 3 or 2 do if not S.over then FX.strike(S, l, d) end end
end
function FX.recopy(S) if #S.hand > 0 then S.pending = { kind = 'pick_hand', mode = 'copy' } end end
function FX.quick_study(S) draw(S, 1); S.free_spell = 'next' end
function FX.rhetoric(S, l, d)
  local n = S.spells_turn * d.n
  if S.hero.faded > 0 then n = n * 3 // 4 end
  attack_foe(S, l, n, nm(d), S.hero.faded > 0)
end
function FX.riddle(S, l, d) draw(S, d.n); S.ink_next = (S.ink_next or 0) + 1 end
function FX.blot(S, l, d)
  local t = foe_guard(S, l)
  blot_foe(S, t, d.n)
  if S.foes[t] and not S.foes[t].noblot then log(S, S.foes[t].name .. ' takes ' .. d.n .. ' Blot.') end
end
function FX.pumice(S, l, d)
  FX.strike(S, l, d)
  if #S.hand > 0 then S.pending = { kind = 'pick_hand', mode = 'erase' } end
end
function FX.smear(S, l, d)
  FX.strike(S, l, d)
  local t = foe_guard(S, l)
  if S.foes[t] then blot_foe(S, t, d.m) end
end
function FX.blot_all(S, l, d) blot_all(S, d.n) end
function FX.scrape_clean(S, l, d)
  if #S.hand > 0 then S.pending = { kind = 'pick_hand', mode = 'erase', after = d.n } else draw(S, d.n) end
end
function FX.spread(S, l, d)
  local t = foe_guard(S, l)
  local f = S.foes[t]
  if f and not f.noblot then f.blot = f.blot * 2; log(S, f.name .. "'s Blot doubles to " .. f.blot .. '.') end
end
function FX.decay(S, l, d)
  local t = foe_guard(S, l)
  local f = S.foes[t]
  if f then attack_foe(S, t, f.blot * d.n, nm(d), false) end
end
function FX.unwrite(S, l, d)
  local f = S.foes[l]
  if f then
    log(S, nm(d) .. ' scrapes ' .. f.name .. ' off the page.')
    f.hp = 0
    fx(S, { k = 'foe', l = l, n = 0, dead = true })
    foe_dies(S, l)
  end
end

------------------------------------------------------------------ effects of the 1.0 cards
-- damage from a card, after Faded
local function mine(S, n) return S.hero.faded > 0 and n * 3 // 4 or n end
local function hitf(S, l, n, d) attack_foe(S, l, mine(S, n), nm(d), S.hero.faded > 0) end
-- the same, and whether it blotted out the foe it landed on
local function hit_kill(S, l, n, d)
  local f = S.foes[foe_guard(S, l)]
  hitf(S, l, n, d)
  return f and f.hp <= 0 or false
end
local function grow(a, x, y) a.atk = a.atk + x; a.hp = a.hp + y; a.max = a.max + y end
local function count_allies(S) local n = 0 for k = 1, 3 do if S.allies[k] then n = n + 1 end end return n end
local function kits(S, but)
  local n = 0
  for l = 1, 3 do if l ~= but and not S.allies[l] then place(S, l, 'kit', nil); n = n + 1 end end
  if n > 0 then log(S, n == 1 and 'A Kit runs in.' or (n .. ' Kits run in.')) end
end
local function fade(S, l, n)
  local f = S.foes[foe_guard(S, l)]
  if f then f.faded = f.faded + n; log(S, f.name .. ' is Faded ' .. n .. '.') end
end
local function tear(S, l, n)
  local f = S.foes[foe_guard(S, l)]
  if f then f.torn = f.torn + n; log(S, f.name .. ' is Torn ' .. n .. '.') end
end
local function find_leaf(S, n, what) S.found_leaf = (S.found_leaf or 0) + n; log(S, what .. ': you find ' .. n .. ' leaf.') end

function FX.ward_draw(S, l, d) ward(S, d.n); draw(S, 1) end
function FX.tilt(S, l, d) hitf(S, l, S.hero.ward > 0 and d.m or d.n, d) end
function FX.heal(S, l, d) heal(S, d.n, nm(d)) end
function FX.phalanx(S, l, d) local a = S.allies[l]; a.guard = true; grow(a, 0, d.n) end
function FX.vigil(S, l, d) ward(S, d.n); S.ward_next = (S.ward_next or 0) + d.n end
function FX.tithe(S, l, d) if hit_kill(S, l, d.n, d) then find_leaf(S, d.m, nm(d)) end end
function FX.crozier(S, l, d) fade(S, l, d.n); ward(S, d.m) end
function FX.acorn(S, l, d) local a = place(S, l, 'kit', nil); a.flourish = a.flourish + d.n; log(S, 'A Kit runs in with Flourish ' .. d.n .. '.') end
function FX.bite(S, l, d)
  local b = nil
  for k = 1, 3 do local a = S.allies[k]; if a and (not b or a.atk > S.allies[b].atk) then b = k end end
  if b then strike(S, b) else log(S, nm(d) .. ' finds no ally to strike.') end
end
function FX.pack_ward(S, l, d) ward(S, d.n * count_allies(S)) end
function FX.torn(S, l, d) tear(S, l, d.n) end
function FX.mend(S, l, d) local a = S.allies[l]; a.hp = a.max; grow(a, d.n, d.n) end
function FX.graft(S, l, d) local a = S.allies[l]; a.atk = a.atk + d.n; a.owl_bonus = (a.owl_bonus or 0) + d.n end
function FX.overgrowth(S, l, d) local a = S.allies[l]; a.atk = a.atk * 2; a.hp = a.hp * 2; a.max = a.max * 2; log(S, a.name .. ' doubles in size.') end
function FX.flint(S, l, d) for _ = 1, d.m do local t = random_foe(S); if t and not S.over then hitf(S, t, d.n, d) end end end
function FX.sear(S, l, d) hitf(S, l, d.n, d); tear(S, l, d.m) end
function FX.cauterize(S, l, d) ward(S, C.fervor(S) and d.m or d.n) end
function FX.fever(S, l, d)
  lose_hp(S, d.m, nm(d))
  for k = 1, 3 do local a = S.allies[k]; if a then a.atk = a.atk + d.n; a.owl_bonus = (a.owl_bonus or 0) + d.n end end
end
function FX.stoke(S, l, d) burn_add(S, d.n); S.burn = S.burn * 2; log(S, 'Your Burn doubles to ' .. S.burn .. '.') end
function FX.hellmouth(S, l, d) if hit_kill(S, l, d.n, d) then S.hero.ink = S.hero.ink + d.m; log(S, nm(d) .. ' is fed: ' .. d.m .. ' ink.') end end
function FX.contrition(S, l, d) heal(S, C.fervor(S) and d.m or d.n, nm(d)) end
function FX.asterisk(S, l, d) hitf(S, l, d.n, d); if gloss(S) then draw(S, d.m) end end
function FX.bookplate(S, l, d) ward(S, gloss(S) and d.m or d.n) end
function FX.tally(S, l, d) hitf(S, l, d.n * #S.hand, d) end
function FX.fresh_sheet(S, l, d)
  local n = #S.hand
  for _, c in ipairs(S.hand) do S.discard[#S.discard + 1] = c end
  S.hand = {}
  draw(S, n + d.n)
end
function FX.rebuttal(S, l, d) hitf(S, l, d.n, d); if gloss(S) then fade(S, l, d.m) end end
function FX.draw_to(S, l, d) draw(S, math.max(0, d.n - #S.hand)) end
function FX.fair_copy(S, l, d)
  local a = S.allies[l]
  local c = newcard(S, a.key, a.card and a.card.up or false)
  c.tax = -(D.def(c).cost)
  if #S.hand < HAND_MAX then S.hand[#S.hand + 1] = c; log(S, 'A copy of ' .. a.name .. ' joins your hand.') end
end
function FX.magnum_opus(S, l, d) hitf(S, l, d.n * (S.spells_fight or 1), d) end
function FX.soot(S, l, d) blot_all(S, d.n); ward(S, d.m) end
function FX.blackletter(S, l, d) local f = S.foes[foe_guard(S, l)]; hitf(S, l, (f and f.blot > 0) and d.m or d.n, d) end
function FX.crumple(S, l, d)
  ward(S, d.n)
  if #S.hand > 0 then S.pending = { kind = 'pick_hand', mode = 'erase' } end
end
function FX.evil_eye(S, l, d) fade(S, l, d.n); tear(S, l, d.m) end
function FX.shroud(S, l, d) local f = S.foes[foe_guard(S, l)]; ward(S, (f and f.blot or 0) + d.m) end
function FX.bleed(S, l, d)
  local t = foe_guard(S, l)
  blot_foe(S, t, d.n)
  local f = S.foes[t]
  if f and f.blot > 0 then
    for _, k in ipairs(reachable(S)) do if k ~= t then blot_foe(S, k, f.blot) end end
    log(S, 'The Blot of ' .. f.name .. ' bleeds through: ' .. f.blot .. '.')
  end
end
function FX.black_page(S, l, d)
  local n = #S.hand
  local hand = S.hand
  S.hand = {}
  for _, c in ipairs(hand) do erase(S, c) end
  if n > 0 then deal_all(S, mine(S, d.n * n), nm(d)) end
end
function FX.blotter(S, l, d)
  ward(S, d.n)
  local keep, out = {}, {}
  for _, c in ipairs(S.hand) do if c.key == 'stain' then out[#out + 1] = c else keep[#keep + 1] = c end end
  S.hand = keep
  for _, c in ipairs(out) do erase(S, c) end
  if #out > 0 then log(S, nm(d) .. ' lifts ' .. #out .. (#out == 1 and ' Stain.' or ' Stains.')) end
end
function FX.hourglass(S, l, d) draw(S, 1); S.ink_next = (S.ink_next or 0) + d.n end
function FX.almanac(S, l, d) proofread(S, d.n, d.m) end
function FX.ouroboros(S, l, d)
  for _, c in ipairs(S.discard) do S.draw[#S.draw + 1] = c end
  S.discard = {}
  R.shuffle(S.rng, S.draw)
  draw(S, d.n)
end
-- Ibid: the last spell of this turn again, at the same lane (or the nearest foe or ally if it is gone)
function FX.ibid(S, l, d)
  local p = S.last_play
  if not p then return end
  local e = D.def({ key = p.key, up = p.up })
  local lane = p.lane
  if lane then
    local side = (e.target == 'ally') and S.allies or S.foes
    if e.target == 'empty' then side = nil end
    if side == S.foes then if not C.reach(S, lane) then lane = reachable(S)[1] end
    elseif side and not side[lane] then lane = nil for k = 1, 3 do if side[k] then lane = lane or k end end end
    if e.target == 'empty' and S.allies[lane] then lane = nil for k = 1, 3 do if not S.allies[k] then lane = lane or k end end end
    if e.target == 'unwrite' and lane and not (C.targets_for(S, 'unwrite') or {})[lane] then lane = nil end
    if not lane then log(S, nm(d) .. ' finds nothing left to repeat on.') return end
  end
  log(S, nm(d) .. ' repeats ' .. nm(e) .. '.')
  FX[e.fx](S, lane, e)
end

-- the First Words of the 1.0 allies
local FW = {}
function FW.fetch(S, l, d)
  if #S.hand >= HAND_MAX then return end
  for i = #S.draw, 1, -1 do
    if D.def(S.draw[i]).type == 'ally' then
      local c = table.remove(S.draw, i)
      S.hand[#S.hand + 1] = c
      log(S, d.name .. ' calls ' .. D.card_name(c) .. ' to your hand.')
      return
    end
  end
  log(S, d.name .. ' finds no ally in your draw pile.')
end
function FW.heal(S, l, d) heal(S, d.n, d.name) end
function FW.warren(S, l) kits(S, l) end
function FW.burn(S, l, d) burn_add(S, d.n) end
function FW.gloss_draw(S, l, d) if (S.spells_turn or 0) >= 1 then draw(S, d.n) end end
function FW.double_ward(S) if S.hero.ward > 0 then ward(S, S.hero.ward) end end
function FW.fervor_buff(S, l, d) if C.fervor(S) then grow(S.allies[l], d.n, d.n); log(S, d.name .. ' burns brighter: +' .. d.n .. '/+' .. d.n .. '.') end end
function FW.leaf(S, l, d) find_leaf(S, d.n, d.name) end
function FW.chimera(S, l, d)
  local a = S.allies[l]
  local r = R.int(S.rng, 1, 3)
  if r == 1 then a.guard = true elseif r == 2 then a.wet = false else a.barbed = a.barbed + 3 end
  log(S, d.name .. ' gains ' .. ({ 'Guard', 'Swift', 'Barbed 3' })[r] .. '.')
end
function FW.golem(S, l, d) grow(S.allies[l], S.turn * d.n, S.turn * d.n) end

local play_card
-- play the card at hand index i on lane l; what a played card sets off comes after it
function C.play(S, i, l)
  local c = S.hand[i]
  local ok, why = play_card(S, i, l)
  if ok and c and D.def(c).type ~= 'curse' and not S.over then
    S.cards_turn = (S.cards_turn or 0) + 1
    if S.cards_turn == 3 and has(S, 'unwriters_quill') then
      S.hero.ink = S.hero.ink + 1; draw(S, 1); log(S, 'The Backward Quill gives back 1 ink and a card.')
    end
    if S.cards_turn == 3 and has(S, 'wyrm_tooth') then
      local t = random_foe(S)
      if t then attack_foe(S, t, 6, 'The Wyrm Tooth', false) end
    end
    if #S.hand == 0 and has(S, 'spare_quill') and not S.spare_used and not S.over then
      S.spare_used = true
      draw(S, 2); log(S, 'The Spare Quill: you draw 2.')
    end
  end
  return ok, why
end

function play_card(S, i, l)
  local ok, why = C.playable(S, i)
  if not ok then return false, why end
  local c = S.hand[i]
  local d = D.def(c)
  local tg = C.targets(S, i)
  if tg and not tg[l] then return false, 'Choose a target.' end
  S.hero.ink = S.hero.ink - C.cost(S, c)
  if S.stylus then S.stylus = false end
  table.remove(S.hand, i)
  if S.strike_next and d.type ~= 'curse' then
    -- the Strikethrough cancels the next card: it is spent with no effect
    S.strike_next = false
    S.discard[#S.discard + 1] = c
    log(S, D.card_name(c) .. ' is struck through: no effect.')
    fx(S, { k = 'hero', note = 'Struck through' })
    return true
  end
  if d.type == 'spell' then
    S.last_spell = { fx = d.fx, n = d.n or 0, name = D.card_name(c) }
    S.spells_turn = (S.spells_turn or 0) + 1
    S.spells_fight = (S.spells_fight or 0) + 1
    S.maxspells = math.max(S.maxspells or 0, S.spells_turn)
    if S.spells_turn == 2 and C.charm(S, 'abacus') > 0 then S.hero.ink = S.hero.ink + C.charm(S, 'abacus'); log(S, 'The Abacus: 1 ink.') end
    for k = 1, 3 do local a = S.allies[k]; if a and a.spellward then ward(S, a.spellward) end end
    if S.free_spell == 'next' then S.free_spell = true elseif S.free_spell == true then S.free_spell = false end
    for k = 1, 3 do local a = S.allies[k]; if a and a.owl then a.atk = a.atk + 1; a.owl_bonus = (a.owl_bonus or 0) + 1 end end
  end
  if d.type == 'curse' then
    S.erased_n = (S.erased_n or 0) + 1
    S.erased[#S.erased + 1] = c
    on_erase(S)
    log(S, 'The ' .. d.name .. ' is erased.')
    return true
  end
  if d.type == 'ally' then
    local a = place(S, l, c.key, c)
    log(S, d.name .. ' takes the ' .. ({ 'left', 'middle', 'right' })[l] .. ' lane, ready next turn.')
    if d.fw == 'ward' then ward(S, d.n) end
    if d.fw == 'pack' then
      local n = 0
      for k = 1, 3 do if k ~= l and S.allies[k] then n = n + 1 end end
      a.atk = a.atk + n * d.n; a.hp = a.hp + n * d.n; a.max = a.max + n * d.n
    end
    if d.fw == 'rally' or d.fw == 'herd' then
      for k = 1, 3 do
        local o = S.allies[k]
        if k ~= l and o then
          o.atk = o.atk + d.n
          if d.fw == 'herd' then o.hp = o.hp + d.n; o.max = o.max + d.n end
        end
      end
    end
    if d.fw == 'imp' then
      local t = C.strike_target(S, l)
      if t then attack_foe(S, t, d.n, d.name, false) end
    end
    if d.fw == 'scorch' then deal_all(S, d.n, d.name) end
    if d.fw == 'draw' then draw(S, d.n) end
    if d.fw == 'proofread' then proofread(S, d.n, 0) end
    if FW[d.fw] then FW[d.fw](S, l, d) end
    S.myturn = true
    return true
  end
  if d.type == 'charm' then
    S.charms[d.charm] = C.charm(S, d.charm) + 1      -- charms stack (0.3.4): two Greenings are Flourish 2
    S.charmn = S.charmn or {}
    S.charmn[d.charm] = (S.charmn[d.charm] or 0) + (d.n or 1)
    S.charmcards[#S.charmcards + 1] = c
    if d.charm == 'thicket' then for k = 1, 3 do local a = S.allies[k]; if a then a.barbed = a.barbed + d.n end end end
    log(S, d.name .. ' is in effect.')
    return true
  end
  FX[d.fx](S, l, d)
  -- the Lectern: the first spell each turn happens twice (not the ones that ask you to choose)
  local lect = S.spells_turn == 1 and C.charm(S, 'lectern') > 0
  local bell = has(S, 'echo_bell') and not S.echo_used
  if d.type == 'spell' and (lect or bell) and not S.pending and not S.over then
    if not (d.target == 'foe' and not C.reach(S, l)) and not (d.target == 'ally' and not S.allies[l]) and not (d.target == 'empty' and S.allies[l]) and d.target ~= 'unwrite' then
      if not lect then S.echo_used = true end
      log(S, (lect and 'The Lectern' or 'The Echo Bell') .. ' repeats ' .. D.card_name(c) .. '.')
      FX[d.fx](S, l, d)
    end
  end
  if d.type == 'spell' and d.fx ~= 'ibid' then S.last_play = { key = c.key, up = c.up, lane = l } end
  -- Commentary: a spell after your first this turn deals damage to a random foe
  if d.type == 'spell' and S.spells_turn >= 2 and charm_n(S, 'commentary') > 0 and not S.over then
    local t = random_foe(S)
    if t then attack_foe(S, t, charm_n(S, 'commentary'), 'Commentary', false) end
  end
  if d.erase then erase(S, c) else S.discard[#S.discard + 1] = c end
  C.after_play(S)
  return true
end

-- after anything you do on your turn: Red Wrath answers each loss of health
function C.after_play(S)
  local n = S.wrath or 0
  S.wrath = 0
  local w = charm_n(S, 'red_wrath')
  if w > 0 and n > 0 then
    for _ = 1, n do
      local t = random_foe(S)
      if t and not S.over then attack_foe(S, t, w, 'Red Wrath', false) end
    end
  end
end

-- what the hero power costs now: nothing the first time a turn with the Twice Rung Bell
function C.power_cost(S)
  if has(S, 'silent_bell') and not S.hero.rung then return 0 end
  return hero(S).power.cost
end
function C.power_ok(S)
  local p = hero(S).power
  if S.over or S.pending or S.hero.power or S.hero.ink < C.power_cost(S) then return false end
  if p.target == 'foe' then
    if #reachable(S) == 0 then return false end
  elseif p.target == 'empty' then
    local any = false
    for l = 1, 3 do if not S.allies[l] then any = true end end
    if not any then return false end
  end
  return true
end
-- the hero power; l is the lane for powers with a target
function C.power(S, l)
  if not C.power_ok(S) then return false end
  local p = hero(S).power
  local tg = C.targets_for(S, p.target)
  if tg and not tg[l] then return false end
  S.hero.ink = S.hero.ink - C.power_cost(S)
  if has(S, 'silent_bell') and not S.hero.rung then S.hero.rung = true else S.hero.power = true end      -- the bell rings twice
  local k = S.hero.key or 'escargot'
  if k == 'escargot' then ward(S, 7); log(S, 'Shell Up: 7 Ward.')
  elseif k == 'thistle' then place(S, l, 'kit', nil); log(S, 'Warren Call: a Kit runs into the ' .. ({ 'left', 'middle', 'right' })[l] .. ' lane.')
  elseif k == 'cinnabar' then attack_foe(S, l, 5, 'Red Letter', false); lose_hp(S, 1, 'Red Letter')
  elseif k == 'gloss' then ward(S, 4); log(S, 'Annotate: 4 Ward, Proofread 2, then draw 1.'); proofread(S, 2, 1)
  elseif k == 'scraper' then
    local t = foe_guard(S, l)
    blot_foe(S, t, 4)
    if S.foes[t] then S.foes[t].faded = S.foes[t].faded + 1; log(S, 'Scrape: ' .. S.foes[t].name .. ' takes 4 Blot and is Faded 1.') end
  end
  if has(S, 'bone_folder') and not S.over then ward(S, 3) end
  C.after_play(S)
  return true
end

-- the Pumice Stone: once a fight, erase a card from your hand and draw 1
function C.pumice_ok(S, i)
  return has(S, 'pumice_stone') and not S.pumice_used and not S.over and not S.pending and S.hand[i] ~= nil
end
function C.pumice(S, i)
  if not C.pumice_ok(S, i) then return false end
  local c = table.remove(S.hand, i)
  erase(S, c)
  S.pumice_used = true
  log(S, 'The Pumice Stone erases ' .. D.card_name(c) .. '.')
  draw(S, 1)
  return true
end

-- Vials
function C.vial_ok(S, slot)
  local v = S.vials[slot]
  if not v or S.over or S.pending then return false, '' end
  local vd = D.VIALS[v]
  if vd.target == 'foe' then
    if #reachable(S) == 0 then return false, 'No foe to target.' end
  elseif vd.target == 'empty' then
    local any = false
    for l = 1, 3 do if not S.allies[l] then any = true end end
    if not any then return false, 'Needs an empty lane.' end
  end
  return true
end
function C.use_vial(S, slot, l)
  if not C.vial_ok(S, slot) then return false end
  local v = S.vials[slot]
  local vd = D.VIALS[v]
  local tg = C.targets_for(S, vd.target)
  if tg and not tg[l] then return false end
  table.remove(S.vials, slot)
  if v == 'vermilion' then attack_foe(S, l, 10, vd.name, false)
  elseif v == 'gold_leaf' then ward(S, 12); log(S, vd.name .. ': 12 Ward.')
  elseif v == 'gall' then draw(S, 3); log(S, vd.name .. ': you draw 3.')
  elseif v == 'green' then place(S, l, 'sapling', nil); log(S, 'A Sapling grows in the ' .. ({ 'left', 'middle', 'right' })[l] .. ' lane.')
  elseif v == 'black' then
    local t = foe_guard(S, l)
    if S.foes[t].noblot then log(S, S.foes[t].name .. ' is already all ink: Blot does not stick.')
    else blot_foe(S, t, 8); log(S, S.foes[t].name .. ' takes 8 Blot.') end
  elseif v == 'quicksilver' then S.hero.ink = S.hero.ink + 2; log(S, 'Quicksilver: 2 ink.')
  elseif v == 'clear_water' then
    local keep, n = {}, 0
    for _, c in ipairs(S.hand) do
      if c.key == 'stain' then erase(S, c); n = n + 1 else keep[#keep + 1] = c end
    end
    S.hand = keep
    draw(S, n)
    log(S, 'Clear Water erases ' .. n .. (n == 1 and ' Stain.' or ' Stains.'))
  end
  if has(S, 'glass_stopper') then heal(S, 4, 'The Glass Stopper') end
  return true
end

-- finish a pending choice: Proofread (marked cards go to the discard, the rest back on top in
-- the same order) or Redraft (pick = the discard index to return to your hand)
function C.resolve(S, pick)
  local p = S.pending
  if not p then return end
  if p.kind == 'redraft' then
    if pick and S.discard[pick] then
      local c = table.remove(S.discard, pick)
      S.hand[#S.hand + 1] = c
      log(S, D.card_name(c) .. ' returns to your hand.')
    end
    S.pending = nil
    return
  end
  if p.kind == 'pick_hand' then
    -- Recopy (a copy of the picked card joins the hand) or Pumice and Scrape Clean (it is Erased)
    local c = pick and S.hand[pick]
    S.pending = nil
    if c then
      if p.mode == 'copy' then
        local cp = newcard(S, c.key, c.up)
        if #S.hand < HAND_MAX then S.hand[#S.hand + 1] = cp; log(S, 'A copy of ' .. D.card_name(c) .. ' joins your hand.') end
      else
        table.remove(S.hand, pick)
        log(S, D.card_name(c) .. ' is erased.')
        erase(S, c)
      end
    end
    if p.after and p.after > 0 then draw(S, p.after) end
    C.after_play(S)
    return
  end
  for k = #p.cards, 1, -1 do
    local c = p.cards[k]
    if p.marked[k] then S.discard[#S.discard + 1] = c else S.draw[#S.draw + 1] = c end
  end
  S.pending = nil
  if p.after and p.after > 0 then draw(S, p.after) end
end

------------------------------------------------------------------ the foe turn
local function guard_target(S, l)
  local across = S.allies[l]
  if across and across.guard then return l end
  local best = nil
  for _, k in ipairs({ l - 1, l + 1 }) do
    local a = k >= 1 and k <= 3 and S.allies[k]
    if a and a.guard and (not best or a.hp > S.allies[best].hp) then best = k end
  end
  if best then return best end
  if across then return l end
  return nil
end
C.guard_target = guard_target

-- one hit of n at lane l (nil = the hero only); returns nothing
local function hit_lane(S, f, fl, n, t, it)
  if t then
    local a = S.allies[t]
    local before = a.hp
    log(S, f.name .. ' hits ' .. a.name .. ' for ' .. n .. '.')
    if a.lion then ward(S, math.min(n, before)) end
    if it.blot then a.blot = a.blot + it.blot end
    local barbed = a.barbed
    hit_ally(S, t, n)
    if barbed > 0 and S.foes[fl] == f then hit_foe(S, fl, barbed) end
  else
    local lost = hurt_hero(S, n, false, true)
    if it.blot then S.hero.blot = S.hero.blot + it.blot end
    log(S, f.name .. ' hits you for ' .. lost .. '.')
    if has(S, 'crown_of_nettles') and not S.over and S.foes[fl] == f and not f.down then
      log(S, 'The Crown of Nettles stings ' .. f.name .. '.')
      hit_foe(S, fl, 6)
    end
  end
end

-- the strongest ally on the board (attack plus health), for the Corrector
local function strongest(S)
  local best, bl = -1, nil
  for m = 1, 3 do local a = S.allies[m]; if a and a.atk + a.hp > best then best, bl = a.atk + a.hp, m end end
  return bl
end

local attack_with

-- a boss that fell with more of the story in it gets up again: this is its whole turn
local function rise(S, l)
  local old = S.foes[l]
  local g = new_foe(S, old.phase2)
  g.back = old.back
  g.intent = { k = 'rise' }                                    -- its first move is picked when the phase ends
  S.foes[l] = g
  log(S, g.key == 'editor' and 'A red pen is uncapped. ' .. g.name .. ' has read enough.' or 'The ink gathers itself and stands up. ' .. g.name .. ' has come.')
  fx(S, { k = 'foe', l = l, summon = true, rise = true })
  if g.key == 'unwriter' then S.undone = S.turn end            -- from here on the page itself comes apart (ui.lua)
  for _, e in ipairs(D.FOES[g.key].pattern) do
    if e.k == 'summon' then
      local fr = free_lanes(S)
      R.shuffle(S.rng, fr)
      for i = 1, math.min(D.RISE_CALLS, #fr) do call_foe(S, g, e, fr[i]) end
      for i, q in ipairs(D.FOES[g.key].pattern) do if q.k == 'summon' then g.last = i end end
    end
  end
end

local function foe_act(S, l)
  local f = S.foes[l]
  local it = f.intent
  if f.down then rise(S, l) return end
  -- the Sciapod hops to a random open lane (or stays) before it acts
  if f.hop then
    local fr = free_lanes(S)
    fr[#fr + 1] = l
    local m = fr[R.int(S.rng, 1, #fr)]
    if m ~= l then S.foes[m], S.foes[l] = f, false; log(S, f.name .. ' hops to the ' .. ({ 'left', 'middle', 'right' })[m] .. ' lane.'); l = m end
  end
  if it.k == 'defend' then
    f.block = f.block + it.n
    fx(S, { k = 'foe', l = l, block = it.n })
    log(S, f.name .. (it.molt and ' molts: Defend ' or ' defends ') .. it.n .. '.')
    if it.cancel then S.strike_next = true; log(S, 'Your next card will be struck through.'); fx(S, { k = 'hero', note = 'Next card struck' }) end
  elseif it.k == 'gaze' then
    local t = guard_target(S, l) or S.allies[l] and l
    if not t then for m = 1, 3 do if S.allies[m] then t = m end end end
    if t then
      local a = S.allies[t]
      a.torn = (a.torn or 0) + it.n
      fx(S, { k = 'ally', l = t, note = 'Torn ' .. it.n })
      log(S, f.name .. ' gazes at ' .. a.name .. ': Torn ' .. it.n .. ', it takes half again as much damage.')
    else
      S.hero.faded = S.hero.faded + 1
      fx(S, { k = 'hero', note = 'Faded 1' })
      log(S, f.name .. ' gazes at you: Faded 1.')
    end
  elseif it.k == 'tax' then
    S.tax_next = (S.tax_next or 0) + it.n
    fx(S, { k = 'hero', note = 'Card cursed' })
    log(S, f.name .. ' curses your next hand: a card will cost 1 more.')
    if it.dmg then attack_with(S, f, l, { k = 'attack', dmg = it.dmg, lane = it.lane }) end
  elseif it.k == 'errata' then
    S.errata_next = (S.errata_next or 0) + it.n
    fx(S, { k = 'hero', note = 'Errata' })
    log(S, f.name .. ' marks an erratum: a card in your next hand becomes a Stain.')
    if it.dmg then attack_with(S, f, l, { k = 'attack', dmg = it.dmg, lane = it.lane }) end
  elseif it.k == 'erase' then
    local t = strongest(S)
    if t then
      local a = S.allies[t]
      fx(S, { k = 'ally', l = t, dead = true, n = 0 })
      ally_leaves(S, t, ' is corrected out of the page.')
    else
      attack_with(S, f, l, { k = 'attack', dmg = 10 })
    end
  elseif it.k == 'mimic' then
    -- the Leucrota answers with your last spell
    local ls = S.last_spell
    if ls and (ls.fx == 'strike') then
      log(S, f.name .. ' mimics your ' .. ls.name .. '.')
      attack_with(S, f, l, { k = 'attack', dmg = ls.n })
    elseif ls and ls.n > 0 then
      f.block = f.block + ls.n
      fx(S, { k = 'foe', l = l, block = ls.n })
      log(S, f.name .. ' mimics your ' .. ls.name .. ': Defend ' .. ls.n .. '.')
    else
      log(S, f.name .. ' has nothing to mimic and bites.')
      attack_with(S, f, l, { k = 'attack', dmg = 9 })
    end
  elseif it.k == 'grow' then
    f.atk = f.atk + it.n
    fx(S, { k = 'foe', l = l, grow = it.n })
    log(S, f.name .. ' grows.')
  elseif it.k == 'hex' then
    local n = it.stain or 1
    for _ = 1, n do
      local c = newcard(S, 'stain')
      if it.into == 'draw' then table.insert(S.draw, R.int(S.rng, 1, #S.draw + 1), c) else S.discard[#S.discard + 1] = c end
    end
    fx(S, { k = 'hero', note = n == 1 and 'Stain added' or (n .. ' Stains') })
    log(S, f.name .. ' adds ' .. (n == 1 and 'a Stain' or (n .. ' Stains')) .. ' to your ' .. (it.into == 'draw' and 'draw pile.' or 'discard.'))
  elseif it.k == 'fade' then
    S.hero.faded = S.hero.faded + it.n
    fx(S, { k = 'hero', note = 'Faded ' .. it.n })
    log(S, f.name .. ' fades your hero.')
  elseif it.k == 'summon' then
    local fr = free_lanes(S)
    local n = it.one and 1 or it.n or 3
    if #fr > n then R.shuffle(S.rng, fr); while #fr > n do table.remove(fr) end; table.sort(fr) end
    for _, m in ipairs(fr) do call_foe(S, f, it, m) end
    if #fr == 0 then                                          -- no lane left to fill
      f.block = f.block + (it.else_block or 8)
      fx(S, { k = 'foe', l = l, block = it.else_block or 8 })
      log(S, f.name .. ' finds every lane held and defends ' .. (it.else_block or 8) .. '.')
    end
  elseif it.k == 'steal' then
    S.stolen = S.stolen + it.n
    S.allies[1], S.allies[2], S.allies[3] = S.allies[3], S.allies[1], S.allies[2]
    fx(S, { k = 'hero', note = 'Leaf stolen' })
    log(S, f.name .. ' steals ' .. it.n .. ' leaf and shuffles your allies.')
  elseif it.k == 'aim' then
    f.aim = R.int(S.rng, 1, 3)
    fx(S, { k = 'foe', l = l, note = 'Aims ' .. LANE[f.aim] })
    log(S, f.name .. ' lowers its horns at the ' .. LANE[f.aim] .. ' lane.')
  elseif it.k == 'bays' then
    for _ = 1, it.smudge do
      local c = newcard(S, 'smudge')
      table.insert(S.draw, R.int(S.rng, 1, #S.draw + 1), c)
    end
    fx(S, { k = 'hero', note = it.smudge .. ' Smudges' })
    log(S, f.name .. ' bays: ' .. it.smudge .. ' Smudges in your draw pile.')
  elseif it.k == 'charge' then
    local t = it.lane or 2
    local n = it.dmg + f.gilded
    if f.faded > 0 then n = n * 3 // 4 end
    log(S, f.name .. ' charges the ' .. LANE[t] .. ' lane.')
    hit_lane(S, f, l, n, S.allies[t] and t or nil, it)
    f.aim = false
  elseif it.k == 'attack' then
    if f.dash and S.allies[l] then
      for m = 1, 3 do
        if lane_free(S, m) and not S.allies[m] then
          S.foes[m], S.foes[l] = f, false
          log(S, f.name .. ' dashes to the open lane.')
          l = m
          break
        end
      end
    end
    attack_with(S, f, l, it)
  end
  -- the Unwriter grows stronger every turn
  if f.rage > 0 and S.foes[l] == f and not f.down then f.gilded = f.gilded + f.rage end
end

function attack_with(S, f, l, it)
  local dmg = (it.vine and f.atk or it.dmg) + f.gilded
  if f.faded > 0 then dmg = dmg * 3 // 4 end
  if it.unward and S.hero.ward > 0 then
    log(S, f.name .. ' unwrites your Ward.')
    fx(S, { k = 'hero', note = 'Ward removed' })
    S.hero.ward = 0
  end
  local pierce = it.pierce
  if it.fullpierce and S.allies[1] and S.allies[2] and S.allies[3] then pierce = true end
  if it.volley then
    for m = 1, 3 do
      if S.over or S.foes[l] ~= f or f.down then break end
      hit_lane(S, f, l, dmg, S.allies[m] and m or nil, it)
    end
  else
    local at = it.lane or (l <= 3 and l) or 2                -- a boss strikes at the lane it has picked
    for _ = 1, it.hits or 1 do
      if S.over or S.foes[l] ~= f or f.down then break end
      hit_lane(S, f, l, dmg, (not pierce) and guard_target(S, at) or nil, it)
    end
  end
end

-- The end of the turn resolves one character at a time, so each effect can be followed on the
-- screen: your allies strike left to right, then each foe's Blot, then each foe acts left to
-- right. C.begin starts it, C.step resolves the next character (true) or finishes the phase
-- (false; the caller then starts the next turn). S.res.act = { 'ally' | 'foe', lane } marks the
-- character that just acted. end_phase runs all the steps at once (the preview, the bots).
function C.begin(S, keep_i)
  if S.over or S.pending or S.res then return false end
  S.myturn = false
  S.res = { stage = 1, l = 0, i = 0, keep = keep_i, act = nil, fx = {}, lines = {}, log1 = 0, turn = S.turn }
  -- health before, for the turn summary
  local b = { hero = S.hero.hp, allies = {}, foes = {} }
  for l = 1, 3 do
    local a = S.allies[l]
    if a then b.allies[#b.allies + 1] = { uid = a.uid, name = a.name, hp = a.hp } end
  end
  for l = 1, ALL do
    local f = S.foes[l]
    if f and not f.down then b.foes[#b.foes + 1] = { f = f, name = f.name, hp = f.hp } end
  end
  S.res.before = b
  return true
end

-- the turn's net result: health before and after for everyone it changed
function C.summary(S)
  local r = S.res
  if not r or not r.before then return {} end
  local out = {}
  local h = S.hero
  if h.hp ~= r.before.hero then out[#out + 1] = { name = D.HERO.name, from = r.before.hero, to = h.hp } end
  for _, a0 in ipairs(r.before.allies) do
    local now = nil
    for l = 1, 3 do local a = S.allies[l]; if a and a.uid == a0.uid then now = a end end
    if not now then out[#out + 1] = { name = a0.name, from = a0.hp, gone = 'fell' }
    elseif now.hp ~= a0.hp then out[#out + 1] = { name = a0.name, from = a0.hp, to = now.hp } end
  end
  for _, f0 in ipairs(r.before.foes) do
    local here = false
    for l = 1, ALL do if S.foes[l] == f0.f then here = true end end
    if f0.f.down then out[#out + 1] = { name = f0.name, from = f0.hp, gone = 'blotted out' }
    elseif not here then out[#out + 1] = { name = f0.name, from = f0.hp, gone = f0.f.hp <= 0 and 'blotted out' or 'gone' }
    elseif f0.f.hp ~= f0.hp then out[#out + 1] = { name = f0.name, from = f0.hp, to = f0.f.hp } end
  end
  for l = 1, ALL do
    local f = S.foes[l]
    if f and not f.down then
      local was = false
      for _, f0 in ipairs(r.before.foes) do if f0.f == f then was = true end end
      if not was then out[#out + 1] = { name = f.name, to = f.hp, new = true } end
    end
  end
  return out
end

function C.step(S)
  local r = S.res
  if not r then return false end
  r.act = nil
  r.fx = {}
  r.log1 = #r.lines          -- this step's lines follow this index in r.lines
  if S.over then r.stage = 9 end
  if r.stage == 1 then                                   -- allies strike, left to right
    for l = r.l + 1, 3 do
      local a = S.allies[l]
      if a and not a.wet then
        r.l = l
        strike(S, l)
        r.act = { 'ally', l }
        return true
      end
    end
    -- the turn's end: allies dry, the hand goes to the discard, Faded wears off
    for l = 1, 3 do if S.allies[l] then S.allies[l].wet = false end end
    local keep = {}
    local marked = r.keep and has(S, 'ribbon_bookmark') and S.hand[r.keep] or nil
    for _, c in ipairs(S.hand) do
      if D.def(c).retain or c == marked then keep[#keep + 1] = c; c.ret = S.turn + 1 else S.discard[#S.discard + 1] = c end
    end
    S.hand = keep
    -- Night Ink: Blot on every foe for each card Erased this fight
    local ni = C.charm(S, 'night_ink') * (S.erased_n or 0)
    if ni > 0 then blot_all(S, ni) end
    -- Coronation: half your Ward at a random foe, once for each copy
    for _ = 1, C.charm(S, 'coronation') do
      local t = random_foe(S)
      if t and S.hero.ward >= 2 and not S.over then attack_foe(S, t, S.hero.ward // 2, 'The Coronation', false) end
    end
    if S.hero.ward == 0 and has(S, 'snail_shell') and not S.over then ward(S, 5); log(S, 'The Snail Shell gives 5 Ward.') end
    if has(S, 'cork_stopper') and S.hero.ink > 0 then S.ink_next = (S.ink_next or 0) + math.min(2, S.hero.ink) end
    if S.hero.faded > 0 then S.hero.faded = S.hero.faded - 1 end
    if S.over then r.stage = 9 return false end
    for l = 1, ALL do local f = S.foes[l]; if f then f.block = 0 end end   -- block ends as their turn starts
    r.stage, r.l = 2, 0
  end
  if r.stage == 2 then                                   -- Blot on foes
    for l = r.l + 1, ALL do
      local f = S.foes[l]
      if f and f.blot > 0 then
        r.l = l
        local b = f.blot
        f.blot = C.charm(S, 'tar_pot') > 0 and b or b - 1
        local dealt = hit_foe(S, l, b)
        log(S, f.name .. ' loses ' .. dealt .. ' to Blot.')
        r.act = { 'foe', l }
        return true
      end
    end
    r.stage = 3
  end
  if r.stage == 3 then                                   -- Reynard runs at a quarter of his health
    r.stage = 4
    for l = 1, ALL do
      local f = S.foes[l]
      if f and f.escape and f.hp * 4 <= f.max then
        log(S, f.name .. ' escapes with ' .. S.stolen .. ' of your leaf.')
        S.foes[l] = false
        S.over = 'escape'
        r.stage = 9
        r.act = { 'foe', l }
        return true
      end
    end
    r.order = {}
    for l = 1, ALL do if S.foes[l] then r.order[#r.order + 1] = S.foes[l] end end      -- the lanes first, then the boss
    r.i = 0
  end
  if r.stage == 4 then                                   -- each foe acts, left to right
    for i = r.i + 1, #r.order do
      local f = r.order[i]
      r.i = i
      if S.over then break end
      for l = 1, ALL do
        if S.foes[l] == f then
          foe_act(S, l)
          local at = l
          for m = 1, ALL do if S.foes[m] == f then at = m end end   -- a Dash moves it
          r.act = { 'foe', at, l }
          return true
        end
      end
    end
    if not S.over then
      for l = 1, ALL do
        local f = S.foes[l]
        if f then
          roll_intent(S, f)
          if f.faded > 0 then f.faded = f.faded - 1 end
          if f.torn > 0 then f.torn = f.torn - 1 end
        end
      end
    end
    r.stage = 9
  end
  return false
end

-- finish a stepped end of turn: clear it and start the next turn
function C.finish(S)
  local r = S.res
  if r then
    local lines = r.lines or {}
    S.lastturn = { turn = r.turn or S.turn, lines = lines, changes = r.summary or C.summary(S) }
  end
  S.res = nil
  if not S.over then C.start_turn(S) end
end

-- keep: a hand index to retain (the Ribbon Bookmark), or nil
local function end_phase(S, keep_i)
  if not C.begin(S, keep_i) then return end
  local guard = 0
  while C.step(S) and guard < 50 do guard = guard + 1 end
  S.res = nil
end

function C.end_turn(S, keep_i)
  if S.over or S.pending or S.res then return end
  end_phase(S, keep_i)
  if not S.over then C.start_turn(S) end
end

-- what the end of this turn would do, run on a copy: health the hero loses and which allies fall
function C.preview(S, keep_i)
  if S.over or S.pending or S.res then return { loss = 0, falls = {}, arrows = {} } end
  -- the last turn's story and what the preview never looks at are not copied
  local kept = { S.lastturn, S.log, S.met, S.slain, S.index_pool, S.lost }
  S.lastturn, S.log, S.met, S.slain, S.index_pool, S.lost = nil, {}, nil, {}, {}, nil
  local T = deepcopy(S)
  S.lastturn, S.log, S.met, S.slain, S.index_pool, S.lost = kept[1], kept[2], kept[3], kept[4], kept[5], kept[6]
  local uids = {}
  for l = 1, 3 do if T.allies[l] then uids[l] = T.allies[l].uid end end
  local hp, ward0 = T.hero.hp, T.hero.ward
  -- run the steps on the copy, noting who would hit whom (the planning arrows)
  local arrows = {}
  if C.begin(T, keep_i) then
    local guard = 0
    while C.step(T) and guard < 50 do
      guard = guard + 1
      local a = T.res.act
      if a then
        local seen = {}
        for _, e in ipairs(T.res.fx) do
          local hitlike = (e.n and (e.n > 0 or (e.b or 0) > 0 or (e.w or 0) > 0)) or e.dead
          local key = e.k .. (e.l or 0)
          if hitlike and not seen[key] and not (e.k == a[1] and e.l == a[2]) then
            seen[key] = true
            arrows[#arrows + 1] = { a[1], a[3] or a[2], e.k, e.l }
          end
        end
      end
    end
    T.res = nil
  end
  local alive = {}
  for l = 1, 3 do local a = T.allies[l]; if a then alive[a.uid] = true end end
  local falls = {}
  for l, u in pairs(uids) do if not alive[u] then falls[l] = true end end
  return { loss = hp - T.hero.hp, ward_used = ward0 - T.hero.ward, falls = falls, win = T.over == 'win', lose = T.over == 'lose', arrows = arrows }
end

------------------------------------------------------------------ text for the screen
-- returns icon, short text, description; with Faint Intents the numbers are hidden on the first turn
function C.intent(f, S)
  local it = f.intent
  local lens = S and S.turn == 1 and ch(S, 'faint_intents')
  local function num(n) return lens and '?' or tostring(n) end
  local g = f.gilded or 0
  if it.k == 'attack' then
    local d = (it.vine and f.atk or it.dmg) + g
    local hits = it.hits or 1
    local t = hits > 1 and (num(d) .. '×' .. hits) or num(d)
    local desc = 'Attack ' .. num(d) .. (hits > 1 and (' ' .. ({ 'once', 'twice', 'three times' })[hits]) or '') .. (it.lane and ' at the ' .. LANE[it.lane] .. ' lane' or '')
    if it.volley then return 'volley', t, (it.tidal and 'Tidal ' or '') .. 'Volley ' .. num(d) .. ': hits every lane' .. (it.blot and (' with Blot ' .. it.blot) or '') end
    if it.pierce then return 'pierce', t, (it.lance and 'Lance: ' or (it.dive and 'Dive: ' or '')) .. 'Pierce ' .. num(d) .. ': hits your hero past any ally' end
    if it.blot then desc = desc .. ' with Blot ' .. it.blot end
    if it.unward then desc = 'Removes your Ward, then ' .. desc:lower() end
    if it.fullpierce then desc = desc .. '; Pierce when all three lanes hold allies' end
    return 'sword', t, desc
  elseif it.k == 'defend' then return 'ward', num(it.n), (it.molt and 'Molt: Defend ' or 'Defend ') .. num(it.n)
  elseif it.k == 'grow' then return 'up', '+' .. num(it.n), 'Flourish ' .. num(it.n)
  elseif it.k == 'hex' then
    local n = it.stain or 1
    return 'hex', n > 1 and (n .. ' Stain') or 'Stain', 'Adds ' .. (n == 1 and 'a Stain' or (n .. ' Stains')) .. ' to your ' .. (it.into == 'draw' and 'draw pile' or 'discard')
  elseif it.k == 'fade' then return 'faded', num(it.n), 'Faded ' .. num(it.n) .. ' on your hero'
  elseif it.k == 'summon' then
    if it.foe == 'vol2' then return 'summon', 'Beasts', 'Reads a page: beasts of Volume II join in up to ' .. (it.n or 1) .. ' open lanes, at ' .. (it.pct or 67) .. ' percent of their health' end
    if it.foe == 'slain' then return 'summon', 'Copy', 'Calls a copy of a foe you have beaten, at a third of its health' end
    if it.foe == 'blank' then return 'summon', 'Blanks', 'Writes your fallen allies back, empty, into ' .. (it.n == 1 and 'an open lane' or 'up to ' .. (it.n or 3) .. ' open lanes') end
    local nm = it.says or D.FOES[it.foe or it.kin[1]].name
    if it.n then return 'summon', it.word or 'Kin', 'Calls ' .. nm .. ' into ' .. (it.n == 1 and 'an open lane' or 'up to ' .. it.n .. ' open lanes') end
    return 'summon', it.foe:find('drip') and 'Drips' or 'Vines', 'Summons a ' .. nm .. ' in each empty lane'
  elseif it.k == 'steal' then return 'steal', num(it.n), 'Steals ' .. num(it.n) .. ' leaf and shuffles your allies one lane right'
  elseif it.k == 'aim' then return 'aim', 'Aim', 'Picks a lane to charge next turn'
  elseif it.k == 'charge' then
    local l = it.lane or 2
    return 'charge', num(it.dmg + g) .. ' ' .. ({ 'L', 'M', 'R' })[l], 'Charge ' .. num(it.dmg + g) .. (it.lane and ' at the ' .. LANE[l] .. ' lane: the ally there, or your hero' or ' at the lane it aimed at')
  elseif it.k == 'bays' then return 'hex', num(it.smudge), 'Bays: ' .. num(it.smudge) .. ' Smudges into your draw pile'
  elseif it.k == 'gaze' then return 'torn', num(it.n), 'Gaze: Torn ' .. num(it.n) .. ' on the ally across (it takes half again as much damage)'
  elseif it.k == 'tax' then
    return 'hex', it.dmg and ('Cur ' .. num(it.dmg + g)) or 'Curse', 'Curses a card in your next hand (it costs 1 more this fight)' .. (it.dmg and (', then Attack ' .. num(it.dmg + g) .. (it.lane and ' at the ' .. LANE[it.lane] .. ' lane' or '')) or '')
  elseif it.k == 'errata' then
    return 'hex', it.dmg and ('Err ' .. num(it.dmg + g)) or 'Err', 'Erratum: a card in your next hand becomes a Stain' .. (it.dmg and (', then Attack ' .. num(it.dmg + g) .. (it.lane and ' at the ' .. LANE[it.lane] .. ' lane' or '')) or '')
  elseif it.k == 'erase' then return 'steal', 'Erase', 'Erases your strongest ally from the page'
  elseif it.k == 'rise' then return 'drop', '', 'It looks up from the page'
  elseif it.k == 'down' then return 'drop', '', 'Nothing. But the ink is not dry'
  elseif it.k == 'mimic' then return 'diamond', 'Mimic', 'Mimics the last spell you played, aimed back at you' end
  return 'diamond', '?', '?'
end

-- what stands on a boss's plate (0.13.0): icon, a number or a word, and a few words under it
function C.plate(f, S)
  local it = f.intent
  local ic, t = C.intent(f, S)
  local at = it.lane and ('at the ' .. LANE[it.lane] .. ' lane') or ''
  if it.k == 'attack' then
    if it.volley then return ic, t, 'at every lane' end
    if it.pierce then return ic, t, 'past your allies' end
    return ic, t, at .. (it.blot and ', with Blot' or '')
  elseif it.k == 'charge' then return 'charge', (t:gsub(' %a$', '')), 'at the ' .. LANE[it.lane or 2] .. ' lane'
  elseif it.k == 'defend' then return ic, t, 'guards itself'
  elseif it.k == 'summon' then return ic, t, it.foe == 'blank' and 'your fallen, written back' or 'into open lanes'
  elseif it.k == 'steal' then return ic, t, 'leaf, and moves your allies'
  elseif it.k == 'aim' then return ic, t, 'picks a lane to charge'
  elseif it.k == 'erase' then return ic, t, 'your strongest ally'
  elseif it.k == 'errata' and it.dmg then return 'sword', (t:gsub('^Err ', '')), (it.lane and LANE[it.lane] .. ' lane, and ' or 'and ') .. 'a Stain'
  elseif it.k == 'rise' then return nil, '', 'It looks up from the page.'
  elseif it.k == 'down' then return nil, '', 'The ink lies still. It is not dry.' end
  return ic, t, ''
end

-- a fight saved before 0.13.0 has its boss in a lane: it steps back behind them
function C.migrate(S)
  for l = 4, ALL do if S.foes[l] == nil then S.foes[l] = false end end
  for l = 1, 3 do
    local f = S.foes[l]
    if f then
      f.back = false
      if f.boss then
        local t = f.key == 'wyvern_right' and 5 or 4
        S.foes[t], S.foes[l] = f, false
        f.back = t
        if f.intent and f.intent.k == 'attack' and not f.intent.volley and not f.intent.pierce then f.intent.lane = l end
      end
    end
  end
  return S
end

function C.lane_name(l) return ({ 'Left', 'Middle', 'Right' })[l] end

return C
