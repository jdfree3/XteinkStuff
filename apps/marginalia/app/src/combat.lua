-- The combat engine. All state is plain data in one table S (deep copyable, so the screen can
-- preview the foe turn exactly). Rules follow the design doc: three lanes, ink 2 then +1 a turn to
-- 5, draw 5, allies strike at the end of your turn (not on the turn they are played), foes act
-- left to right, a multi hit attack resolves hit by hit, Guard pulls attacks from the lanes beside.
local D = require('data')
local R = require('rng')
local C = {}

local HAND_MAX = 8

local function log(S, s)
  local l = S.log
  l[#l + 1] = s
  if #l > 8 then table.remove(l, 1) end
end
C.log = log

function C.def(card) return D.CARDS[card.key] end

local function newcard(S, key)
  S.seq = S.seq + 1
  return { id = S.seq, key = key }
end

local function deepcopy(t)
  if type(t) ~= 'table' then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = deepcopy(v) end
  return o
end
C.copy = deepcopy

------------------------------------------------------------------ piles
local function draw(S, n)
  for _ = 1, n do
    if #S.hand >= HAND_MAX then return end
    if #S.draw == 0 then
      if #S.discard == 0 then return end
      S.draw, S.discard = S.discard, {}
      R.shuffle(S.rng, S.draw)
    end
    S.hand[#S.hand + 1] = table.remove(S.draw)
  end
end
C.drawcards = draw

------------------------------------------------------------------ damage
local function check_win(S)
  for l = 1, 3 do if S.foes[l] then return end end
  if not S.over then S.over = 'win'; log(S, 'The page is clear.') end
end

local function hurt_hero(S, n, pierce)
  local h = S.hero
  if not pierce then
    local w = math.min(h.ward, n)
    h.ward = h.ward - w
    n = n - w
  end
  if n > 0 then
    h.hp = h.hp - n
    if h.hp <= 0 then h.hp = 0; if not S.over then S.over = 'lose' end end
  end
  return n
end

local function foe_dies(S, l)
  local f = S.foes[l]
  S.foes[l] = false
  log(S, f.name .. ' is blotted out.')
  check_win(S)
end

-- damage to a foe; returns the damage dealt to its health
local function hit_foe(S, l, n)
  local f = S.foes[l]
  if not f then return 0 end
  if f.torn > 0 then n = n * 3 // 2 end
  local b = math.min(f.block, n)
  f.block = f.block - b
  n = n - b
  f.hp = f.hp - n
  if f.hp <= 0 then foe_dies(S, l) end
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

local function ally_leaves(S, l, how)
  local a = S.allies[l]
  if not a then return end
  S.allies[l] = false
  if a.card then S.discard[#S.discard + 1] = a.card end
  log(S, a.name .. (how or ' falls.'))
  if a.lastword == 'draw' then draw(S, 1) end
end

local function hit_ally(S, l, n)
  local a = S.allies[l]
  a.hp = a.hp - n
  if a.hp <= 0 then ally_leaves(S, l) end
end

-- the foe lane an ally in lane l strikes: across, or the nearest (left first)
function C.strike_target(S, l)
  if S.foes[l] then return l end
  for d = 1, 2 do
    if l - d >= 1 and S.foes[l - d] then return l - d end
    if l + d <= 3 and S.foes[l + d] then return l + d end
  end
  return nil
end

local function strike(S, l)
  local a = S.allies[l]
  if not a or S.over then return end
  local t = C.strike_target(S, l)
  if not t then return end
  local f = S.foes[t]
  local dealt, blocked = hit_foe(S, t, a.atk)
  log(S, a.name .. ' strikes ' .. f.name .. ' for ' .. dealt .. why_less(blocked, false))
  if f.barbed > 0 and S.allies[l] then hit_ally(S, l, f.barbed) end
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
  local d = D.CARDS[key]
  if S.allies[l] then ally_leaves(S, l, ' is overwritten.') end
  S.seq = S.seq + 1
  local kw = d.kw or {}
  local a = { uid = S.seq, key = key, name = d.name, card = card or false, atk = d.atk, hp = d.hp, max = d.hp,
              wet = true, guard = kw.guard or false, barbed = kw.barbed or 0, flourish = kw.flourish or 0,
              lion = kw.lion or false, lastword = kw.lastword or false, blot = 0 }
  if card and S.charms.heraldry then a.atk = a.atk + 1; a.hp = a.hp + 1; a.max = a.max + 1 end
  S.allies[l] = a
  return a
end

------------------------------------------------------------------ setup
local function roll_intent(f)
  local p = D.FOES[f.key].pattern
  f.intent = deepcopy(p[f.step])
  f.step = f.step % #p + 1
end

function C.new(deck, enc, seed)
  local S = { turn = 0, over = nil, seq = 0, rng = R.new(seed), log = {}, charms = {}, charmcards = {},
              hero = { hp = D.HERO.hp, max = D.HERO.hp, ward = 0, ink = 0, inkmax = 5, power = false, faded = 0, blot = 0 },
              draw = {}, hand = {}, discard = {}, erased = {}, foes = { false, false, false }, allies = { false, false, false } }
  for _, k in ipairs(deck) do S.draw[#S.draw + 1] = newcard(S, k) end
  R.shuffle(S.rng, S.draw)
  local e = D.ENCOUNTERS[enc]
  S.enc = e.name
  for l = 1, 3 do
    local k = e.foes[l]
    if k then
      local fd = D.FOES[k]
      local hp = fd.hp + R.int(S.rng, -2, 2)
      if hp < 4 then hp = fd.hp end
      local f = { key = k, name = fd.name, hp = hp, max = hp, block = 0, atk = fd.atk or 0, barbed = fd.barbed or 0,
                  dash = fd.dash or false, blot = 0, faded = 0, torn = 0, step = R.int(S.rng, 1, #fd.pattern) }
      if k == 'paper_wasp' or k == 'pipe_monkey' then f.step = 1 end
      roll_intent(f)
      S.foes[l] = f
    end
  end
  C.start_turn(S)
  return S
end

function C.start_turn(S)
  local h = S.hero
  S.turn = S.turn + 1
  if not S.charms.bulwark then h.ward = h.ward // 2 end       -- Slow and Steady
  if h.blot > 0 then hurt_hero(S, h.blot, true); h.blot = h.blot - 1 end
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
  h.ink = math.min(S.turn + (S.ink_bonus or 1), h.inkmax)
  h.power = false
  draw(S, 5)
end

------------------------------------------------------------------ playing cards
function C.playable(S, i)
  local c = S.hand[i]
  if not c then return false, 'No card.' end
  if S.over or S.pending then return false, '' end
  local d = D.CARDS[c.key]
  if d.cost > S.hero.ink then return false, 'Not enough ink.' end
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
  return true
end

-- lanes a card can be played on: kind is 'foe', 'ally' or 'lane'; nil for untargeted cards
function C.targets(S, i)
  local d = D.CARDS[S.hand[i].key]
  local out = {}
  for l = 1, 3 do
    if d.target == 'foe' and S.foes[l] then out[l] = true end
    if d.target == 'ally' and S.allies[l] then out[l] = true end
    if d.target == 'lane' then out[l] = true end
  end
  if d.target == 'none' then return nil end
  return out, d.target
end

local function ward(S, n) S.hero.ward = S.hero.ward + n end

local FX = {}
function FX.strike(S, l)
  local n = 6
  local faded = S.hero.faded > 0
  if faded then n = n * 3 // 4 end
  local f = S.foes[l]
  local dealt, blocked = hit_foe(S, l, n)
  log(S, 'Strike hits ' .. f.name .. ' for ' .. dealt .. why_less(blocked, faded))
end
function FX.parry(S) ward(S, 5) end
function FX.lantern(S) ward(S, 3) end
function FX.candle(S)
  local cards = {}
  if #S.draw == 0 and #S.discard > 0 then S.draw, S.discard = S.discard, {}; R.shuffle(S.rng, S.draw) end
  for _ = 1, 3 do if #S.draw > 0 then cards[#cards + 1] = table.remove(S.draw) end end
  S.pending = { kind = 'proofread', cards = cards, marked = {}, after = 1 }
end
function FX.shield_wall(S)
  ward(S, 8)
  for l = 1, 3 do local a = S.allies[l]; if a and a.guard then a.hp = a.hp + 2; a.max = a.max + 2 end end
end
function FX.gild(S, l)
  local a = S.allies[l]
  a.atk = a.atk + 1; a.hp = a.hp + 1; a.max = a.max + 1
  ward(S, 4)
end
function FX.warren(S)
  local n = 0
  for l = 1, 3 do if not S.allies[l] then place(S, l, 'kit', nil); n = n + 1 end end
  log(S, n == 1 and 'A Kit runs in.' or (n .. ' Kits run in.'))
end
function FX.bramble(S, l)
  local a = S.allies[l]
  a.hp = a.hp + 3; a.max = a.max + 3; a.barbed = a.barbed + 3
end
function FX.burrow(S, l)
  local a = S.allies[l]
  S.allies[l] = false
  if a.card then
    if #S.hand < HAND_MAX then S.hand[#S.hand + 1] = a.card else S.discard[#S.discard + 1] = a.card end
  end
  log(S, a.name .. ' burrows back to your hand.')
  ward(S, 3)
end
function FX.stampede(S) allies_strike(S, true) end

function C.play(S, i, l)
  local ok, why = C.playable(S, i)
  if not ok then return false, why end
  local c = S.hand[i]
  local d = D.CARDS[c.key]
  local tg = C.targets(S, i)
  if tg and not tg[l] then return false, 'Choose a target.' end
  S.hero.ink = S.hero.ink - d.cost
  table.remove(S.hand, i)
  if d.type == 'curse' then
    S.erased[#S.erased + 1] = c
    log(S, 'The Stain is erased.')
    return true
  end
  if d.type == 'ally' then
    local a = place(S, l, c.key, c)
    log(S, d.name .. ' takes the ' .. ({ 'left', 'middle', 'right' })[l] .. ' lane.')
    if d.fw == 'ward4' then ward(S, 4) end
    if d.fw == 'pack' then
      local n = 0
      for k = 1, 3 do if k ~= l and S.allies[k] then n = n + 1 end end
      a.atk = a.atk + n; a.hp = a.hp + n; a.max = a.max + n
    end
    return true
  end
  if d.type == 'charm' then
    S.charms[d.charm] = true
    S.charmcards[#S.charmcards + 1] = c
    log(S, d.name .. ' is in effect.')
    return true
  end
  FX[d.fx](S, l)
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

-- finish a Proofread: marked cards go to the discard, the rest back on top in the same order
function C.resolve(S)
  local p = S.pending
  if not p then return end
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

local function foe_act(S, l)
  local f = S.foes[l]
  local it = f.intent
  if it.k == 'defend' then
    f.block = f.block + it.n
    log(S, f.name .. ' defends ' .. it.n .. '.')
  elseif it.k == 'grow' then
    f.atk = f.atk + it.n
    log(S, f.name .. ' grows.')
  elseif it.k == 'hex' then
    S.discard[#S.discard + 1] = newcard(S, 'stain')
    log(S, f.name .. ' adds a Stain to your discard.')
  elseif it.k == 'fade' then
    S.hero.faded = S.hero.faded + it.n
    log(S, f.name .. ' fades your hero.')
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
    local dmg = it.vine and f.atk or it.dmg
    for _ = 1, it.hits or 1 do
      if S.over or S.foes[l] ~= f then break end
      local n = dmg
      if f.faded > 0 then n = n * 3 // 4 end
      local t = guard_target(S, l)
      if t then
        local a = S.allies[t]
        local before = a.hp
        log(S, f.name .. ' hits ' .. a.name .. ' for ' .. n .. '.')
        if a.lion then ward(S, math.min(n, before)) end
        if it.blot then a.blot = a.blot + it.blot end
        local barbed = a.barbed
        hit_ally(S, t, n)
        if barbed > 0 then hit_foe(S, l, barbed) end
      else
        local lost = hurt_hero(S, n)
        if it.blot then S.hero.blot = S.hero.blot + it.blot end
        log(S, f.name .. ' hits you for ' .. lost .. '.')
      end
    end
  end
end

local function foe_turn(S)
  for l = 1, 3 do
    local f = S.foes[l]
    if f then
      f.block = 0
      if f.blot > 0 then local b = f.blot; f.blot = b - 1; hit_foe(S, l, b) end
    end
  end
  local order = {}
  for l = 1, 3 do if S.foes[l] then order[#order + 1] = S.foes[l] end end
  for _, f in ipairs(order) do
    if S.over then return end
    for l = 1, 3 do if S.foes[l] == f then foe_act(S, l); break end end
  end
  for l = 1, 3 do
    local f = S.foes[l]
    if f then
      roll_intent(f)
      if f.faded > 0 then f.faded = f.faded - 1 end
      if f.torn > 0 then f.torn = f.torn - 1 end
    end
  end
end

local function end_phase(S)
  allies_strike(S, false)
  for l = 1, 3 do if S.allies[l] then S.allies[l].wet = false end end
  local keep = {}
  for _, c in ipairs(S.hand) do
    if D.CARDS[c.key].retain then keep[#keep + 1] = c else S.discard[#S.discard + 1] = c end
  end
  S.hand = keep
  if S.hero.faded > 0 then S.hero.faded = S.hero.faded - 1 end
  if not S.over then foe_turn(S) end
end

function C.end_turn(S)
  if S.over or S.pending then return end
  end_phase(S)
  if not S.over then C.start_turn(S) end
end

-- what the end of this turn would do, run on a copy: health the hero loses and which allies fall
function C.preview(S)
  if S.over or S.pending then return { loss = 0, falls = {} } end
  local T = deepcopy(S)
  T.log = {}
  local uids = {}
  for l = 1, 3 do if T.allies[l] then uids[l] = T.allies[l].uid end end
  local hp, ward0 = T.hero.hp, T.hero.ward
  end_phase(T)
  local alive = {}
  for l = 1, 3 do local a = T.allies[l]; if a then alive[a.uid] = true end end
  local falls = {}
  for l, u in pairs(uids) do if not alive[u] then falls[l] = true end end
  return { loss = hp - T.hero.hp, ward_used = ward0 - T.hero.ward, falls = falls, win = T.over == 'win', lose = T.over == 'lose' }
end

------------------------------------------------------------------ text for the screen
function C.intent(f)
  local it = f.intent
  if it.k == 'attack' then
    local d = it.vine and f.atk or it.dmg
    local t = (it.hits and it.hits > 1) and (d .. '×' .. it.hits) or tostring(d)
    local desc = 'Attack ' .. d .. ((it.hits and it.hits > 1) and (' ' .. ({ 'once', 'twice', 'three times' })[it.hits]) or '')
    if it.blot then desc = desc .. ' with Blot ' .. it.blot end
    return 'sword', t, desc
  elseif it.k == 'defend' then return 'ward', tostring(it.n), 'Defend ' .. it.n
  elseif it.k == 'grow' then return 'up', '+' .. it.n, 'Flourish ' .. it.n
  elseif it.k == 'hex' then return 'hex', 'Stain', 'Adds a Stain to your discard'
  elseif it.k == 'fade' then return 'faded', tostring(it.n), 'Faded ' .. it.n .. ' on your hero' end
  return 'diamond', '?', '?'
end

function C.lane_name(l) return ({ 'Left', 'Middle', 'Right' })[l] end

return C
