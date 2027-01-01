-- A stronger test bot for balance (1.0): it tries every play on a copy of the fight, values the page that
-- comes out of it and takes the best one, until nothing helps. Loaded after bot.lua, whose runs it uses.
local C = require('combat'); local D = require('data'); local R = require('rng'); local Run = require('run')

local function copy(v)
  if type(v) ~= 'table' then return v end
  local t = {}
  for k, x in next, v do t[k] = type(x) == 'table' and copy(x) or x end
  return t
end

-- what the foes are about to do to the hero, and to each ally
local function incoming(S)
  local hero, al = 0, { 0, 0, 0 }
  local function hit(l, n)
    if S.allies[l] and S.allies[l].hp > al[l] then al[l] = al[l] + n else hero = hero + n end
  end
  for l = 1, 5 do
    local f = S.foes[l]
    if f and f.intent then
      local it = f.intent
      if it.dmg or it.vine then
        local n = (it.vine and f.atk or it.dmg or 0) + (f.gilded or 0)
        if f.faded > 0 then n = n * 3 // 4 end
        for _ = 1, it.hits or 1 do
          if it.volley then for m = 1, 3 do hit(m, n) end
          elseif it.pierce then hero = hero + n
          else
            local t = it.lane or (l <= 3 and l) or 2
            for m = math.max(1, t - 1), math.min(3, t + 1) do if m ~= t and S.allies[m] and S.allies[m].guard then t = m break end end
            hit(t, n)
          end
        end
      end
    end
  end
  return hero, al
end

function value(S)
  if S.over == 'win' or S.over == 'escape' then return 1000 + S.hero.hp * 2 end
  if S.over == 'lose' then return -5000 end
  local h = S.hero
  local v = 0
  local inc, al = incoming(S)
  local loss = math.max(0, inc - h.ward) + (h.blot or 0) * 1.5
  local left = h.hp - loss
  v = v + left * 1.6
  if left <= 0 then v = v - 400 elseif left < 12 then v = v - (12 - left) * 3 end
  local extra = math.max(0, h.ward - inc)
  v = v + math.min(extra, 6) * .12
  local nf = 0
  for l = 1, 5 do if S.foes[l] and not S.foes[l].down then nf = nf + 1 end end
  for l = 1, 5 do
    local f = S.foes[l]
    if f and not f.down then
      local bl = math.min(f.hp, f.blot * (f.blot + 1) / 2)
      v = v - (f.hp + (f.block or f.ward or 0) * .6) * .75 - 9 + bl * .55 + math.min(f.faded, 4) * 2.2 + math.min(f.torn, 3) * 2.4 - (f.gilded or 0) * 2.5
      if f.boss or f.elite then v = v - 2 end
    end
  end
  for l = 1, 3 do
    local a = S.allies[l]
    if a then
      local hp = a.hp - al[l]
      local worth = a.atk * 1.7 + (a.wet and 0 or a.atk * 1.0) + a.flourish * 4 + (a.sweep and nf * a.atk * .7 or 0) + (a.blotstrike or 0) * 2.5 + (a.guard and 1.5 or 0)
        + (a.drawturn or 0) * 4 + (a.spellward or 0) * 2 + (a.healturn or 0) * 1.6 + (a.giveturn and 5 or 0) + (a.freespell and 5 or 0) + (a.barbed or 0) * 1.2
        + (a.lifestrike or 0) * 1.6 + (a.fadestrike or 0) * 2 + (a.carrion or 0) * 1.5 + (a.palimp_draw or 0) * 2 + (a.palimp_grow or 0) * 2 + (a.owl and 3 or 0) + (a.burn_hit or 0) * .8
      if hp <= 0 then worth = worth * .15 + ((a.lastword or 0) + (a.lw_ink or 0)) * 2 + ((a.lw_ward or 0) + (a.lw_hit or 0) + (a.lw_blot1 or 0)) * .6 else worth = worth + math.min(hp, 12) * .8 end
      v = v + worth
    end
  end
  v = v + (S.burn or 0) * nf * .7 + (S.ink_next or 0) * 3.5 + (S.ward_next or 0) * .8
  for k in pairs(S.charms or {}) do v = v + C.charm(S, k) * (12 / (1 + math.max(0, S.turn - 3) * .25)) end
  local junk = 0
  for _, c in ipairs(S.hand) do
    if D.CARDS[c.key].type == 'curse' then junk = junk + 1 else v = v + 1.3 + (D.def(c).retain and .6 or 0) end
  end
  for _, c in ipairs(S.draw) do if D.CARDS[c.key].type == 'curse' then v = v - .8 end end
  for _, c in ipairs(S.discard) do if D.CARDS[c.key].type == 'curse' then v = v - 1.0 end end
  if S.strike_next then v = v - 14 end                           -- spend a cheap card on the Strikethrough
  v = v - junk * .4 + h.ink * .25 + (S.found_leaf or 0) * .12 - (h.faded or 0) * 1.5 - #S.erased * 0
  return v
end

-- settle what a play asks for: discard curses when Proofreading, take the best card back
local function settle(S)
  local n = 0
  while S.pending and n < 6 do
    n = n + 1
    local p = S.pending
    if p.kind == 'redraft' then
      local best, bs = #S.discard, -1
      for i, c in ipairs(S.discard) do local d = D.def(c); local s = d.type == 'curse' and -1 or (({ r = 3, u = 2, c = 1, s = 0 })[d.rar] or 0) + d.cost * .5; if s > bs then best, bs = i, s end end
      C.resolve(S, best)
    elseif p.kind == 'pick_hand' then
      local pick, bs = 1, -99
      for k, c in ipairs(S.hand) do
        local d = D.def(c)
        local s = d.type == 'curse' and (p.mode == 'copy' and -5 or 9) or (p.mode == 'copy' and d.cost + (({ r = 2, u = 1 })[d.rar] or 0) or -d.cost - (({ r = 3, u = 2, c = 1 })[d.rar] or 0))
        if s > bs then pick, bs = k, s end
      end
      C.resolve(S, pick)
    else
      for k, c in ipairs(p.cards) do p.marked[k] = D.CARDS[c.key].type == 'curse' or (D.CARDS[c.key].rar == 's' and D.CARDS[c.key].type == 'spell' and #S.draw > 4) end
      C.resolve(S)
    end
  end
end

function smart_turn(S)
  local n = 0
  settle(S)
  while not S.over and n < 25 do
    n = n + 1
    local base = value(S)
    local best, act = base + .05, nil
    local function try(kind, i, l)
      local T = copy(S)
      local ok
      if kind == 'card' then ok = C.play(T, i, l) elseif kind == 'power' then ok = C.power(T, l) else ok = C.use_vial(T, i, l) end
      if ok == false or ok == nil then return end
      settle(T)
      local v = value(T)
      if kind == 'vial' then v = v - 9 end                        -- keep Vials for when they matter
      if v > best then best = v; act = { kind, i, l } end
    end
    local seen = {}
    for i = 1, #S.hand do
      local c = S.hand[i]
      local id = c.key .. (c.up and '+' or '') .. C.cost(S, c)
      if not seen[id] and C.playable(S, i) then
        seen[id] = true
        local d = D.def(c)
        if d.target == 'none' then try('card', i, nil)
        elseif d.target == 'lane' then for l = 1, 3 do try('card', i, l) end
        else local tg = C.targets(S, i) or {}; for l = 1, 5 do if tg[l] then try('card', i, l) end end end
      end
    end
    if C.power_ok(S) then
      local t = C.hero_def(S).power.target
      if t == 'none' then try('power', nil, nil)
      else for l = 1, 5 do if (t == 'foe' and C.reach(S, l)) or (t == 'empty' and l <= 3 and not S.allies[l]) then try('power', nil, l) end end end
    end
    for v = 1, #S.vials do
      if C.vial_ok(S, v) then
        local t = D.VIALS[S.vials[v]].target
        if t == 'none' then try('vial', v, nil)
        else for l = 1, 5 do if (t == 'foe' and C.reach(S, l)) or (t == 'empty' and l <= 3 and not S.allies[l]) then try('vial', v, l) end end end
      end
    end
    if not act then break end
    if act[1] == 'card' then C.play(S, act[2], act[3]) elseif act[1] == 'power' then C.power(S, act[3]) else C.use_vial(S, act[2], act[3]) end
    settle(S)
  end
  if not S.over then C.end_turn(S) end
end
bot_turn = smart_turn
