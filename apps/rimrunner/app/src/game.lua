-- Rim Runner game rules: prices, hold, fuel, travel, events, wages. No drawing here.
-- Every random draw comes from the run seed and a saved counter (S.rn), so reloading a save
-- gives the same result and a bad roll cannot be dodged by quitting.
local D = require('data')
local G = require('gen')
local EP = require('episodes')
for _k, e in ipairs(require('episodes_arc')) do EP[#EP + 1] = e end
for _k, e in ipairs(require('episodes_more')) do EP[#EP + 1] = e end
local R = {}

R.DAYS = 60
R.START_CR = 500
R.P = { makes = 55, needs = 160, impact = 1, ease = 2, wage = 100, lux = 3, mid = 1 }

------------------------------------------------------------------ randomness

function R.rnd(S, n)
  S.rn = S.rn + 1
  return G.stream(S.seed, 9000 + S.rn).int(n)
end

------------------------------------------------------------------ party and checks

function R.party(S)
  local c = S.cap
  local bg = D.CAP_BG[c.bg]
  local list = { { name = c.first, stats = G.captain_stats(c), skill = bg.skill, trait = D.ORIGINS[bg.origin].trait, quirk = '', role = 'Captain', id = 0 } }
  for _k, i in ipairs(S.hired) do
    local cd = S.cands[i]
    local ro = D.ROLES[cd.role]
    local st = cd.stats
    if cd.pqdone then st = {}; for k = 1, 6 do st[k] = cd.stats[k] end; st[ro.pri] = st[ro.pri] + 1 end
    list[#list + 1] = { name = cd.first, stats = st, skill = ro.skill, trait = D.ORIGINS[cd.origin].trait,
                        quirk = cd.quirk.name, role = ro.name, cd = cd, id = i }
  end
  return list
end

function R.has_role(S, role)
  for _k, m in ipairs(R.party(S)) do if m.role == role then return true end end
  return false
end

local function bonus_for(S, plus)
  local b = 0
  if plus then
    for _k, nm in ipairs(plus) do
      for _j, m in ipairs(R.party(S)) do
        if m.skill == nm or m.trait == nm or m.quirk == nm then b = b + 1; break end
      end
    end
  end
  return math.min(4, b)
end

-- who rolls, their stat, the bonus, and how many faces of the d6 succeed
R.STATION = {
  { key = 'helm', name = 'Helm', stat = 5, note = 'Piloting checks' },
  { key = 'engine', name = 'Engine', stat = 2, note = 'Wits checks' },
  { key = 'guns', name = 'Guns', stat = 4, note = 'Gunnery checks', need = 'Needs a weapons module' },
  { key = 'medbay', name = 'Medbay', stat = nil, note = 'Heals the injured', need = 'Needs Quarters Mk II' },
}
function R.station_open(S, key)
  if key == 'guns' then return R.mod(S, 3) > 0 end
  if key == 'medbay' then return R.mod(S, 5) > 0 and select(2, R.mod(S, 5)) >= 2 end
  return true
end
function R.station_member(S, key)
  local id = S.stn and S.stn[key]
  if id == nil then return nil end
  for _k, m in ipairs(R.party(S)) do if m.id == id then return m end end
  return nil
end
local function station_for(stat)
  for _k, st in ipairs(R.STATION) do if st.stat == stat then return st end end
end

-- who rolls, their stat, the bonus, and how many faces of the d6 succeed
-- A crew member on the matching station rolls and gets +1. Morale of 4 or more gives +1. Bonuses cap at +4.
function R.check(S, stat, diff, plus)
  -- Down crew cannot act; Tired crew roll at -1, Injured at -2, and neither gets a station bonus
  local function eff(m) return m.stats[stat] - R.penalty(S, m.id) end
  local best, bv = nil, -99
  for _k, m in ipairs(R.party(S)) do
    if not R.is_down(S, m.id) and eff(m) > bv then best, bv = m, eff(m) end
  end
  if not best then best = R.party(S)[1]; bv = eff(best) end
  local b = bonus_for(S, plus)
  local st = station_for(stat)
  if st and R.station_open(S, st.key) then
    local m = R.station_member(S, st.key)
    if m and not R.is_down(S, m.id) then
      best, bv = m, eff(m)
      if R.penalty(S, m.id) == 0 then b = b + 1 end
    end
  end
  if (S.morale or 3) >= 4 then b = b + 1 end
  b = math.min(4, b)
  local faces = 0
  for d = 1, 6 do if d + bv + b >= diff then faces = faces + 1 end end
  faces = math.max(1, faces)
  local tag = R.cond_word(S, best.id)
  return { who = best.name .. (tag and (' (' .. tag:lower() .. ')') or ''), id = best.id, val = bv, bonus = b, diff = diff, faces = faces, stat = stat }
end

function R.roll(S, stat, diff, plus)
  local ck = R.check(S, stat, diff, plus)
  local d = R.rnd(S, 6) + 1
  ck.die = d
  ck.total = d + ck.val + ck.bonus
  ck.ok = ck.total >= diff
  -- outside a fight every check is work, and a failure is twice the work
  if not S.cb then
    R.work(S, ck.id, ck.ok and 1 or 2)
    -- the captain notices who comes through when it is hard, and who fumbles the easy ones
    if ck.id ~= 0 then
      if ck.ok and ck.faces <= 2 then R.rel_add(S, ck.id, 0, 1)
      elseif not ck.ok and ck.faces >= 5 then R.rel_add(S, ck.id, 0, -1) end
    end
  end
  return ck
end

function R.roll_text(ck)
  return ck.who .. ' rolls ' .. ck.die .. ' + ' .. ck.val .. (ck.bonus > 0 and (' + ' .. ck.bonus) or '') .. ' = ' .. ck.total ..
    ' against ' .. ck.diff .. (ck.ok and '. Success.' or '. Failed.')
end

------------------------------------------------------------------ ship numbers

------------------------------------------------------------------ modules

-- installed model (0 for an empty mounting) and mark for a slot
function R.mod(S, i)
  if not S.mods then
    S.mods = {}
    for k = 1, 6 do S.mods[k] = { k == (S.starter or 1) and 1 or 0, 1 } end
  end
  local m = S.mods[i]
  return m[1], m[2]
end
function R.have(S) local h = {}; for i = 1, 6 do local v, m = R.mod(S, i); if v > 0 then h[i] = { v, m } end end; return h end
function R.mod_count(S) local n = 0; for i = 1, 6 do if R.mod(S, i) > 0 then n = n + 1 end end; return n end

-- the numbers each model gives at a mark: a is the headline, b the second figure
function R.mod_vals(i, v, mk)
  if i == 1 then if v == 1 then return 9 - mk, 0 else return 10 - mk, 10 * mk end
  elseif i == 2 then if v == 1 then return 20 + 10 * mk, 0 else return 10 + 5 * mk, mk end
  elseif i == 3 then if v == 1 then return 4 + mk, 0 else return 6 + mk, 0 end
  elseif i == 4 then if v == 1 then return 4 + mk, 0 else return 3 + mk, 0 end
  elseif i == 5 then if v == 1 then return 5 + 5 * mk, 0 else return 5 * (mk - 1), 0 end
  else return mk, 0 end
end
function R.mod_text(i, v, mk)
  local a, b = R.mod_vals(i, v, mk)
  local t = D.MODS[i][v].text
  if i == 5 and v == 2 then t = t:gsub('{b}', mk > 1 and (', wages ' .. a .. ' percent lower') or '') end
  t = t:gsub('{a}', tostring(a)):gsub('{b}', tostring(b))
  return t
end
function R.mod_name(S, i)
  local v, mk = R.mod(S, i)
  if v == 0 then return 'Empty mounting' end
  return D.MODS[i][v].name .. ' ' .. D.MK[mk]
end
-- price of the next module fitted: the second costs 300, each later one 150 more
function R.slot_price(S) return 300 + 150 * math.max(0, R.mod_count(S) - 1) end
function R.mod_refund(S) return (300 + 150 * math.max(0, R.mod_count(S) - 2)) // 2 end
-- what a hub yard has on offer this week for a slot
function R.yard_offer(S, i) return 1 + (S.seed + S.loc * 7 + i * 3 + (S.day - 1) // 7) % 2 end
function R.is_yard(S) return S.map.sys[S.loc].kind == 'hub' end

function R.hold_cap(S)
  local v, mk = R.mod(S, 2)
  return S.ship.cargo + (v > 0 and select(1, R.mod_vals(2, v, mk)) or 0)
end
function R.fuel_max(S)
  local pct = 90
  local v, mk = R.mod(S, 1)
  if v == 1 then pct = 100 elseif v == 2 then pct = 100 + 10 * mk end
  if R.mod(S, 2) > 0 then pct = pct - 10 end
  return S.ship.fuel * pct // 100
end
function R.gun_dmg(S) local v, mk = R.mod(S, 3); return v > 0 and (R.mod_vals(3, v, mk)) or 0 end
function R.gun_aim(S) return R.mod(S, 3) == 2 and 1 or 0 end
function R.shield_max(S) local v, mk = R.mod(S, 4); return v > 0 and (R.mod_vals(4, v, mk)) or 3 end
function R.shield_gain(S) return R.mod(S, 4) == 2 and 2 or 1 end
function R.wage_cut(S)
  local v, mk = R.mod(S, 5)
  if v == 0 then return 0 end
  return (R.mod_vals(5, v, mk))
end
function R.scan_bonus(S) local v, mk = R.mod(S, 6); return v == 1 and mk or 0 end
function R.flee_bonus(S) local v, mk = R.mod(S, 6); return v == 2 and mk or 0 end
function R.hide_bonus(S) local v, mk = R.mod(S, 2); return v == 2 and mk or 0 end
function R.hull_max(S) return S.ship.hull end
function R.hold_used(S)
  local n = 0
  for g = 1, #D.GOODS do n = n + (S.cargo[g] or 0) end
  return n
end

------------------------------------------------------------------ prices

local KIND_N = { hub = 8, town = 6, rock = 4 }

function R.stock(S, sys)
  S.stk = S.stk or {}
  if S.stk[sys] then return S.stk[sys] end
  local p = S.map.sys[sys]
  local r = G.stream(S.seed, 300 + sys)
  local set, list = { [p.makes] = true, [p.needs] = true }, { p.makes, p.needs }
  while #list < (KIND_N[p.kind] or 6) do
    local g = r.range(1, #D.GOODS)
    if not set[g] then set[g] = true; list[#list + 1] = g end
  end
  table.sort(list)
  S.stk[sys] = list
  return list
end

function R.price(S, sys, g)
  S.pc = S.pc or {}
  local key = (S.day // 3) * 100000 + sys * 100 + g
  if S.pc[key] then return S.pc[key] end
  local p = S.map.sys[sys]
  local f = 100
  if p.makes == g then f = R.P.makes elseif p.needs == g then f = R.P.needs end
  local h = G.stream(S.seed, 100 + sys * 17 + g * 131 + (S.day // 3) * 977)
  f = f + h.range(-12, 12)
  local v = math.max(2, D.BASE[g] * f // 100)
  S.pc[key] = v
  return v
end

-- percent shift from a haggle at this visit: positive is in the player's favour
function R.haggle_pct(S)
  if S.hag and S.hag.arr == S.arr then return S.hag.pct end
  return 0
end

-- market depth: crates bought push the price up, crates sold push it down, easing by 2 crates a day
local function impact_n(S, sys, g)
  local t = S.imp and S.imp[sys * 100 + g]
  if not t then return 0 end
  local n, e = t.n, (S.day - t.d) * R.P.ease
  if n > 0 then return math.max(0, n - e) end
  return math.min(0, n + e)
end
R.impact_n = impact_n
local function add_impact(S, sys, g, dn)
  S.imp = S.imp or {}
  S.imp[sys * 100 + g] = { n = impact_n(S, sys, g) + dn, d = S.day }
end
-- how many percent one crate moves the price: a port can only drink so much fine art
function R.depth(g)
  return R.P.impact * (D.BASE[g] >= 80 and R.P.lux or R.P.mid)
end
function R.level(S, sys, g)
  local pm = math.max(30, math.min(220, 100 + R.depth(g) * impact_n(S, sys, g)))
  return R.price(S, sys, g) * pm // 100
end

function R.buy_price(S, g) return math.max(1, R.level(S, S.loc, g) * (100 - R.haggle_pct(S) - 2 * R.port_rep(S)) // 100) end
function R.is_stocked(S, g)
  for _k, x in ipairs(R.stock(S, S.loc)) do if x == g then return true end end
  return false
end
-- goods the market deals in, plus anything you carry that it does not stock (bought at a salvage rate)
function R.rows(S)
  local rows, have = {}, {}
  for _k, g in ipairs(R.stock(S, S.loc)) do rows[#rows + 1] = { g = g, stocked = true }; have[g] = true end
  for g = 1, #D.GOODS do if (S.cargo[g] or 0) > 0 and not have[g] then rows[#rows + 1] = { g = g, stocked = false } end end
  return rows
end
function R.sell_price(S, g)
  local v = R.level(S, S.loc, g) * 85 // 100 * (100 + R.haggle_pct(S) + 2 * R.port_rep(S)) // 100
  if not R.is_stocked(S, g) then v = v * 70 // 100 end
  return math.max(1, v)
end

-- -1 cheap here, 1 dear here, 0 ordinary
function R.trend(S, g)
  local p = S.map.sys[S.loc]
  if p.makes == g then return -1 elseif p.needs == g then return 1 end
  return 0
end

function R.can_haggle(S) return not (S.hag and S.hag.arr == S.arr) end

R.HAGGLE_PLUS = { 'Silver Tongue', 'Smooth Talk', 'Showman', 'Gambler' }
function R.haggle_check(S) return R.check(S, 3, 9, R.HAGGLE_PLUS) end

function R.haggle(S)
  local ck = R.roll(S, 3, 9, R.HAGGLE_PLUS)
  S.hag = { arr = S.arr, pct = ck.ok and 8 or -5 }
  return ck
end

function R.buy(S, g, n)
  if not R.is_stocked(S, g) then return 0, 'Not sold here.' end
  local room = R.hold_cap(S) - R.hold_used(S)
  local got, spent = 0, 0
  while got < n and got < room do
    local pr = R.buy_price(S, g)
    if S.cr < pr then break end
    S.cr = S.cr - pr; spent = spent + pr; got = got + 1
    S.cargo[g] = (S.cargo[g] or 0) + 1
    add_impact(S, S.loc, g, 1)
  end
  if got == 0 then return 0, room <= 0 and 'Your hold is full.' or 'Not enough credits.' end
  return got, 'Bought ' .. got .. ' ' .. D.GOODS[g]:lower() .. ' for ' .. spent .. '.'
end

function R.sell(S, g, n)
  local have = S.cargo[g] or 0
  n = math.min(n, have)
  if n <= 0 then return 0, 'Nothing to sell.' end
  local got = 0
  for _i = 1, n do
    got = got + R.sell_price(S, g)
    S.cargo[g] = S.cargo[g] - 1
    add_impact(S, S.loc, g, -1)
  end
  S.cr = S.cr + got
  return n, 'Sold ' .. n .. ' ' .. D.GOODS[g]:lower() .. ' for ' .. got .. '.'
end

------------------------------------------------------------------ morale and crew

R.BERTHS = 3
function R.morale_add(S, n) S.morale = math.max(0, math.min(5, (S.morale or 3) + n)) end

function R.free_berths(S) return (R.berths(S) - 1) - #S.hired end

local function clear_station(S, id)
  for k, v in pairs(S.stn or {}) do if v == id then S.stn[k] = nil end end
end

function R.is_hired(S, i) for _k, v in ipairs(S.hired) do if v == i then return true end end return false end

-- a day of arrivals: richer than last time lifts spirits
function R.arrive(S)
  local nw = R.net_worth(S)
  local prev = S.nwprev or nw
  if nw >= prev + 60 then R.morale_add(S, 1) end
  S.nwprev = nw
end

-- low morale at departure: someone may walk. Returns the candidate index or nil.
function R.walkout(S)
  if (S.morale or 3) > 1 or #S.hired == 0 then return nil end
  if R.rnd(S, 100) >= 40 then return nil end
  local pool, low = {}, 99
  for _k, i in ipairs(S.hired) do
    local rl = R.rel(S, i, 0)
    if S.cands[i].quirk.name ~= 'Loyal to a fault' and not S.cands[i].pqdone and rl < 3 then
      if rl < low then pool, low = { i }, rl elseif rl == low then pool[#pool + 1] = i end
    end
  end
  if #pool == 0 then return nil end
  local i = pool[R.rnd(S, #pool) + 1]
  for k, v in ipairs(S.hired) do if v == i then table.remove(S.hired, k); break end end
  S.gone[i] = true
  clear_station(S, i)
  S.morale = 2
  return i
end

-- the cantina offers up to two drifters who are not aboard and have not left, new every five days
function R.cantina(S)
  local pool = {}
  for i = 1, #S.cands do
    if not R.is_hired(S, i) and not S.gone[i] then pool[#pool + 1] = i end
  end
  local r = G.stream(S.seed, 6000 + (S.day - 1) // 5)
  local out = {}
  for _n = 1, math.min(2, #pool) do
    local k = r.int(#pool) + 1
    out[#out + 1] = pool[k]
    table.remove(pool, k)
  end
  return out
end

function R.hire_fee(cd) return R.wage(cd) * 2 end

function R.hire(S, i)
  local cd = S.cands[i]
  if R.free_berths(S) <= 0 then return false, 'No free berth. Dismiss someone from the crew screen first.' end
  local fee = R.hire_fee(cd)
  if S.cr < fee then return false, 'The signing fee is ' .. fee .. ' credits.' end
  S.cr = S.cr - fee
  S.hired[#S.hired + 1] = i
  R.morale_add(S, 1)
  return true
end

function R.dismiss(S, i)
  for k, v in ipairs(S.hired) do if v == i then table.remove(S.hired, k); break end end
  S.gone[i] = true
  clear_station(S, i)
  R.morale_add(S, -1)
end

function R.round_cost(S) return 8 * #R.party(S) end
function R.can_round(S) return S.rested ~= S.arr end
function R.round(S)
  local c = R.round_cost(S)
  if S.cr < c then return false, 'A round costs ' .. c .. ' credits.' end
  if not R.can_round(S) then return false, 'You already bought a round on this visit.' end
  S.cr = S.cr - c
  S.rested = S.arr
  R.morale_add(S, 1)
  for _k, m in ipairs(R.party(S)) do local c = R.cond(S, m.id); c.w, c.tired = 0, false end
  R.rel_bond(S, 9300)
  return true, R.rumor(S)
end

-- cycle a station through Auto, the Captain, then each hire
function R.cycle_station(S, key)
  local ids = { 0 }
  for _k, i in ipairs(S.hired) do ids[#ids + 1] = i end
  local cur = S.stn[key]
  if cur == nil then S.stn[key] = ids[1]; return end
  for k, v in ipairs(ids) do
    if v == cur then S.stn[key] = ids[k + 1]; return end
  end
  S.stn[key] = nil
end

------------------------------------------------------------------ crew wages

function R.wage(cd)
  local w = cd.wage
  local og = D.ORIGINS[cd.origin].trait
  if og == 'Hardscrabble' then w = w * 90 // 100 end
  if cd.quirk.name == 'Gambler' and not cd.pqdone then w = w + w // 10 end
  if cd.quirk.name == 'Frugal' then w = math.max(10, w - 5) end
  return w * R.P.wage // 100
end

function R.weekly(S)
  local t = 0
  for _k, i in ipairs(S.hired) do t = t + R.wage(S.cands[i]) end
  return t * (100 - R.wage_cut(S)) // 100
end

-- pay for every week boundary crossed between two days
local function pay_weeks(S, d0, d1)
  local w0, w1 = (d0 - 1) // 7, (d1 - 1) // 7
  local msg = R.inst_check(S)
  for _w = w0 + 1, w1 do
    local due = R.weekly(S) + S.owed
    if due > 0 then
      local pay = math.min(due, S.cr)
      S.cr = S.cr - pay
      S.owed = due - pay
      if pay < due then
        R.morale_add(S, -2)
        for _k, i in ipairs(S.hired) do R.rel_add(S, i, 0, -1) end
      elseif R.mod(S, 5) == 2 then R.morale_add(S, 1) end
      local fight = R.rel_drift(S)
      if fight then msg = (msg and (msg .. ' ') or '') .. fight end
      msg = (pay >= due and ('Paid the crew ' .. pay .. ' credits.') or ('Paid ' .. pay .. ' of ' .. due .. '. The crew is owed ' .. S.owed .. '.')) .. (msg and (' ' .. msg) or '')
    end
  end
  return msg
end

function R.pay_days(S, d0, d1) return pay_weeks(S, d0, d1) end

function R.settle(S)
  if S.owed > 0 and S.cr > 0 then
    local pay = math.min(S.owed, S.cr)
    S.cr = S.cr - pay; S.owed = S.owed - pay
    return 'Paid back wages, ' .. pay .. ' credits.'
  end
end

------------------------------------------------------------------ routes and fuel

function R.edge(S, a, b)
  for i, e in ipairs(S.map.edges) do
    if (e.a == a and e.b == b) or (e.a == b and e.b == a) then return e, i end
  end
end

function R.fuel_cost(S, e)
  local v, mk = R.mod(S, 1)
  local per = v > 0 and (R.mod_vals(1, v, mk)) or 10
  if R.mod(S, 2) > 0 then per = per + 1 end
  if R.has_role(S, 'Deckhand') and R.hold_used(S) > 0 then per = per - 1 end
  return e.jumps * per
end

function R.neighbours(S)
  local out = {}
  for _k, b in ipairs(S.map.sys[S.loc].adj) do out[#out + 1] = b end
  return out
end

function R.reveal(S, i)
  S.map.known[i] = true
  for _k, b in ipairs(S.map.sys[i].adj) do S.map.known[b] = true end
end

function R.min_cost(S)
  local m = 1e9
  for _k, b in ipairs(R.neighbours(S)) do
    local e = R.edge(S, S.loc, b)
    m = math.min(m, R.fuel_cost(S, e))
  end
  return m
end

------------------------------------------------------------------ port services

local REFUEL = { hub = 2, town = 3, rock = 5 }
local REPAIR = { hub = 12, town = 15, rock = 20 }
function R.fuel_price(S) return REFUEL[S.map.sys[S.loc].kind] end
function R.repair_price(S)
  local p = REPAIR[S.map.sys[S.loc].kind]
  if R.has_role(S, 'Engineer') then p = p - 3 end
  return p
end

function R.refuel(S, n)
  local room = R.fuel_max(S) - S.fuel
  n = math.min(n, room, S.cr // R.fuel_price(S))
  if n <= 0 then return 0 end
  S.cr = S.cr - n * R.fuel_price(S); S.fuel = S.fuel + n
  return n
end

function R.repair(S, n)
  local room = R.hull_max(S) - S.hull
  n = math.min(n, room, S.cr // R.repair_price(S))
  if n <= 0 then return 0 end
  S.cr = S.cr - n * R.repair_price(S); S.hull = S.hull + n
  return n
end

------------------------------------------------------------------ a run

function R.start(S)
  S.day, S.cr, S.owed, S.rn, S.arr = 1, R.START_CR, 0, 0, 1
  R.set_terms(S, R.TERMS)
  S.loc = S.map.home
  S.fuel = R.fuel_max(S)
  S.hull = R.hull_max(S)
  S.cargo = {}
  S.hag, S.ev, S.over, S.note = nil, nil, nil, nil
  S.stk, S.pc, S.imp = nil, nil, nil
  S.sold_total = 0
  S.morale, S.stn, S.gone, S.rested = 3, {}, {}, nil
  S.debt, S.paid, S.missed, S.inst, S.rep, S.side, S.arc = R.NOTE, 0, 0, 0, { 0, 0, 0 }, nil, 0
  S.tows, S.px, S.alert = 0, {}, nil
  S.nwprev = R.net_worth(S)
  R.reveal(S, S.loc)
end

function R.net_worth(S)
  local v = S.cr - S.owed
  for g = 1, #D.GOODS do v = v + (S.cargo[g] or 0) * D.BASE[g] * 8 // 10 end
  return v
end

function R.rank(v)
  if v < 800 then return 'Down on your luck' elseif v < 1600 then return 'Scraping by'
  elseif v < 3200 then return 'A working captain' elseif v < 5500 then return 'Name on the Rim' end
  return 'Rim legend'
end

-- credits needed to fuel the cheapest jump out of here
function R.fuel_short(S)
  local need = R.min_cost(S) - S.fuel
  return need > 0 and need * R.fuel_price(S) or 0
end
-- true when spending n would leave an empty hold and too little to fuel a jump
function R.strands(S, n)
  return R.hold_used(S) == 0 and S.cr - n < R.fuel_short(S)
end

-- an Ariati tow: fills the tank and adds the bill to the note, twice a season
R.TOWS, R.TOW_FEE = 2, 100
function R.tow(S)
  local fill = R.fuel_max(S) - S.fuel
  local bill = fill * R.fuel_price(S) + R.TOW_FEE
  S.fuel = R.fuel_max(S)
  S.debt = (S.debt or 0) + bill
  S.tows = (S.tows or 0) + 1
  S.flags = S.flags or {}
  S.flags.debt_free = nil
  local left = R.TOWS - S.tows
  S.alert = 'Stranded. An Ariati tanker fills the tank and adds ' .. bill .. ' credits to the note. ' ..
    (left > 0 and 'They will do it once more this season.' or 'They will not do it again.')
  return bill
end

-- ends: out of days, or stranded with nothing to sell and no fuel money, once the tows are used
function R.check_end(S)
  if S.day > R.DAYS then S.over = 'time'; return true end
  if R.hold_used(S) == 0 and S.cr < R.fuel_short(S) then
    if (S.tows or 0) < R.TOWS then R.tow(S); return false end
    S.over = 'stranded'; return true
  end
  return false
end

-- prices the player has seen: what each port pays for every good, and the day it was seen
function R.note_prices(S)
  S.px = S.px or {}
  local t = { d = S.day }
  for g = 1, #D.GOODS do t[g] = R.sell_price(S, g) end
  S.px[S.loc] = t
end
-- the best price seen for a good at another port: port, price, day
function R.best_seen(S, g)
  local bp, bi, bd = 0, nil, nil
  for i, t in pairs(S.px or {}) do
    if i ~= S.loc and t[g] and t[g] > bp then bp, bi, bd = t[g], i, t.d end
  end
  return bi, bp, bd
end

------------------------------------------------------------------ events

local function lose_cargo(S, frac_num, frac_den)
  local lost = 0
  for g = 1, #D.GOODS do
    local q = S.cargo[g] or 0
    local l = q * frac_num // frac_den
    if l == 0 and q > 0 and frac_num > 0 then l = 1 end
    S.cargo[g] = q - l; lost = lost + l
  end
  return lost
end

local function damage(S, n)
  local extra = 0
  if S.hull - n < 1 then extra = n - (S.hull - 1); n = S.hull - 1 end
  S.hull = S.hull - n
  local lost = 0
  if extra > 0 then lost = lose_cargo(S, 1, 3) end
  return lost
end

-- build the event for a trip (pure: same inputs, same event), or nil
function R.make_event(S, kind, ei, k)
  local e = S.map.edges[ei]
  local r = G.stream(S.seed, 7000 + k)
  local ev = { kind = kind, ei = ei, k = k }
  if kind == 'raid' then ev.diff = 8 + (e.type == 'raider' and 2 or 0) + (r.chance(30) and 1 or 0)
  elseif kind == 'wreck' then ev.good = r.range(1, #D.GOODS); ev.qty = r.range(2, 4); ev.cash = r.range(40, 100)
  elseif kind == 'patrol' then ev.fine = r.range(40, 70) end
  return ev
end

function R.event_text(S, ev)
  if ev.kind == 'storm' then return 'Storm', 'A ring storm boils across the lane. Ice and static shred the scanners.'
  elseif ev.kind == 'raid' then return 'Raiders', 'Two ships drop out of the dark and lock weapons. A voice offers terms.'
  elseif ev.kind == 'wreck' then return 'A drifting wreck', 'A dead hull tumbles slowly off the lane. The airlock is still sealed.'
  else
    if R.hold_used(S) == 0 then return 'Patrol stop', 'A Marshal cutter waves you over. They scan an empty hold and let you go, a day later.' end
    return 'Patrol stop', 'A Marshal cutter waves you over for an inspection.'
  end
end

local function contraband(S)
  local n = 0
  for g in pairs(D.CONTRA) do n = n + (S.cargo[g] or 0) end
  return n
end

function R.seize(S)
  for g in pairs(D.CONTRA) do S.cargo[g] = 0 end
end

-- choices: label, check spec (stat, diff, plus) or nil, enabled flag, key
function R.choices(S, ev)
  local out = {}
  if ev.kind == 'storm' then
    out[1] = { key = 'fly', label = 'Fly through', stat = 5, diff = 10, plus = { 'Steady Hand', 'Born Flyer' }, fail = 'Fail: hull 1, fuel 6' }
    out[2] = { key = 'skirt', label = 'Skirt the edge', note = 'costs a day and 5 fuel' }
  elseif ev.kind == 'raid' then
    local toll = math.max(40, S.cr * 15 // 100)
    out[1] = { key = 'pay', label = 'Pay the toll', note = toll .. ' credits' }
    out[2] = { key = 'run', label = 'Run for it', stat = 5, diff = ev.diff + 1, plus = { 'Steady Hand', 'Born Flyer' }, fail = 'Fail: hull 2, a third of the cargo' }
    out[3] = { key = 'bluff', label = 'Bluff them', stat = 3, diff = ev.diff + 2, plus = { 'Silver Tongue', 'Smooth Talk', 'Showman' }, fail = 'Fail: half the cargo' }
    out[4] = { key = 'fight', label = 'Shoot it out', stat = 4, diff = ev.diff + 1, plus = { 'Quick Draw', 'Hothead' },
               note = 'ship to ship, turn by turn' }
  elseif ev.kind == 'wreck' then
    out[1] = { key = 'board', label = 'Board it', stat = 2, diff = 9, plus = { 'Book Smart', 'Jury Rig', 'Night Owl' }, fail = 'Fail: hull 1' }
    out[2] = { key = 'leave', label = 'Fly on' }
  else
    if R.hold_used(S) == 0 then
      out[1] = { key = 'wave', label = 'Continue' }
    else
      local c = contraband(S)
      if c > 0 then
        out[1] = { key = 'hand', label = 'Hand it over', note = 'lose the contraband' }
        out[2] = { key = 'bribe', label = 'Bribe the officer', stat = 3, diff = 10, plus = { 'Jailbird', 'Smooth Talk', 'Silver Tongue' }, fail = 'Fail: lose it and a fine of ' .. ev.fine }
        out[3] = { key = 'hide', label = 'Hide it', stat = 6, diff = 9 + (c > 5 and 1 or 0) - R.hide_bonus(S), plus = { 'Back Lane Kid', 'Slip Away', 'Jailbird' }, fail = 'Fail: lose it and a fine of ' .. ev.fine }
        out[4] = { key = 'fight', label = 'Open fire', note = 'ship to ship, turn by turn' }
      else
        out[1] = { key = 'wave', label = 'Continue', note = 'the hold is clean' }
        out[2] = { key = 'fight', label = 'Open fire', note = 'ship to ship, turn by turn' }
      end
    end
  end
  return out
end

-- apply a choice, return result lines
function R.resolve(S, ev, ch)
  local L = {}
  local function add(s) L[#L + 1] = s end
  local k = ch.key
  local ck = nil
  local d0 = S.day
  if ch.stat then ck = R.roll(S, ch.stat, ch.diff, ch.plus); add(R.roll_text(ck)); if not ck.ok then R.morale_add(S, -1) end end
  if ev.kind == 'storm' then
    if k == 'fly' then
      if ck.ok then add('You ride the storm out and shave a little time off the trip.'); S.fuel = math.max(0, S.fuel - 2)
      else
        local lost = damage(S, 1); S.fuel = math.max(0, S.fuel - 6)
        add('The hull takes a beating and the burn runs hot. Hull down 1, fuel down 6.')
        if lost > 0 then add('Crates tore loose and were lost.') end
      end
    else
      S.fuel = math.max(0, S.fuel - 5); S.day = S.day + 1
      add('You edge round the storm. A day and 5 fuel gone, nothing worse.')
    end
  elseif ev.kind == 'raid' then
    if k == 'pay' then
      local toll = math.max(40, S.cr * 15 // 100)
      if S.cr >= toll then S.cr = S.cr - toll; add('You pay ' .. toll .. ' credits and they let you pass.')
      else local n = lose_cargo(S, 1, 2); S.cr = 0; add('You cannot cover it. They take your credits and ' .. n .. ' crates.') end
    elseif k == 'run' then
      if ck.ok then S.fuel = math.max(0, S.fuel - 4); add('You burn hard and leave them behind. Fuel down 4.')
      else
        local lost = damage(S, 2); local n = lose_cargo(S, 1, 3)
        add('They catch you and rake the hull. Hull down 2, ' .. (n + lost) .. ' crates taken.')
      end
    elseif k == 'bluff' then
      if ck.ok then add('The raiders blink first and peel away.')
      else local n = lose_cargo(S, 1, 2); add('They see through it and strip your hold. ' .. n .. ' crates taken.') end
    else
      if ck.ok then local loot = 60 + ev.diff * 8; S.cr = S.cr + loot; add('You cripple one and scoop the loot, ' .. loot .. ' credits.')
      else local lost = damage(S, 3); add('They hit harder than you hoped. Hull down 3.'); if lost > 0 then add('Crates burned off the racks.') end
        local h = R.hurt(S); if h then add(h) end end
    end
  elseif ev.kind == 'wreck' then
    if k == 'board' then
      if ck.ok then
        local room = R.hold_cap(S) - R.hold_used(S)
        local n = math.min(room, ev.qty)
        if n > 0 then S.cargo[ev.good] = (S.cargo[ev.good] or 0) + n; add('You haul out ' .. n .. ' crates of ' .. D.GOODS[ev.good]:lower() .. '.')
        else S.cr = S.cr + ev.cash; add('No room in the hold, so you strip ' .. ev.cash .. ' credits of fittings.') end
        local pn = 1 + R.rnd(S, 2); S.parts = (S.parts or 0) + pn; add('You pry loose ' .. pn .. (pn == 1 and ' spare part.' or ' spare parts.'))
      else damage(S, 1); add('A pressure door slams and the wreck lurches. Hull down 1.') end
    else add('You leave the dead ship to its drift.') end
  else
    if k == 'wave' then add(R.hold_used(S) == 0 and 'The cutter loses interest. One day lost.' or 'They wave you through.')
      if R.hold_used(S) == 0 then S.day = S.day + 1 end
    elseif k == 'hand' then R.seize(S); add('The Marshals seize the contraband and let you go.')
    elseif k == 'bribe' then
      if ck.ok then add('A folded note changes hands. The cutter turns away.')
      else R.seize(S); local f = math.min(S.cr, ev.fine); S.cr = S.cr - f; add('The officer is not for sale. Contraband seized and a fine of ' .. f .. '.') end
    else
      if ck.ok then add('The scan sweeps past your hidden hold.')
      else R.seize(S); local f = math.min(S.cr, ev.fine); S.cr = S.cr - f; add('They find the stash. Contraband seized and a fine of ' .. f .. '.') end
    end
  end
  if S.day > d0 then local m = pay_weeks(S, d0, S.day); if m then add(m) end end
  return L
end

-- fly the chosen lane. Returns nil and a reason, or a table { lines = {...}, ev = event or nil }
-- Burn: a Stovepipe Drive can run hot once a week and cover a fuel shortfall, at the cost of 1 hull
function R.burn_short(S) local v, mk = R.mod(S, 1); return v == 1 and (4 + 2 * mk) or 0 end
function R.can_burn(S, e)
  local need = R.fuel_cost(S, e) - S.fuel
  return need > 0 and need <= R.burn_short(S) and S.burnwk ~= (S.day - 1) // 7 and S.hull > 1
end

function R.travel(S, dest, burn)
  local e, ei = R.edge(S, S.loc, dest)
  if not e then return nil, 'No lane from here.' end
  local cost = R.fuel_cost(S, e)
  if burn and R.can_burn(S, e) then
    cost = S.fuel
    S.hull = S.hull - 1
    S.burnwk = (S.day - 1) // 7
  end
  if S.fuel < cost then return nil, 'Not enough fuel. This lane needs ' .. cost .. '.' end
  local d0 = S.day
  S.fuel = S.fuel - cost
  S.day = S.day + e.jumps
  for _k, key in ipairs({ 'helm', 'engine', 'guns', 'medbay' }) do
    local m = R.station_member(S, key)
    if m then R.work(S, m.id, e.jumps) end
  end
  local lines = {}
  local m = pay_weeks(S, d0, S.day)
  if m then lines[#lines + 1] = m end
  S.loc = dest
  S.arr = S.arr + 1
  R.reveal(S, dest)
  local kind = nil
  if e.storm then kind = 'storm'
  elseif R.rnd(S, 100) < e.risk * 10 then
    if e.type == 'patrol' then kind = 'patrol'
    elseif e.type == 'raider' then kind = 'raid'
    else kind = (R.rnd(S, 100) < 60) and 'raid' or 'wreck' end
  end
  local ev = nil
  if kind then ev = R.make_event(S, kind, ei, S.day * 31 + dest) end
  return { lines = lines, ev = ev, cost = cost }
end


------------------------------------------------------------------ episodes

R.EP = EP
R.EP_CHANCE = 75 -- percent of arrival days that bring an episode

function R.ep_by_id(id) for _k, e in ipairs(EP) do if e.id == id then return e end end end

local function role_aboard(S, ri)
  for _k, i in ipairs(S.hired) do if S.cands[i].role == ri then return true end end
  return false
end

-- the hand an episode is about: a hired crew member, picked by day so a reload agrees
function R.ep_mate(S)
  if S.ep and S.ep.who and S.cands[S.ep.who] then return S.cands[S.ep.who] end
  if #S.hired == 0 then return nil end
  return S.cands[S.hired[(S.epday or S.day) % #S.hired + 1]]
end

-- a neighbouring system to point at
function R.ep_near(S)
  local adj = S.map.sys[S.loc].adj
  return adj[(S.epday or S.day) % #adj + 1]
end

function R.ep_ok(S, e)
  if e.quest or e.arc then return false end
  local n = e.need or {}
  S.seen = S.seen or {}
  S.flags = S.flags or {}
  if S.seen[e.id] then return false end
  if n.kinds and not n.kinds[S.map.sys[S.loc].kind] then return false end
  if n.min_day and S.day < n.min_day then return false end
  if n.flag and not S.flags[n.flag] then return false end
  if n.noflag and S.flags[n.noflag] then return false end
  if n.hired and #S.hired == 0 then return false end
  if n.berth and R.free_berths(S) <= 0 then return false end
  if n.missing and role_aboard(S, n.missing) then return false end
  return R.ep_more_ok(S, n)
end

-- the newer conditions: act, faction standing, side taken, captain background, cargo, condition aboard
function R.ep_more_ok(S, n)
  if n.act and not n.act[R.act(S)] then return false end
  if n.rep and R.rep(S, n.rep[1]) < n.rep[2] then return false end
  if n.repmax and R.rep(S, n.repmax[1]) > n.repmax[2] then return false end
  if n.side and S.side ~= n.side then return false end
  if n.bg and S.cap.bg ~= n.bg then return false end
  if n.cargo and R.hold_used(S) == 0 then return false end
  if n.contra then local c = 0; for g in pairs(D.CONTRA) do c = c + (S.cargo[g] or 0) end; if c == 0 then return false end end
  if n.hurt and not R.anyone_hurt(S) then return false end
  if n.morale_max and (S.morale or 3) > n.morale_max then return false end
  if n.morale_min and (S.morale or 3) < n.morale_min then return false end
  if n.debt and (S.debt or 0) <= 0 then return false end
  return true
end

-- the six story beats fire in order, whatever the dice say
function R.arc_due(S)
  local nxt = (S.arc or 0) + 1
  for _k, e in ipairs(EP) do
    if e.arc == nxt then
      local n = e.need or {}
      local ok = (not n.min_day or S.day >= n.min_day) and (not n.flag or (S.flags and S.flags[n.flag]))
        and (not n.noflag or not (S.flags and S.flags[n.noflag])) and R.ep_more_ok(S, n)
      if ok then return e end
    end
  end
  return nil
end

-- called on arrival: maybe queue today's episode. Seeded by day and port, so reloads agree.
function R.ep_queue(S)
  if S.epday == S.day then return false end
  local beat = R.arc_due(S)
  if beat then
    S.epday = S.day
    S.ep = { id = beat.id, stage = 'choose', page = 1 }
    return true
  end
  local quests = R.pq_ready(S)
  local r = G.stream(S.seed, 9100 + S.day * 31 + S.loc)
  if r.int(100) >= R.EP_CHANCE then return false end
  if #quests > 0 and r.int(100) < 45 then
    local q = quests[r.int(#quests) + 1]
    S.epday = S.day
    S.ep = { id = q.id, stage = 'choose', who = q.who, page = 1 }
    return true
  end
  local recruit, rest = {}, {}
  for _k, e in ipairs(EP) do
    if R.ep_ok(S, e) then
      if e.need and e.need.missing then recruit[#recruit + 1] = e else rest[#rest + 1] = e end
    end
  end
  local pick
  if #recruit > 0 and (#rest == 0 or r.int(100) < 40) then pick = recruit[r.int(#recruit) + 1]
  elseif #rest > 0 then pick = rest[r.int(#rest) + 1] end
  if not pick then return false end
  S.epday = S.day
  S.ep = { id = pick.id, stage = 'choose', page = 1 }
  return true
end

-- long story text lives in the package data section (data/eptext.txt, written by prebuild.py);
-- an episode holds its number. Texts are in number order; only the last few read are kept, since the
-- whole file would take about 80 KB of the heap for the rest of the session.
local ETXT, EORD = {}, {}
local function etext(n)
  if ETXT[n] then return ETXT[n] end
  local got
  local P = ctx and ctx.package
  local ok, r = pcall(function() return P:open_text('eptext.txt', { max_bytes = 2000000, max_line_bytes = 512 }) end)
  if not (ok and r) then ok, r = pcall(function() return P:open_text('eptext.txt', { max_line_bytes = 512 }) end) end
  if ok and r and type(r) ~= 'string' then
    local want = n .. ' '
    while true do
      local ok2, line = pcall(function() return r:read_line() end)
      if not ok2 or line == nil then break end
      if line:sub(1, #want) == want then
        local part = line:sub(#want + 1)
        got = got and (got .. ' ' .. part) or part
      elseif got then break end
    end
    pcall(function() r:close() end)
  end
  if not got then return '(story text ' .. n .. ' missing from the package)' end
  ETXT[n] = got
  EORD[#EORD + 1] = n
  if #EORD > 6 then ETXT[table.remove(EORD, 1)] = nil end
  return got
end

function R.ep_tokens(S, s)
  if type(s) == 'number' then s = etext(s) end
  local mate = R.ep_mate(S)
  local near = R.ep_near(S)
  s = s:gsub('{cap}', S.cap.first):gsub('{ship}', 'the ' .. S.ship.name):gsub('{port}', S.map.sys[S.loc].name)
  s = s:gsub('{near}', near and S.map.sys[near].name or 'the next system'):gsub('{mate}', mate and mate.first or S.cap.first)
  s = s:gsub('{debt}', tostring(S.debt or 0)):gsub('{paid}', tostring(S.paid or 0)):gsub('{side}', S.side and R.FAC[S.side] or 'nobody')
  s = s:gsub('{full}', S.cap.first .. ' ' .. S.cap.last)
  local ni = R.next_inst(S)
  s = s:gsub('{due}', tostring(ni and math.max(0, ni.paid - (S.paid or 0)) or 0))
  local tg, tq = nil, 0
  for g = 1, #D.GOODS do if (S.cargo[g] or 0) > tq then tg, tq = g, S.cargo[g] end end
  s = s:gsub('{good}', tg and D.GOODS[tg]:lower() or 'cargo')
  -- a sentence that starts with a lower case "the ship" reads better capitalised
  s = s:gsub('^the ', 'The '):gsub('%. the ', '. The ')
  return s
end

function R.ep_choice_on(S, c)
  if c.cost and S.cr < c.cost then return false, 'You need ' .. c.cost .. ' credits for that.' end
  if c.ok and c.ok.fx and c.ok.fx.hire and R.free_berths(S) <= 0 then return false, 'No free berth aboard.' end
  return true
end

-- add a recruit from an episode: a new person with the role, hired at no signing fee
local function recruit(S, ri)
  S.recruits = S.recruits or {}
  local k = #S.recruits + 1
  local cd = G.recruit(S.seed, k, ri, S.cands, S.cap.first)
  S.recruits[k] = ri
  S.cands[#S.cands + 1] = cd
  S.hired[#S.hired + 1] = cd.id
  return cd
end

-- grow the map past the pointed at system
local function expand(S, kind)
  S.added = S.added or {}
  local k = #S.added + 1
  -- try the system the story points at, then the rest of the known map
  local tries = { R.ep_near(S) or S.loc }
  for j = 1, #S.map.sys do if S.map.known[j] and j ~= tries[1] then tries[#tries + 1] = j end end
  local i, anchor
  for _t, a in ipairs(tries) do
    i = G.add_system(S.map, S.seed, k, a, kind)
    if i then anchor = a; break end
  end
  if not i then return nil end
  S.added[k] = { anchor, kind }
  S.map.known[i] = true
  S.map.known[anchor] = true
  return i
end

-- apply a choice's effects and describe them, one line per change
function R.ep_apply(S, fx)
  local L = {}
  local function add(s) L[#L + 1] = s end
  if fx.cr and fx.cr ~= 0 then
    local d = fx.cr < 0 and -math.min(S.cr, -fx.cr) or fx.cr
    S.cr = S.cr + d
    add(d >= 0 and ('Credits up ' .. d .. '.') or ('Credits down ' .. -d .. '.'))
  end
  if fx.parts and fx.parts ~= 0 then
    local d = math.max(-(S.parts or 0), fx.parts)
    S.parts = (S.parts or 0) + d
    if d ~= 0 then add(d > 0 and (d .. (d == 1 and ' spare part.' or ' spare parts.')) or ('Lost ' .. -d .. (d == -1 and ' spare part.' or ' spare parts.'))) end
  end
  if fx.cargo then
    local g = fx.cargo[1] == 0 and S.map.sys[S.loc].makes or fx.cargo[1]
    local n = math.min(fx.cargo[2], math.max(0, R.hold_cap(S) - R.hold_used(S)))
    if n > 0 then S.cargo[g] = (S.cargo[g] or 0) + n; add(n .. ' crates of ' .. D.GOODS[g]:lower() .. ' aboard.')
    else add('No room in the hold for the ' .. D.GOODS[g]:lower() .. '.') end
  end
  if fx.fuel and fx.fuel ~= 0 then
    local was = S.fuel
    S.fuel = math.max(0, math.min(R.fuel_max(S), S.fuel + fx.fuel))
    if S.fuel ~= was then add(S.fuel > was and ('Fuel up ' .. (S.fuel - was) .. '.') or ('Fuel down ' .. (was - S.fuel) .. '.')) end
  end
  if fx.hull and fx.hull ~= 0 then
    local was = S.hull
    S.hull = math.max(1, math.min(R.hull_max(S), S.hull + fx.hull))
    if S.hull ~= was then add(S.hull > was and ('Hull up ' .. (S.hull - was) .. '.') or ('Hull down ' .. (was - S.hull) .. '.')) end
  end
  if fx.morale and fx.morale ~= 0 then
    R.morale_add(S, fx.morale)
    add(fx.morale > 0 and 'Morale up.' or 'Morale down.')
  end
  if fx.day and fx.day > 0 then
    add(fx.day == 1 and 'A day passes.' or (fx.day .. ' days pass.'))
    for _k, l in ipairs(R.rest(S, fx.day)) do add(l) end
  end
  if fx.rel then
    local m = R.ep_mate(S)
    if m then R.rel_add(S, m.id, 0, fx.rel) end
  end
  if fx.hurt then
    local h = R.hurt(S)
    if h then add(h) end
  end
  if fx.rep then
    for k = 1, #fx.rep, 2 do
      local f, n = fx.rep[k], fx.rep[k + 1]
      if f == 0 then f = S.side end
      if f then
        R.rep_add(S, f, n)
        add('Standing with ' .. R.FAC[f] .. ' ' .. (n > 0 and 'rises' or 'falls') .. ': ' .. R.rep_word(R.rep(S, f)) .. '.')
      end
    end
  end
  if fx.sell or fx.dump then
    local tg, tq = nil, 0
    for g = 1, #D.GOODS do if (S.cargo[g] or 0) > tq then tg, tq = g, S.cargo[g] end end
    if tg then
      if fx.sell then
        local v = tq * D.BASE[tg] * fx.sell // 100
        S.cargo[tg] = 0; S.cr = S.cr + v
        add('Sold ' .. tq .. ' crates of ' .. D.GOODS[tg]:lower() .. ' for ' .. v .. '.')
      else
        local n = math.min(tq, fx.dump)
        S.cargo[tg] = tq - n
        add('Lost ' .. n .. ' crates of ' .. D.GOODS[tg]:lower() .. '.')
      end
    end
  end
  if fx.side then S.side = fx.side; add('You stand with ' .. R.FAC[fx.side] .. ' now.') end
  if fx.note and fx.note ~= 0 then
    if fx.note < 0 then
      local d = math.min(-fx.note, S.debt or 0)
      S.debt = (S.debt or 0) - d; S.paid = (S.paid or 0) + d
      if d > 0 then add('The note is down ' .. d .. ', to ' .. S.debt .. '.') end
      if S.debt == 0 then S.flags = S.flags or {}; S.flags.debt_free = true end
    else
      S.debt = (S.debt or 0) + fx.note; add('The note is up ' .. fx.note .. ', to ' .. S.debt .. '.')
    end
  end
  if fx.flag then S.flags = S.flags or {}; S.flags[fx.flag] = true end
  if fx.flag2 then S.flags = S.flags or {}; S.flags[fx.flag2] = true end
  if fx.hire then
    if R.free_berths(S) > 0 then
      local cd = recruit(S, fx.hire)
      add(cd.first .. ' ' .. cd.last .. ' joins the crew as ' .. D.ROLES[fx.hire].name .. ', ' .. R.wage(cd) .. ' a week.')
    else add('There is no free berth, so the offer goes nowhere.') end
  end
  if fx.reveal then
    local i = expand(S, fx.reveal)
    if i then add('A new system on your chart: ' .. S.map.sys[i].name .. ', past ' .. S.map.sys[S.map.sys[i].adj[1]].name .. '.')
    else S.cr = S.cr + 40; add('The numbers lead nowhere you can fly, but they sell for 40 credits.') end
  end
  return L
end

-- a short line for what an outcome costs or gives, for the choice card before the roll
function R.fx_brief(fx)
  if not fx then return 'nothing changes' end
  local t = {}
  local function sg(n) return n > 0 and ('+' .. n) or tostring(n) end
  if fx.cr and fx.cr ~= 0 then t[#t + 1] = sg(fx.cr) .. ' credits' end
  if fx.hull and fx.hull ~= 0 then t[#t + 1] = 'hull ' .. sg(fx.hull) end
  if fx.fuel and fx.fuel ~= 0 then t[#t + 1] = 'fuel ' .. sg(fx.fuel) end
  if fx.parts and fx.parts ~= 0 then t[#t + 1] = (fx.parts < 0 and 'a part lost' or (sg(fx.parts) .. ' parts')) end
  if fx.morale and fx.morale ~= 0 then t[#t + 1] = fx.morale < 0 and 'morale down' or 'morale up' end
  if fx.day and fx.day > 0 then t[#t + 1] = fx.day == 1 and 'a day' or (fx.day .. ' days') end
  if fx.hurt then t[#t + 1] = 'someone hurt' end
  if fx.dump then t[#t + 1] = 'cargo lost' end
  if fx.note and fx.note > 0 then t[#t + 1] = 'note +' .. fx.note end
  if fx.rep then
    local dn = false
    for k = 2, #fx.rep, 2 do if fx.rep[k] < 0 then dn = true end end
    if dn then t[#t + 1] = 'standing falls' end
  end
  if fx.fight then t[#t + 1] = 'a fight' end
  if #t == 0 then return 'nothing lost' end
  return table.concat(t, ', ')
end

-- roll a choice and resolve it. Returns the lines to show and a fight to start, if any.
function R.ep_resolve(S, e, c)
  local L = {}
  local out = c.ok
  if c.stat then
    -- homework done in part one of the final job makes part two easier
    local diff = c.diff - ((e.arc == 6 and S.flags and S.flags.job_warned) and 1 or 0)
    local ck = R.roll(S, c.stat, diff, c.plus)
    L[#L + 1] = R.roll_text(ck)
    out = ck.ok and c.ok or c.fail
  end
  L[#L + 1] = R.ep_tokens(S, out.t)
  local fx = out.fx or {}
  for _k, l in ipairs(R.ep_apply(S, fx)) do L[#L + 1] = l end
  if e.quest then
    local who = S.ep and S.ep.who
    local cd = who and S.cands[who]
    if cd then
      local q = R.pq(S, who)
      q.d = S.day
      if out == c.ok then
        q.s = q.s + 1
        R.rel_add(S, who, 0, q.s >= 3 and 2 or 1)
        if q.s >= 3 then
          cd.pqdone = true
          local ro = D.ROLES[cd.role]
          L[#L + 1] = cd.first .. '\'s quest is done. ' .. D.STATS[ro.pri] .. ' up 1, and ' .. cd.first .. ' will not walk out on the ship.'
          if cd.quirk.name == 'Gambler' then L[#L + 1] = 'The gambling habit is under control: no more wage premium.' end
          R.morale_add(S, 1)
        else
          L[#L + 1] = cd.first .. '\'s quest moves on: step ' .. q.s .. ' of 3 done.'
        end
      else
        L[#L + 1] = 'The trail is not cold. It will come up again in a few days.'
      end
    end
  else
    S.seen = S.seen or {}
    S.seen[e.id] = true
    if e.arc then S.arc = e.arc end
  end
  return L, fx.fight
end


------------------------------------------------------------------ personal quests

-- each crew goal (the last sentence of a backstory) maps to one of six three step chains
R.CHAIN = { 'home', 'home', 'debt', 'past', 'kin', 'core', 'past', 'grudge', 'grudge', 'home' }
R.CHAIN_NAME = { home = 'A place of their own', debt = 'An old debt', past = 'An old name', kin = 'Lost family',
                 core = 'The Core worlds', grudge = 'An Ariati grudge' }
R.PQ_GAP = 4 -- days between quest steps

function R.goal(cd)
  for i, g in ipairs(D.GOALS) do
    if cd.story:sub(-#g) == g then return i end
  end
  return 1
end
function R.chain(cd) return R.CHAIN[R.goal(cd)] end

-- quest state per crew member: steps done and the day of the last step (or of joining)
function R.pq(S, cid)
  S.pq = S.pq or {}
  if not S.pq[cid] then S.pq[cid] = { s = 0, d = S.day } end
  return S.pq[cid]
end

function R.pq_ready(S)
  local out = {}
  for _k, cid in ipairs(S.hired) do
    local q = R.pq(S, cid)
    if q.s < 3 and S.day >= q.d + R.PQ_GAP then
      out[#out + 1] = { id = 'q_' .. R.chain(S.cands[cid]) .. '_' .. (q.s + 1), who = cid }
    end
  end
  return out
end

function R.pq_text(S, cid)
  local cd = S.cands[cid]
  local q = R.pq(S, cid)
  local nm = R.CHAIN_NAME[R.chain(cd)]
  if q.s >= 3 then return 'Quest, ' .. nm .. ': done. Loyal, ' .. D.STATS[D.ROLES[cd.role].pri] .. ' +1.' end
  return 'Quest, ' .. nm .. ': ' .. q.s .. ' of 3 steps.'
end

-- walking on by puts a quest off rather than ending it
function R.ep_skip(S, e)
  if e.quest then
    if S.ep and S.ep.who then R.pq(S, S.ep.who).d = S.day end
  else
    S.seen = S.seen or {}
    S.seen[e.id] = true
    if e.arc then S.arc = e.arc end
  end
end

------------------------------------------------------------------ rumors

local KIND_A = { hub = 'a hub port', town = 'a frontier town', rock = 'a rock and dock' }

-- a round at the cantina loosens tongues: a rumored system to scan for, or a market tip
function R.rumor(S)
  S.rum = S.rum or {}
  local r = G.stream(S.seed, 9500 + S.day * 17 + S.loc)
  local unseen = {}
  for i = 1, #S.map.sys do if not S.map.known[i] and not S.rum[i] then unseen[#unseen + 1] = i end end
  if #unseen > 0 and r.int(100) < 70 then
    local i = unseen[r.int(#unseen) + 1]
    local p = S.map.sys[i]
    S.rum[i] = true
    local past
    for _k, b in ipairs(p.adj) do if S.map.known[b] then past = S.map.sys[b].name end end
    return 'Rumor: a prospector swears there is ' .. KIND_A[p.kind] .. ' called ' .. p.name .. (past and (' out past ' .. past) or ' off the charts') ..
      ', and it makes ' .. D.GOODS[p.makes]:lower() .. '. It is marked on your map. Scan for it from the Fly screen.'
  end
  local known = {}
  for i = 1, #S.map.sys do if S.map.known[i] and i ~= S.loc then known[#known + 1] = i end end
  if #known == 0 then return nil end
  local p = S.map.sys[known[r.int(#known) + 1]]
  if r.int(2) == 0 then return 'Rumor: ' .. p.name .. ' is short of ' .. D.GOODS[p.needs]:lower() .. ' and paying well for it.' end
  return 'Rumor: ' .. p.name .. ' has ' .. D.GOODS[p.makes]:lower() .. ' piled up on the docks, going cheap.'
end

function R.rumored(S, i) return S.rum and S.rum[i] and not S.map.known[i] end

-- a scan from the bridge: Wits against 8, once a day per rumored system
function R.scan_rumor(S, i)
  S.scan = S.scan or {}
  if S.scan[i] == S.day then return false, 'You already swept that patch of sky today.' end
  S.scan[i] = S.day
  local ck = R.roll(S, 2, 8 - R.scan_bonus(S), { 'Book Smart', 'Night Owl' })
  if ck.ok then
    S.map.known[i] = true
    S.rum[i] = nil
    return true, R.roll_text(ck) .. ' ' .. S.map.sys[i].name .. ' comes up on the scope, right where the prospector said.'
  end
  return true, R.roll_text(ck) .. ' Nothing on the scope today. Try again tomorrow.'
end


------------------------------------------------------------------ crew condition: tired, injured, down

R.TIRED_AT = 6 -- work points before someone is Tired; Loyal to a fault holds out 2 longer

function R.cond(S, id)
  S.cond = S.cond or {}
  if not S.cond[id] then S.cond[id] = { w = 0, tired = false, hurt = 0, hd = 0 } end
  return S.cond[id]
end
function R.is_down(S, id) return S.cond and S.cond[id] and S.cond[id].hurt >= 2 end
function R.penalty(S, id)
  local c = S.cond and S.cond[id]
  if not c then return 0 end
  if c.hurt >= 1 then return c.tired and 2 or 1 end
  if c.tired then return 1 end
  return 0
end
function R.cond_word(S, id)
  local c = S.cond and S.cond[id]
  if not c then return nil end
  if c.hurt >= 2 then return 'Down' elseif c.hurt == 1 then return 'Injured' elseif c.tired then return 'Tired' end
  return nil
end

local function member_cd(S, id) return id ~= 0 and S.cands[id] or nil end
local function mname(S, id) return id == 0 and S.cap.first or S.cands[id].first end

function R.work(S, id, n)
  if id == nil then return end
  local c = R.cond(S, id)
  c.w = c.w + n
  local cd = member_cd(S, id)
  local at = R.TIRED_AT + ((cd and cd.quirk.name == 'Loyal to a fault') and 2 or 0)
  if c.w >= at then c.tired = true end
end

-- days for an injury to mend: 3, one less each for a fit Medic aboard, a staffed Medbay,
-- a Doctor captain and a Field Trained hand, never under 1
function R.mend_days(S)
  local d = 3
  local medic, field = false, false
  for _k, m in ipairs(R.party(S)) do
    if not R.is_down(S, m.id) then
      if m.role == 'Medic' then medic = true end
      if m.trait == 'Field Trained' then field = true end
    end
  end
  if medic then d = d - 1 end
  if field then d = d - 1 end
  if R.station_open(S, 'medbay') and R.station_member(S, 'medbay') then d = d - 1 end
  if D.CAP_BG[S.cap.bg].skill == 'Steady Hands' then d = d - 1 end
  return math.max(1, d)
end

-- hurt someone: a random fit hand is Injured, or an Injured one goes Down
function R.hurt(S, id)
  local party = R.party(S)
  if not id then
    local pool = {}
    for _k, m in ipairs(party) do if not R.is_down(S, m.id) then pool[#pool + 1] = m.id end end
    if #pool == 0 then return nil end
    id = pool[R.rnd(S, #pool) + 1]
  end
  local c = R.cond(S, id)
  c.hurt = math.min(2, c.hurt + 1)
  c.hd = S.day
  if c.hurt == 2 then return mname(S, id) .. ' is hurt badly and goes Down. Get them to a clinic or a Medic.' end
  return mname(S, id) .. ' is Injured.'
end

-- heal one step for the worst hurt, used by a Medic's Stim. Returns a line or nil.
function R.stim(S)
  local worst, wl = nil, 0
  for _k, m in ipairs(R.party(S)) do
    local c = R.cond(S, m.id)
    if c.hurt > wl then worst, wl = m, c.hurt end
  end
  if not worst then return nil end
  local c = R.cond(S, worst.id)
  c.hurt = c.hurt - 1
  c.hd = S.day
  return worst.name .. (c.hurt == 0 and ' is patched up and back on their feet.' or ' is stable again, but still Injured.')
end

function R.anyone_hurt(S)
  for _k, m in ipairs(R.party(S)) do if R.cond(S, m.id).hurt > 0 then return true end end
  return false
end

-- time passes: injuries mend, and on arrival anyone Down is stabilized at a clinic or by a Medic, or lost
function R.mend(S, docked)
  local L = {}
  local days = R.mend_days(S)
  local medic = false
  for _k, m in ipairs(R.party(S)) do if m.role == 'Medic' and not R.is_down(S, m.id) then medic = true end end
  local clinic = S.map.sys[S.loc].kind ~= 'rock'
  for _k, m in ipairs(R.party(S)) do
    local c = R.cond(S, m.id)
    if c.hurt == 2 and docked then
      if clinic or medic or R.station_member(S, 'medbay') then
        c.hurt, c.hd = 1, S.day
        L[#L + 1] = m.name .. ' is stabilized' .. (clinic and ' at the clinic.' or ' by the ship\'s Medic.')
      elseif m.id == 0 then
        S.over = 'down'
        L[#L + 1] = 'The Captain does not wake up.'
      else
        for k, v in ipairs(S.hired) do if v == m.id then table.remove(S.hired, k); break end end
        S.gone[m.id] = true
        for key, v in pairs(S.stn or {}) do if v == m.id then S.stn[key] = nil end end
        c.hurt = 0
        R.morale_add(S, -2)
        L[#L + 1] = m.name .. ' does not make it. There is no clinic on this rock and no Medic aboard.'
      end
    elseif c.hurt == 1 and S.day - c.hd >= days then
      c.hurt = 0
      L[#L + 1] = m.name .. ' is back on their feet.'
    end
  end
  return L
end

-- a day docked: everyone rests, wounds have time to mend
function R.rest(S, n)
  local d0 = S.day
  S.day = S.day + (n or 1)
  for _k, m in ipairs(R.party(S)) do local c = R.cond(S, m.id); c.w, c.tired = 0, false end
  local L = {}
  local pm = pay_weeks(S, d0, S.day)
  if pm then L[#L + 1] = pm end
  for _k, l in ipairs(R.mend(S, true)) do L[#L + 1] = l end
  return L
end

------------------------------------------------------------------ relationships (hidden)

-- every pair aboard, the captain included as 0, has a hidden score from -5 to 5
local function rkey(a, b) if a > b then a, b = b, a end return a .. ':' .. b end
function R.rel(S, a, b) return (S.rel and S.rel[rkey(a, b)]) or 0 end
function R.rel_add(S, a, b, n)
  if a == b then return end
  S.rel = S.rel or {}
  local k = rkey(a, b)
  S.rel[k] = math.max(-5, math.min(5, (S.rel[k] or 0) + n))
end

local function pairs_aboard(S)
  local ids = { 0 }
  for _k, i in ipairs(S.hired) do ids[#ids + 1] = i end
  local out = {}
  for x = 1, #ids do for y = x + 1, #ids do out[#out + 1] = { ids[x], ids[y] } end end
  return out
end

-- shared time warms a pair: a round, a won fight
function R.rel_bond(S, salt)
  local ps = pairs_aboard(S)
  if #ps == 0 then return end
  local p = ps[G.stream(S.seed, salt + S.day * 7 + S.loc).int(#ps) + 1]
  R.rel_add(S, p[1], p[2], 1)
end

-- what a person is like to share a ship with
local function temper(S, id)
  if id == 0 then return D.ORIGINS[D.CAP_BG[S.cap.bg].origin].trait, '' end
  local cd = S.cands[id]
  return D.ORIGINS[cd.origin].trait, cd.quirk.name
end

-- each payday, pairs drift by temperament; a pair at -4 or worse comes to blows
function R.rel_drift(S)
  local fight
  for _k, p in ipairs(pairs_aboard(S)) do
    local ta, qa = temper(S, p[1])
    local tb, qb = temper(S, p[2])
    local n = 0
    if ta == tb then n = n + 1 end
    if qa == 'Sentimental' or qb == 'Sentimental' then n = n + 1 end
    if qa == 'Hothead' or qb == 'Hothead' then n = n - 1 end
    if (qa == 'Teetotaler' and qb == 'Gambler') or (qb == 'Teetotaler' and qa == 'Gambler') then n = n - 1 end
    if n ~= 0 then R.rel_add(S, p[1], p[2], n > 0 and 1 or -1) end
    if R.rel(S, p[1], p[2]) <= -4 and not fight then
      R.morale_add(S, -1)
      fight = 'A fight broke out in the galley between ' .. mname(S, p[1]) .. ' and ' .. mname(S, p[2]) .. '.'
    end
  end
  return fight
end

-- the hidden score only ever shows as a line of scene: the strongest feeling aboard, if any is strong
local WARM = { '{a} and {b} have taken to sharing the late watch, talking quietly.', '{a} saves {b} the last of the coffee.',
  '{a} and {b} laugh at something nobody else heard.', '{a} has been teaching {b} a card game with no rules anyone can follow.' }
local COLD = { '{a} eats on the far side of the galley from {b}.', '{a} and {b} have stopped talking unless they have to.',
  '{a} rearranged the tool locker so {b} cannot find anything.', 'Nobody puts {a} and {b} on the same watch any more.' }
local CAP_WARM = { '{a} brings the Captain coffee without being asked.', '{a} has started calling the Captain by first name.',
  '{a} checks the Captain\'s straps twice before every jump.' }
local CAP_COLD = { '{a} answers the Captain in single words.', '{a} has been looking at the job board in every port.',
  '{a} does what the Captain says, slowly.' }

function R.rel_line(S)
  local best, bv = nil, 2
  for _k, p in ipairs(pairs_aboard(S)) do
    local v = R.rel(S, p[1], p[2])
    if math.abs(v) > bv then best, bv = p, math.abs(v) end
  end
  if not best then return nil end
  local v = R.rel(S, best[1], best[2])
  local a, b = best[1], best[2]
  local cap = a == 0 or b == 0
  local who = cap and (a == 0 and b or a) or a
  local t = cap and (v > 0 and CAP_WARM or CAP_COLD) or (v > 0 and WARM or COLD)
  local s = t[(S.day + S.loc) % #t + 1]
  return (s:gsub('{a}', mname(S, who)):gsub('{b}', mname(S, cap and 0 or b)))
end


------------------------------------------------------------------ campaign: acts, the Ariati note, reputation, endings

-- terms 1 is the note runs started before 0.18.0 signed; they keep it
local TERMS = { { note = 2500, 700, 1600 }, { note = 4500, 700, 1800 } }
R.TERMS = #TERMS
R.INST = { { day = 20, paid = 700 }, { day = 40, paid = 1800 } }
R.MISS_FEE = 400
function R.set_terms(S, t)
  S.terms = TERMS[t] and t or R.TERMS
  local q = TERMS[S.terms]
  R.NOTE, R.INST[1].paid, R.INST[2].paid = q.note, q[1], q[2]
end
R.set_terms({}, R.TERMS)
R.ACT_NAME = { 'Act One: Dust', 'Act Two: Iron', 'Act Three: Rim' }
R.FAC = { 'the Ariati', 'the Settler League', 'the Free Traders' }

function R.act(S) return S.day <= 20 and 1 or (S.day <= 40 and 2 or 3) end
function R.berths(S) return 2 + R.act(S) end -- the captain plus 2, 3 or 4 hands
-- marks open as the campaign moves on, or early for a captain who pays the note ahead of time
function R.mk_cap(S)
  local m = R.act(S)
  if (S.paid or 0) >= R.INST[1].paid then m = math.max(m, 2) end
  if (S.paid or 0) >= R.INST[2].paid then m = 3 end
  return math.min(3, m)
end

function R.rep(S, f) return (S.rep and S.rep[f]) or 0 end
function R.rep_add(S, f, n)
  if not f or f < 1 or f > 3 then return end
  S.rep = S.rep or { 0, 0, 0 }
  S.rep[f] = math.max(-5, math.min(5, (S.rep[f] or 0) + n))
end
function R.port_rep(S)
  local f = S.map and S.map.sys[S.loc] and S.map.sys[S.loc].faction
  return (f and f <= 3) and R.rep(S, f) or 0
end
function R.rep_word(v)
  if v <= -3 then return 'hostile' elseif v < 0 then return 'cool' elseif v == 0 then return 'neutral'
  elseif v <= 2 then return 'friendly' elseif v <= 4 then return 'trusted' end
  return 'sworn'
end

-- the note: paid at any hub, or at an Ariati port
function R.can_pay_here(S)
  local p = S.map.sys[S.loc]
  return p.kind == 'hub' or p.faction == 1
end
function R.next_inst(S)
  for i, t in ipairs(R.INST) do if (S.inst or 0) < i then return t, i end end
  return nil
end
function R.pay_note(S, n)
  n = math.min(n, S.cr, S.debt or 0)
  if n <= 0 then return 0 end
  S.cr = S.cr - n
  S.debt = S.debt - n
  S.paid = (S.paid or 0) + n
  if S.debt == 0 then
    S.flags = S.flags or {}
    S.flags.debt_free = true
    R.rep_add(S, 1, 1)
    R.morale_add(S, 1)
  end
  return n
end

-- called whenever days pass: a missed installment costs a fee and the Ariati's patience; two misses and they take the ship
function R.inst_check(S)
  local msg
  for i, t in ipairs(R.INST) do
    if (S.inst or 0) < i and S.day > t.day then
      S.inst = i
      S.flags = S.flags or {}
      if (S.paid or 0) >= t.paid then
        R.rep_add(S, 1, 1)
        S.flags['inst' .. i .. '_ok'] = true
        msg = 'The Ariati marks installment ' .. i .. ' paid on time.'
      else
        S.missed = (S.missed or 0) + 1
        S.debt = (S.debt or 0) + R.MISS_FEE
        R.rep_add(S, 1, -2)
        S.flags['inst' .. i .. '_late'] = true
        msg = 'Installment ' .. i .. ' was missed. The Ariati adds ' .. R.MISS_FEE .. ' to the note.'
        if S.missed >= 2 then S.over = 'repo'; msg = msg .. ' A second miss: the Ariati comes for the ship.' end
      end
    end
  end
  return msg
end

-- how the season ends
function R.ending(S)
  if S.over == 'repo' then return 'exile' end
  if S.over == 'down' then return 'down' end
  if S.over == 'stranded' then return 'stranded' end
  if (S.debt or 0) <= 0 then
    if S.side and R.rep(S, S.side) >= 5 and S.flags and S.flags.final_ok then return 'legend' end
    return 'free'
  end
  if S.side and R.rep(S, S.side) >= 5 and S.flags and S.flags.final_ok then return 'legend' end
  if (S.missed or 0) >= 1 and (S.debt or 0) > R.NOTE // 2 then return 'exile' end
  return 'flying'
end
R.ENDING_LINE = {
  free = 'Sixty days on the Rim are done, and the Ariati note is paid in full. The ship is yours.',
  legend = 'Your side made you an offer at the end of the season, and you took it. They will tell stories about this crew.',
  exile = 'The Ariati took the ship for the debt. The crew walked down the ramp with what they could carry.',
  flying = 'Sixty days on the Rim are done. The note is not paid, but the ship still flies and the crew is still aboard.',
}
R.ENDING_NAME = { free = 'Debt Free', legend = 'A Legend of the Rim', exile = 'Exile', flying = 'Still Flying',
  down = 'The End', stranded = 'Stranded' }

return R
