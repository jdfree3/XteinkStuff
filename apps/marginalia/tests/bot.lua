-- the shared test bot: plays a fight turn, and whole runs. Loaded by runbot.py and fuzz tests.
local C = require('combat'); local D = require('data'); local R = require('rng'); local Run = require('run')
local ser = require('ser')

function bot_turn(S)
  local acted = true
  local n = 0
  while acted and not S.over and n < 30 do
    n = n + 1
    acted = false
    if S.pending then
      if S.pending.kind == 'redraft' then C.resolve(S, #S.discard)
      elseif S.pending.kind == 'pick_hand' then
        -- erase a curse if there is one, else the cheapest card; copy the dearest
        local pick = 1
        for k, c in ipairs(S.hand) do
          local d = D.def(c)
          if S.pending.mode ~= 'copy' and d.type == 'curse' then pick = k end
          if S.pending.mode == 'copy' and d.cost > D.def(S.hand[pick]).cost then pick = k end
        end
        C.resolve(S, pick)
      else for k = 1, #S.pending.cards do S.pending.marked[k] = (D.def(S.pending.cards[k]).type == 'curse') end C.resolve(S) end
    end
    -- the hero power first, once a turn, when it helps
    if not S.pending and C.power_ok(S) then
      local p = C.hero_def(S).power
      local lane = nil
      for l = 1, 5 do if (p.target == 'foe' and C.reach(S, l)) or (p.target == 'empty' and l <= 3 and not S.allies[l]) then lane = l break end end
      local ok_hp = not (S.hero.key == 'cinnabar' and S.hero.hp * 100 < S.hero.max * 30)
      if ok_hp and (p.target ~= 'none' or C.preview(S).loss > 0 or S.hero.key == 'gloss') then C.power(S, lane) end
    end
    local best, bi, bl = -1, nil, nil
    local pv = C.preview(S)
    for i = 1, #S.hand do
      if C.playable(S, i) then
        local d = D.def(S.hand[i])
        local score, lane = -1, nil
        if d.type == 'ally' then
          for l = 1, 3 do if not S.allies[l] and S.foes[l] then lane = l break end end
          if not lane then for l = 1, 3 do if not S.allies[l] then lane = l break end end end
          if lane then score = 50 + d.cost end
        elseif d.type == 'charm' then score = 40
        elseif d.target == 'foe' or d.target == 'unwrite' then
          local tg = C.targets(S, i)
          local lo = 999 for l = 1, 5 do local f = S.foes[l] if f and f.hp < lo and (not tg or tg[l]) then lo = f.hp lane = l end end
          score = 30
        elseif d.target == 'ally' then for l = 1, 3 do if S.allies[l] then lane = l break end end; if lane then score = 20 end
        elseif d.target == 'empty' then for l = 1, 3 do if not S.allies[l] then lane = l break end end; if lane then score = 45 end
        elseif d.type == 'curse' then score = 5
        else score = (pv.loss > 0) and 35 or 10 end
        -- cards that cost health wait while health is low
        if (d.fx == 'bloodlet' or d.fx == 'martyr' or d.fx == 'red_ruling') and S.hero.hp * 100 < S.hero.max * 45 then score = -1 end
        if score > best then best, bi, bl = score, i, lane end
      end
    end
    if bi then if C.play(S, bi, bl) then acted = true end end
    if not acted and C.power_ok(S) then
      local p = C.hero_def(S).power
      local lane = nil
      for l = 1, 5 do if (p.target == 'foe' and C.reach(S, l)) or (p.target == 'empty' and l <= 3 and not S.allies[l]) then lane = l break end end
      local ok_hp = not (S.hero.key == 'cinnabar' and S.hero.hp * 100 < S.hero.max * 30)
      if ok_hp and (p.target ~= 'none' or C.preview(S).loss > 0 or S.hero.key == 'gloss') and C.power(S, lane) then acted = true end
    end
    if not acted and #S.vials > 0 and pv.loss > 6 then
      for v = 1, #S.vials do
        local vd = D.VIALS[S.vials[v]]
        local lane = nil
        for l = 1, 5 do if (vd.target == 'foe' and C.reach(S, l)) or (vd.target == 'empty' and l <= 3 and not S.allies[l]) then lane = l break end end
        if C.vial_ok(S, v) and C.use_vial(S, v, lane) then acted = true break end
      end
    end
  end
  C.end_turn(S)
end

local RANK = { r = 3, u = 2, c = 1, s = 0 }

-- one whole run; returns the run table and a table of per fight records
-- heroes take turns (seed mod 5), each with a second ink picked from the seed
BOT_HERO = nil
function run_one(seed, saveload)
  local hk = BOT_HERO or D.HERO_ORDER[seed % 5 + 1]
  local others = {}
  for _, ink in ipairs(D.INKS) do if ink ~= D.HEROES[hk].ink then others[#others + 1] = ink end end
  local X = Run.new(seed, hk, nil, BOT_OPTS)
  local recs = {}
  local steps = 0
  while X.phase ~= 'dead' and X.phase ~= 'won' and steps < 1500 do
    steps = steps + 1
    if saveload then X = assert(ser.decode(ser.encode(X))) end
    if X.phase == 'cleared' then
      if not X.second then Run.choose_ink(X, BOT_SECOND or others[(seed // 5) % 4 + 1]) end
      Run.next_volume(X)
    elseif X.phase == 'map' then
      local opts = {}
      for id in pairs(Run.reachable(X)) do opts[#opts + 1] = id end
      table.sort(opts, function(a, b) return tostring(a) < tostring(b) end)
      -- prefer Candles when hurt, avoid elites when below half
      local choice = opts[1]
      for _, id in ipairs(opts) do
        if id ~= 'boss' then
          local t = X.map.nodes[id].t
          if X.hp < X.max // 2 and t == 'C' then choice = id end
          if X.hp >= X.max * 2 // 3 and t == 'E' then choice = id end
        end
      end
      if X.hp < X.max // 2 then
        for _, id in ipairs(opts) do if id ~= 'boss' and X.map.nodes[id].t == 'E' and choice == id and #opts > 1 then choice = opts[#opts] end end
      end
      Run.enter(X, choice)
    elseif X.phase == 'combat' then
      local F = X.fight
      local hp0 = F.hero.hp
      while not F.over and F.turn < 60 do bot_turn(F) end
      if not F.over then F.over = 'lose' end
      recs[#recs + 1] = { kind = F.kind .. (X.volume or 1), turns = F.turn, lost = hp0 - F.hero.hp, over = F.over, name = F.enc }
      Run.after_fight(X)
    elseif X.phase == 'reward' then
      local rw = X.reward
      Run.take_vial(X); Run.take_relic(X)
      if rw.boss_relics then Run.take_boss_relic(X, 1) end
      if rw.cards then
        local bi, br = nil, 0
        for i, k in ipairs(rw.cards) do if RANK[D.CARDS[k].rar] > br then bi, br = i, RANK[D.CARDS[k].rar] end end
        if BOT_PICK == 'first' then bi = 1 end
        if BOT_PICK == 'random' then bi = (seed * 7 + steps * 13) % #rw.cards + 1 end
        if bi then Run.take_card(X, bi) end
      end
      Run.finish_reward(X)
    elseif X.phase == 'candle' then
      if X.hp < X.max * 7 // 10 and not X.no_rest then Run.rest(X)
      else local r = Run.revisable(X); if #r > 0 then Run.revise(X, r[1]) end; X.candle.done = true end
      Run.leave(X)
    elseif X.phase == 'pedlar' then
      for i = 1, #X.shop.relics do Run.buy(X, 'relics', i) end
      for i = 1, #X.shop.cards do if D.CARDS[X.shop.cards[i].key].rar ~= 'c' then Run.buy(X, 'cards', i) end end
      for i, c in ipairs(X.deck) do if c.key == 'regret' or c.key == 'strike' then Run.buy_removal(X, i) break end end
      Run.leave(X)
    elseif X.phase == 'chest' then Run.take_chest(X); Run.leave(X)
    elseif X.phase == 'event' then
      local ev = X.event
      if ev.stage == 'choose' then
        local chs = D.EVENTS[ev.key].choices
        local done = false
        for _, ch in ipairs(chs) do if not done and Run.choice_ok(X, ch[3]) then done = Run.choose(X, ch[3]) end end
      elseif ev.stage == 'pick' then
        for i = 1, #X.deck do
          local n = 0 for _ in pairs(ev.pick.chosen) do n = n + 1 end
          if n < ev.pick.count and Run.pick_ok(X, ev.pick.why, i) then ev.pick.chosen[i] = true end
        end
        Run.finish_pick(X)
      elseif ev.stage == 'result' then Run.leave(X) end
    end
  end
  return X, recs
end

function run_many(n, seed0)
  local agg, clears, deaths, at, reach = {}, 0, 0, {}, { 0, 0, 0 }
  local names, hw = {}, {}
  for r = 1, n do
    local X, recs = run_one(seed0 * 1000 + r, r % 7 == 0)
    for v = 1, (X.volume or 1) do reach[v] = reach[v] + 1 end
    local hs = hw[X.hero] or { runs = 0, won = 0, v3 = 0 }
    hs.runs = hs.runs + 1
    if X.phase == 'won' then hs.won = hs.won + 1 end
    if (X.volume or 1) >= 3 then hs.v3 = hs.v3 + 1 end
    hw[X.hero] = hs
    if X.phase == 'won' then clears = clears + 1 else
      deaths = deaths + 1
      local key = 'V' .. (X.volume or 1) .. ' f' .. X.floor
      at[key] = (at[key] or 0) + 1
      local last = recs[#recs]
      if last and last.over ~= 'win' then names[last.name] = (names[last.name] or 0) + 1 end
    end
    for _, rc in ipairs(recs) do
      local a = agg[rc.kind] or { n = 0, turns = 0, lost = 0, lose = 0 }
      a.n = a.n + 1; a.turns = a.turns + rc.turns; a.lost = a.lost + rc.lost; if rc.over == 'lose' then a.lose = a.lose + 1 end
      agg[rc.kind] = a
    end
  end
  local out = { string.format('runs %d  won %d  died %d  reached Vol II %d, Vol III %d', n, clears, deaths, reach[2], reach[3]) }
  for _, k in ipairs(D.HERO_ORDER) do
    local hs = hw[k]
    if hs then out[#out + 1] = string.format('  %-9s runs %3d  won %3d  reached Vol III %3d', k, hs.runs, hs.won, hs.v3) end
  end
  local df = {}
  for f, k in pairs(at) do df[#df + 1] = 'floor ' .. f .. ': ' .. k end
  table.sort(df)
  out[#out + 1] = '  deaths by floor: ' .. table.concat(df, ', ')
  local nm = {}
  for k, v in pairs(names) do nm[#nm + 1] = k .. ' ' .. v end
  table.sort(nm)
  out[#out + 1] = '  killed by: ' .. table.concat(nm, ', ')
  for _, k in ipairs({ 'skirmish1', 'elite1', 'boss1', 'duel1', 'skirmish2', 'elite2', 'boss2', 'skirmish3', 'elite3', 'boss3' }) do
    local a = agg[k]
    if a then out[#out + 1] = string.format('  %-9s fights %4d  avg turns %4.1f  avg hp lost %5.1f  lost %d', k, a.n, a.turns / a.n, a.lost / a.n, a.lose) end
  end
  return table.concat(out, '\n')
end
