-- The combat engine. All state is plain data in one table S (deep copyable, so the screen can
-- preview the foe turn exactly, and serializable, so a run saves mid fight). Rules follow the
-- design doc: three lanes, ink 2 then +1 a turn to 5, draw 5, allies strike at the end of your turn
-- (not on the turn they are played), foes act left to right, a multi hit attack resolves hit by
-- hit, Guard pulls attacks from the lanes beside (for allies and foes alike), Volley hits every
-- lane, Pierce goes past allies to the hero.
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

------------------------------------------------------------------ piles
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
        S.erased[#S.erased + 1] = c
        S.smudged = (S.smudged or 0) + 1
        log(S, 'A Smudge is erased. Next turn you draw 1 fewer.')
        c = nil
      end
    until c
    S.hand[#S.hand + 1] = c
  end
end
C.drawcards = draw

------------------------------------------------------------------ damage
local function check_win(S)
  for l = 1, 3 do if S.foes[l] then return end end
  if not S.over then S.over = 'win'; log(S, 'The page is clear.') end
end

local function hurt_hero(S, n, no_ward)
  local h = S.hero
  local w = 0
  if not no_ward then
    w = math.min(h.ward, n)
    h.ward = h.ward - w
    n = n - w
  end
  fx(S, { k = 'hero', n = n, w = w })
  if n > 0 then
    h.hp = h.hp - n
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

local function foe_dies(S, l)
  local f = S.foes[l]
  S.foes[l] = false
  log(S, f.name .. ' is blotted out.')
  if f.boss and S.stolen and S.stolen > 0 then log(S, 'You take back ' .. S.stolen .. ' leaf.'); S.stolen = 0 end
  check_win(S)
end

-- the lane a card or ally attack aimed at lane l lands on: a foe with Guard beside it takes it
local function foe_guard(S, l)
  local f = S.foes[l]
  if f and f.guard then return l end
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
  if not f then return 0, 0 end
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
  if dead then foe_dies(S, l) end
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
local function attack_foe(S, l, n, what, faded)
  local t = foe_guard(S, l)
  local f = S.foes[t]
  if not f then return end
  local dealt, blocked = hit_foe(S, t, n)
  log(S, what .. ' hits ' .. f.name .. ' for ' .. dealt .. why_less(blocked, faded))
end

local function ally_leaves(S, l, how)
  local a = S.allies[l]
  if not a then return end
  S.allies[l] = false
  if a.card then S.discard[#S.discard + 1] = a.card end
  log(S, a.name .. (how or ' falls.'))
  if a.lastword and a.lastword > 0 then draw(S, a.lastword) end
end

local function hit_ally(S, l, n)
  local a = S.allies[l]
  a.hp = a.hp - n
  fx(S, { k = 'ally', l = l, n = n, dead = a.hp <= 0 })
  if a.hp <= 0 then ally_leaves(S, l) end
end

-- the foe lane an ally in lane l strikes: across, or the nearest (left first)
function C.strike_target(S, l)
  if S.foes[l] then return foe_guard(S, l) end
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
  if a.sweep then
    for k = 1, 3 do if S.foes[k] then targets[#targets + 1] = k end end
  else
    targets[1] = C.strike_target(S, l)
  end
  for _, t in ipairs(targets) do
    local f = S.foes[t]
    if f and S.allies[l] == a and not S.over then
      local dealt, blocked = hit_foe(S, t, a.atk)
      log(S, a.name .. ' strikes ' .. f.name .. ' for ' .. dealt .. why_less(blocked, false))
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
local function place(S, l, key, card)
  local d = D.def(card or key)
  if S.allies[l] then ally_leaves(S, l, ' is overwritten.') end
  S.seq = S.seq + 1
  local kw = d.kw or {}
  local a = { uid = S.seq, key = key, name = d.name, card = card or false, atk = d.atk, hp = d.hp, max = d.hp,
              wet = true, guard = kw.guard or false, barbed = kw.barbed or 0, flourish = kw.flourish or 0,
              lion = kw.lion or false, lastword = kw.lastword or 0, sweep = kw.sweep or false, blot = 0 }
  if card and S.charms.heraldry then a.atk = a.atk + 1; a.hp = a.hp + 1; a.max = a.max + 1 end
  if has(S, 'brass_clasp') then a.hp = a.hp + 2; a.max = a.max + 2 end
  S.allies[l] = a
  return a
end

------------------------------------------------------------------ setup
-- the next move: random among the foe's moves, never the same move twice in a row; the Questing
-- Beast always charges the turn after it aims, and the Green Man summons only into a free lane
local function roll_intent(S, f)
  local p = D.FOES[f.key].pattern
  local pick = nil
  if f.aim then
    for i, e in ipairs(p) do if e.k == 'charge' then pick = i end end
  end
  if not pick then
    local free = false
    for l = 1, 3 do if not S.foes[l] then free = true end end
    local opts = {}
    for i, e in ipairs(p) do
      local ok = e.k ~= 'charge' and not (e.k == 'summon' and not free)
      if ok and #p > 1 and i == f.last then ok = false end
      if ok then opts[#opts + 1] = i end
    end
    if #opts == 0 then for i, e in ipairs(p) do if e.k ~= 'charge' and e.k ~= 'summon' then opts[#opts + 1] = i end end end
    if #opts == 0 then opts = { 1 } end
    pick = opts[R.int(S.rng, 1, #opts)]
  end
  f.last = pick
  f.intent = deepcopy(p[pick])
  if f.intent.k == 'charge' then f.intent.lane = f.aim or 2 end
end

C._roll = roll_intent   -- for the tests

local function new_foe(S, k, hp)
  local fd = D.FOES[k]
  hp = hp or (fd.hp + R.int(S.rng, -2, 2))
  if hp < 4 then hp = fd.hp end
  local f = { key = k, name = fd.name, hp = hp, max = hp, block = 0, atk = fd.atk or 0, barbed = fd.barbed or 0,
              dash = fd.dash or false, guard = fd.guard or false, blot = 0, faded = 0, torn = 0, gilded = 0,
              boss = fd.boss or false, elite = fd.elite or false, escape = fd.escape or false,
              gild_half = fd.gild_half or false, gild_done = false, aim = false,
              last = nil }
  return f
end

-- opts: deck (list of { key, up }), foes (3 keys or false), seed, hero ({ hp, max }), relics (set),
-- vials (list), kind ('skirmish' | 'elite' | 'boss' | 'duel' | 'practice'), name
function C.new(opts)
  local S = { turn = 0, over = nil, seq = 0, rng = R.new(opts.seed), log = {}, charms = {}, charmcards = {},
              relics = deepcopy(opts.relics or {}), vials = deepcopy(opts.vials or {}), kind = opts.kind or 'practice',
              enc = opts.name or '', stolen = 0, smudged = 0, pumice_used = false, wax_used = false, stylus = false,
              hero = { hp = opts.hero and opts.hero.hp or D.HERO.hp, max = opts.hero and opts.hero.max or D.HERO.hp,
                       ward = 0, ink = 0, inkmax = 5, power = false, faded = 0, blot = 0 },
              draw = {}, hand = {}, discard = {}, erased = {}, foes = { false, false, false }, allies = { false, false, false } }
  for _, c in ipairs(opts.deck) do
    local key, up = c, false
    if type(c) == 'table' then key, up = c.key, c.up end
    S.draw[#S.draw + 1] = newcard(S, key, up)
  end
  R.shuffle(S.rng, S.draw)
  for l = 1, 3 do
    local k = opts.foes[l]
    if k then S.foes[l] = new_foe(S, k) end
  end
  for l = 1, 3 do if S.foes[l] then roll_intent(S, S.foes[l]) end end
  S.ink_bonus = 0
  for _, k in ipairs(D.BOSS_RELICS) do if k ~= 'chained_tome' and has(S, k) then S.ink_bonus = S.ink_bonus + 1 end end
  S.hero.inkmax = 5 + S.ink_bonus
  if has(S, 'silver_stylus') then S.stylus = true end
  C.start_turn(S)
  if has(S, 'bookweight') then S.hero.ward = S.hero.ward + 6; log(S, 'The Bookweight gives 6 Ward.') end
  if has(S, 'chained_tome') and #S.hand < HAND_MAX then S.hand[#S.hand + 1] = newcard(S, 'stain') end
  return S
end

function C.start_turn(S)
  local h = S.hero
  S.turn = S.turn + 1
  if not S.charms.bulwark then h.ward = h.ward // 2 end       -- Slow and Steady
  if h.blot > 0 then hurt_hero(S, h.blot, true); h.blot = h.blot - 1 end
  if S.over then return end
  for l = 1, 3 do
    local a = S.allies[l]
    if a then
      if a.blot > 0 then local b = a.blot; a.blot = b - 1; hit_ally(S, l, b) end
      a = S.allies[l]
      if a then
        local g = a.flourish + (S.charms.greening and 1 or 0)
        if g > 0 then a.atk = a.atk + g; a.hp = a.hp + g; a.max = a.max + g end
      end
    end
  end
  h.ink = math.min(S.turn + 1, 5) + (S.ink_bonus or 0)
  h.power = false
  local n = (has(S, 'chained_tome') and 6 or 5) - (S.smudged or 0)
  S.smudged = 0
  draw(S, math.max(0, n))
end

------------------------------------------------------------------ playing cards
function C.cost(S, c)
  local d = D.def(c)
  if S.stylus and not d.unplayable then return 0 end
  return d.cost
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
  if d.target == 'foe' then
    local any = false
    for l = 1, 3 do if S.foes[l] then any = true end end
    if not any then return false, 'No foe to target.' end
  end
  if d.fx == 'redraft' and #S.discard == 0 then return false, 'Your discard is empty.' end
  return true
end

-- lanes a card can be played on: kind is 'foe', 'ally' or 'lane'; nil for untargeted cards
function C.targets(S, i)
  local d = D.def(S.hand[i])
  return C.targets_for(S, d.target)
end
function C.targets_for(S, target)
  local out = {}
  for l = 1, 3 do
    if target == 'foe' and S.foes[l] then out[l] = true end
    if target == 'ally' and S.allies[l] then out[l] = true end
    if target == 'lane' then out[l] = true end
    if target == 'empty' and not S.allies[l] then out[l] = true end
  end
  if target == 'none' or target == nil then return nil end
  return out, target == 'empty' and 'lane' or target
end

local function ward(S, n) S.hero.ward = S.hero.ward + n; fx(S, { k = 'hero', ward = n }) end

local FX = {}
function FX.strike(S, l, d)
  local n = d.n
  local faded = S.hero.faded > 0
  if faded then n = n * 3 // 4 end
  attack_foe(S, l, n, d.name .. (d.plus and '+' or ''), faded)
end
function FX.ward(S, l, d) ward(S, d.n) end
function FX.candle(S, l, d)
  local cards = {}
  if #S.draw == 0 and #S.discard > 0 then S.draw, S.discard = S.discard, {}; R.shuffle(S.rng, S.draw) end
  for _ = 1, d.n do if #S.draw > 0 then cards[#cards + 1] = table.remove(S.draw) end end
  S.pending = { kind = 'proofread', cards = cards, marked = {}, after = 1 }
end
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

function C.play(S, i, l)
  local ok, why = C.playable(S, i)
  if not ok then return false, why end
  local c = S.hand[i]
  local d = D.def(c)
  local tg = C.targets(S, i)
  if tg and not tg[l] then return false, 'Choose a target.' end
  S.hero.ink = S.hero.ink - C.cost(S, c)
  if S.stylus then S.stylus = false end
  table.remove(S.hand, i)
  if d.type == 'curse' then
    S.erased[#S.erased + 1] = c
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
    return true
  end
  if d.type == 'charm' then
    S.charms[d.charm] = true
    S.charmcards[#S.charmcards + 1] = c
    log(S, d.name .. ' is in effect.')
    return true
  end
  FX[d.fx](S, l, d)
  if d.erase then S.erased[#S.erased + 1] = c else S.discard[#S.discard + 1] = c end
  return true
end

function C.power_ok(S)
  return not S.over and not S.pending and not S.hero.power and S.hero.ink >= D.HERO.power.cost
end
function C.power(S)
  if not C.power_ok(S) then return false end
  S.hero.ink = S.hero.ink - D.HERO.power.cost
  S.hero.power = true
  ward(S, 5)
  log(S, 'Shell Up: 5 Ward.')
  return true
end

-- the Pumice Stone: once a fight, erase a card from your hand and draw 1
function C.pumice_ok(S, i)
  return has(S, 'pumice_stone') and not S.pumice_used and not S.over and not S.pending and S.hand[i] ~= nil
end
function C.pumice(S, i)
  if not C.pumice_ok(S, i) then return false end
  local c = table.remove(S.hand, i)
  S.erased[#S.erased + 1] = c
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
    local any = false
    for l = 1, 3 do if S.foes[l] then any = true end end
    if not any then return false, 'No foe to target.' end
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
    S.foes[t].blot = S.foes[t].blot + 8; log(S, S.foes[t].name .. ' takes 8 Blot.')
  elseif v == 'quicksilver' then S.hero.ink = S.hero.ink + 2; log(S, 'Quicksilver: 2 ink.')
  elseif v == 'clear_water' then
    local keep, n = {}, 0
    for _, c in ipairs(S.hand) do
      if c.key == 'stain' then S.erased[#S.erased + 1] = c; n = n + 1 else keep[#keep + 1] = c end
    end
    S.hand = keep
    draw(S, n)
    log(S, 'Clear Water erases ' .. n .. (n == 1 and ' Stain.' or ' Stains.'))
  end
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

local LANE = { 'left', 'middle', 'right' }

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
    local lost = hurt_hero(S, n)
    if it.blot then S.hero.blot = S.hero.blot + it.blot end
    log(S, f.name .. ' hits you for ' .. lost .. '.')
  end
end

local function foe_act(S, l)
  local f = S.foes[l]
  local it = f.intent
  if it.k == 'defend' then
    f.block = f.block + it.n
    fx(S, { k = 'foe', l = l, block = it.n })
    log(S, f.name .. (it.molt and ' molts: Defend ' or ' defends ') .. it.n .. '.')
  elseif it.k == 'grow' then
    f.atk = f.atk + it.n
    fx(S, { k = 'foe', l = l, grow = it.n })
    log(S, f.name .. ' grows.')
  elseif it.k == 'hex' then
    S.discard[#S.discard + 1] = newcard(S, 'stain')
    fx(S, { k = 'hero', note = 'Stain added' })
    log(S, f.name .. ' adds a Stain to your discard.')
  elseif it.k == 'fade' then
    S.hero.faded = S.hero.faded + it.n
    fx(S, { k = 'hero', note = 'Faded ' .. it.n })
    log(S, f.name .. ' fades your hero.')
  elseif it.k == 'summon' then
    local n = 0
    for m = 1, 3 do
      if not S.foes[m] then S.foes[m] = new_foe(S, it.foe, it.hp); roll_intent(S, S.foes[m]); n = n + 1; fx(S, { k = 'foe', l = m, summon = true }) end
    end
    log(S, f.name .. ' calls ' .. n .. (n == 1 and ' Vine.' or ' Vines.'))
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
        if not S.foes[m] and not S.allies[m] then
          S.foes[m], S.foes[l] = f, false
          log(S, f.name .. ' dashes to the open lane.')
          l = m
          break
        end
      end
    end
    local dmg = (it.vine and f.atk or it.dmg) + f.gilded
    if f.faded > 0 then dmg = dmg * 3 // 4 end
    if it.volley then
      for m = 1, 3 do
        if S.over or S.foes[l] ~= f then break end
        hit_lane(S, f, l, dmg, S.allies[m] and m or nil, it)
      end
    else
      for _ = 1, it.hits or 1 do
        if S.over or S.foes[l] ~= f then break end
        hit_lane(S, f, l, dmg, (not it.pierce) and guard_target(S, l) or nil, it)
      end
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
  S.res = { stage = 1, l = 0, i = 0, keep = keep_i, act = nil, fx = {}, lines = {}, log1 = 0, turn = S.turn }
  -- health before, for the turn summary
  local b = { hero = S.hero.hp, allies = {}, foes = {} }
  for l = 1, 3 do
    local a = S.allies[l]
    if a then b.allies[#b.allies + 1] = { uid = a.uid, name = a.name, hp = a.hp } end
    local f = S.foes[l]
    if f then b.foes[#b.foes + 1] = { f = f, name = f.name, hp = f.hp } end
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
    for l = 1, 3 do if S.foes[l] == f0.f then here = true end end
    if not here then out[#out + 1] = { name = f0.name, from = f0.hp, gone = f0.f.hp <= 0 and 'blotted out' or 'gone' }
    elseif f0.f.hp ~= f0.hp then out[#out + 1] = { name = f0.name, from = f0.hp, to = f0.f.hp } end
  end
  for l = 1, 3 do
    local f = S.foes[l]
    if f then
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
      if D.def(c).retain or c == marked then keep[#keep + 1] = c else S.discard[#S.discard + 1] = c end
    end
    S.hand = keep
    if S.hero.faded > 0 then S.hero.faded = S.hero.faded - 1 end
    if S.over then r.stage = 9 return false end
    for l = 1, 3 do local f = S.foes[l]; if f then f.block = 0 end end   -- block ends as their turn starts
    r.stage, r.l = 2, 0
  end
  if r.stage == 2 then                                   -- Blot on foes
    for l = r.l + 1, 3 do
      local f = S.foes[l]
      if f and f.blot > 0 then
        r.l = l
        local b = f.blot
        f.blot = b - 1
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
    for l = 1, 3 do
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
    for l = 1, 3 do if S.foes[l] then r.order[#r.order + 1] = S.foes[l] end end
    r.i = 0
  end
  if r.stage == 4 then                                   -- each foe acts, left to right
    for i = r.i + 1, #r.order do
      local f = r.order[i]
      r.i = i
      if S.over then break end
      for l = 1, 3 do
        if S.foes[l] == f then
          foe_act(S, l)
          local at = l
          for m = 1, 3 do if S.foes[m] == f then at = m end end   -- a Dash moves it
          r.act = { 'foe', at, l }
          return true
        end
      end
    end
    if not S.over then
      for l = 1, 3 do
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
  local T = deepcopy(S)
  T.log = {}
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
-- returns icon, short text, description; with the Cracked Lens the numbers are hidden
function C.intent(f, S)
  local it = f.intent
  local lens = S and has(S, 'cracked_lens')
  local function num(n) return lens and '?' or tostring(n) end
  local g = f.gilded or 0
  if it.k == 'attack' then
    local d = (it.vine and f.atk or it.dmg) + g
    local hits = it.hits or 1
    local t = hits > 1 and (num(d) .. '×' .. hits) or num(d)
    local desc = 'Attack ' .. num(d) .. (hits > 1 and (' ' .. ({ 'once', 'twice', 'three times' })[hits]) or '')
    if it.volley then return 'volley', t, 'Volley ' .. num(d) .. ': hits every lane' end
    if it.pierce then return 'pierce', t, (it.lance and 'Lance: ' or (it.dive and 'Dive: ' or '')) .. 'Pierce ' .. num(d) .. ': hits your hero past any ally' end
    if it.blot then desc = desc .. ' with Blot ' .. it.blot end
    return 'sword', t, desc
  elseif it.k == 'defend' then return 'ward', num(it.n), (it.molt and 'Molt: Defend ' or 'Defend ') .. num(it.n)
  elseif it.k == 'grow' then return 'up', '+' .. num(it.n), 'Flourish ' .. num(it.n)
  elseif it.k == 'hex' then return 'hex', 'Stain', 'Adds a Stain to your discard'
  elseif it.k == 'fade' then return 'faded', num(it.n), 'Faded ' .. num(it.n) .. ' on your hero'
  elseif it.k == 'summon' then return 'summon', 'Vines', 'Summons a Vine in each empty lane'
  elseif it.k == 'steal' then return 'steal', num(it.n), 'Steals ' .. num(it.n) .. ' leaf and shuffles your allies one lane right'
  elseif it.k == 'aim' then return 'aim', 'Aim', 'Picks a lane to charge next turn'
  elseif it.k == 'charge' then
    local l = it.lane or 2
    return 'charge', num(it.dmg + g) .. ' ' .. ({ 'L', 'M', 'R' })[l], 'Charge ' .. num(it.dmg + g) .. ' at the ' .. LANE[l] .. ' lane: the ally there, or your hero'
  elseif it.k == 'bays' then return 'hex', num(it.smudge), 'Bays: ' .. num(it.smudge) .. ' Smudges into your draw pile' end
  return 'diamond', '?', '?'
end

function C.lane_name(l) return ({ 'Left', 'Middle', 'Right' })[l] end

return C
