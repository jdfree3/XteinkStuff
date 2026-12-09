-- Rim Runner ship to ship combat rules. No drawing here. All randomness goes through R.rnd,
-- so a save taken between orders replays the same fight.
local D = require('data')
local R = require('game')
local K = {}

K.SHIELD_MAX, K.SHIELD_OVER, K.SHIELD_GAIN, K.MAX_ROUNDS = 4, 6, 1, 10
K.GUN = 5
K.INTENT = { 'Fire', 'Charge', 'Evade', 'Repair', 'Hail' }
K.INTENT_TAG = { 'Taking aim', 'Charging guns', 'Weaving', 'Patching up', 'Hailing' }

-- effect kinds for the viewport, kept as small ints so they can be saved
K.FX = { stun = 15, jam = 16, harden = 17, reflect = 18, stim = 19, shot = 1, broadside = 2, shield = 3, scan = 4, talk = 5, flee = 6, evade = 7, patch = 8, brace = 9,
         charge = 10, repair = 11, hail = 12, surr = 13, weave = 14 }

-- hull, shield, evade, damage, accuracy, talk difficulty, flee difficulty
K.ENEMIES = {
  { name = 'Raider Vulture', hull = 16, sh = 0, ev = 8, dmg = 2, acc = 4, talk = 11, flee = 8, text = 'A scavenged raider, all patches and bad temper.' },
  { name = 'Patrol Cutter', hull = 20, sh = 3, ev = 7, dmg = 3, acc = 4, talk = 9, flee = 9, text = 'A Marshal cutter with a tired crew and a sharp gun.' },
  { name = 'Reaver Gunship', hull = 22, sh = 3, ev = 9, dmg = 3, acc = 3, talk = 14, flee = 10, text = 'A black gunship with a reaver clan sigil on the nose.' },
  { name = 'Ariati Enforcer', hull = 22, sh = 5, ev = 8, dmg = 3, acc = 4, talk = 12, flee = 10, text = 'An Ariati collector ship, armored and unhurried.' },
}

-- which enemy shows up for an event
function K.enemy_for(S, ev)
  if ev.kind == 'patrol' then
    local c = 0
    for g in pairs(D.CONTRA) do c = c + (S.cargo[g] or 0) end
    return c > 0 and 4 or 2
  end
  return (ev.diff or 8) >= 10 and 3 or 1
end

function K.armed(S) return R.station_open(S, 'guns') end

function K.start(S, ev)
  local en = K.enemy_for(S, ev)
  local e = K.ENEMIES[en]
  S.cb = { en = en, eh = e.hull, es = e.sh, sh = R.shield_max(S), round = 1, intent = 1, ph = 'you',
           scan = false, charged = false, eev = 0, pev = 0, brace = 0, used = {}, dis = '', disr = 0,
           surr = false, done = nil, log = {}, kind = ev.kind, fx = nil, bounty = ev.bounty or 0, ret = ev.ret,
           ab = {}, stun = false, harden = false, reflect = 0, spot = 0, jam = 0 }
  K.new_intent(S)
  S.cb.log = { e.text .. ' It closes to fight. Your move.' }
end

function K.new_intent(S)
  local cb = S.cb
  local r = R.rnd(S, 100)
  local i
  if cb.en == 1 then i = (cb.round % 2 == 1) and 1 or 2
  elseif cb.en == 2 then i = cb.round == 1 and 5 or (r < 60 and 1 or (r < 80 and 3 or 4))
  elseif cb.en == 3 then i = r < 70 and 1 or 2
  else i = r < 50 and 1 or (r < 75 and 3 or 4) end
  if i == 4 and cb.eh >= K.ENEMIES[cb.en].hull then i = 1 end
  cb.intent = i
end

function K.intent_text(S)
  local cb = S.cb
  if cb.scan then return K.INTENT_TAG[cb.intent] end
  return (cb.intent == 3 or cb.intent == 4 or cb.intent == 5) and 'Holding back' or 'Looks hostile'
end

local function line(S, s) local l = S.cb.log; l[#l + 1] = s; while #l > 8 do table.remove(l, 1) end end
local function fx(S, side, k, h, d, a, c) S.cb.fx = { s = side, k = K.FX[k], h = h and 1 or 0, d = d or 0, a = a or 0, c = c and 1 or 0 } end

local function dis(S, key) return S.cb.disr > 0 and S.cb.dis == key end

-- crew commands available: role name -> command, each once per fight
local CMD = { Pilot = 'Evade', Engineer = 'Patch', Gunner = 'Broadside', Deckhand = 'Brace', Trader = 'Sweet Talk', Medic = 'Stim' }

function K.player_evade(S)
  local ck = R.check(S, 5, 10)
  return 5 + ck.val + ck.bonus + S.cb.pev
end

local function enemy_evade(S)
  local e = K.ENEMIES[S.cb.en]
  return e.ev + S.cb.eev - (S.cb.scan and 1 or 0) + R.gun_aim(S) - (S.cb.spot or 0)
end

-- module abilities: one order per fight for each fitted engine, weapon, shield and bridge module
K.ABIL = {
  [1] = { nil, { key = 'sprint', label = 'Sprint', text = 'Flee at +%d' } },
  [3] = { { key = 'overload', label = 'Overload', text = 'Hit stuns' }, { key = 'pierce', label = 'Pierce', text = 'Ignores shields' } },
  [4] = { { key = 'harden', label = 'Harden', text = 'Stops next hit' }, { key = 'reflect', label = 'Reflect', text = 'Returns %d' } },
  [6] = { { key = 'spot', label = 'Spot', text = 'Their evade -%d' }, { key = 'jam', label = 'Jam', text = 'Their aim -%d' } },
}
local function ab_power(slot, mk) return 2 + mk end

local function odds(ck) return ck.faces .. ' in 6' end

-- list of orders: key, label, sub (odds or effect), on, why
function K.orders(S)
  local cb = S.cb
  local e = K.ENEMIES[cb.en]
  local out = {}
  local mine = cb.ph == 'you' and not cb.done
  local function add(key, label, sub, on, why) out[#out + 1] = { key = key, label = label, sub = sub, on = on and mine, why = mine and why or 'Wait for their move' } end
  local gun = K.armed(S) and not dis(S, 'guns')
  add('fire', 'Fire', K.armed(S) and odds(R.check(S, 4, enemy_evade(S), { 'Quick Draw', 'Hothead' })) or 'No guns', gun, K.armed(S) and 'Guns are down' or 'This ship has no weapons')
  local over = R.shield_max(S) + 2
  add('shield', 'Shields', 'Up to ' .. over, not dis(S, 'engine') and cb.sh < over, dis(S, 'engine') and 'Engine is down' or 'Shields are full')
  add('scan', 'Scan', cb.scan and 'Done' or odds(R.check(S, 2, 7 - R.scan_bonus(S))), not cb.scan and not dis(S, 'engine'), cb.scan and 'Already scanned' or 'Engine is down')
  local tdiff = e.talk - (cb.intent == 5 and 3 or 0)
  add('talk', 'Talk', odds(R.check(S, 3, tdiff, { 'Silver Tongue', 'Smooth Talk', 'Showman', 'Jailbird' })), true, '')
  add('flee', 'Flee', odds(R.check(S, 5, e.flee - R.flee_bonus(S), { 'Steady Hand', 'Born Flyer' })), not dis(S, 'helm'), 'Helm is down')
  cb.ab = cb.ab or {}
  for _k, slot in ipairs({ 3, 4, 6, 1 }) do
    local v, mk = R.mod(S, slot)
    local a = v > 0 and K.ABIL[slot][v]
    if a then
      local used = cb.ab[slot]
      local pw = ab_power(slot, mk)
      local sub = a.text:gsub('%%d', tostring(pw))
      local ok, why = not used, 'Once per fight'
      if slot == 3 then
        ok = ok and gun; if not gun and not used then why = 'Guns are down' end
        if not used then sub = odds(R.check(S, 4, enemy_evade(S), { 'Quick Draw', 'Hothead' })) .. (v == 1 and ', stun' or ', pierce') end
      elseif slot == 1 then
        ok = ok and not dis(S, 'helm'); if dis(S, 'helm') and not used then why = 'Helm is down' end
        if not used then sub = odds(R.check(S, 5, e.flee - R.flee_bonus(S) - pw, { 'Steady Hand', 'Born Flyer' })) end
      end
      add('ab:' .. slot, a.label, used and 'Used' or sub, ok, why)
      out[#out].slot, out[#out].ab, out[#out].pw = slot, a.key, pw
    end
  end
  for _k, m in ipairs(R.party(S)) do
    local c = CMD[m.role]
    if c then
      local u = cb.used[tostring(m.id)]
      local ok, why, sub = not u, m.name .. ' already did that', m.name
      if c == 'Broadside' then ok = ok and gun; if not gun and not u then why = 'Needs working guns' end end
      if c == 'Stim' then ok = ok and R.anyone_hurt(S); if not u and not R.anyone_hurt(S) then why = 'Nobody is hurt' end end
      if R.is_down(S, m.id) then ok, why = false, m.name .. ' is Down' end
      add('cmd:' .. m.id, c, u and 'Used' or sub, ok, why)
      out[#out].member, out[#out].cmd = m, c
    end
  end
  add('surr', 'Surrender', cb.surr and 'Refused' or 'Lose cargo', not cb.surr, 'Already tried')
  return out
end

-- what an order does and what a failure costs, for the readout before the player commits
local TALKP = { 'Silver Tongue', 'Smooth Talk', 'Showman', 'Jailbird' }
function K.explain(S, o)
  local cb = S.cb
  local e = K.ENEMIES[cb.en]
  local function ck(stat, diff, plus) local c = R.check(S, stat, diff, plus); return c.who .. ' rolls ' .. D.STATS[stat] .. ', ' .. c.faces .. ' in 6' end
  local tdiff = e.talk - (cb.intent == 5 and 3 or 0)
  local dmg = R.gun_dmg(S)
  local k, c = o.key, o.cmd
  if k == 'fire' then return ck(4, enemy_evade(S), { 'Quick Draw', 'Hothead' }) .. '. A hit does ' .. dmg .. ', shields first; a 6 adds 3. A miss wastes the turn.'
  elseif k == 'shield' then return 'Shields go up to ' .. (R.shield_max(S) + 2) .. '. They take damage before the hull does. Uses the turn.'
  elseif k == 'scan' then return ck(2, 7 - R.scan_bonus(S)) .. '. Shows their next move and makes them easier to hit. A miss learns nothing.'
  elseif k == 'talk' then return ck(3, tdiff, TALKP) .. '. Success ends the fight with nothing lost. Failure gives them a free turn.'
  elseif k == 'flee' then return ck(5, e.flee - R.flee_bonus(S), { 'Steady Hand', 'Born Flyer' }) .. '. Success escapes. Failure gives them a free turn.'
  elseif k == 'surr' then return cb.en == 3 and 'Reavers rarely accept. You may lose the turn for nothing.' or 'They take half your cargo and let you go. Once per fight.'
  elseif o.ab == 'overload' then return 'Fire that stuns. ' .. ck(4, enemy_evade(S), { 'Quick Draw', 'Hothead' }) .. '. A hit does ' .. dmg .. ' and they lose their next move. Once per fight.'
  elseif o.ab == 'pierce' then return 'Fire through shields. ' .. ck(4, enemy_evade(S), { 'Quick Draw', 'Hothead' }) .. '. A hit does ' .. dmg .. ' straight to their hull. Once per fight.'
  elseif o.ab == 'harden' then return 'The plates lock down: their next hit does nothing. Once per fight, no roll.'
  elseif o.ab == 'reflect' then return 'Their next hit sends ' .. o.pw .. ' damage back at them. Once per fight, no roll.'
  elseif o.ab == 'spot' then return 'Counts as a scan, and their evade is ' .. o.pw .. ' lower for your next shot. Once per fight, no roll.'
  elseif o.ab == 'jam' then return 'Their next shot needs ' .. o.pw .. ' more to hit. Once per fight, no roll.'
  elseif o.ab == 'sprint' then return 'Flee with the drive wide open. ' .. ck(5, e.flee - R.flee_bonus(S) - o.pw, { 'Steady Hand', 'Born Flyer' }) .. '. Once per fight.'
  elseif c == 'Evade' then return o.member.name .. ' throws the ship about: they need 4 more to hit you this turn. Once per fight.'
  elseif c == 'Patch' then return o.member.name .. ' patches a breach: hull up 3. Once per fight.'
  elseif c == 'Broadside' then return o.member.name .. ' fires everything. ' .. ck(4, enemy_evade(S), { 'Quick Draw', 'Hothead' }) .. '. A hit does ' .. (2 * dmg) .. '. Once per fight.'
  elseif c == 'Brace' then return o.member.name .. ' braces the bulkheads: the next 4 damage is absorbed. Once per fight.'
  elseif c == 'Sweet Talk' then return o.member.name .. ' does the talking, 3 easier than Talk. ' .. ck(3, tdiff - 3, TALKP) .. '. Success ends the fight. Once per fight.'
  elseif c == 'Stim' then return o.member.name .. ' treats the worst hurt crew member, one step better. Once per fight.' end
  return ''
end

local function hit_enemy(S, dmg)
  local cb = S.cb
  local absorb = math.min(cb.es, dmg)
  cb.es = cb.es - absorb
  cb.eh = math.max(0, cb.eh - (dmg - absorb))
  return absorb
end

local function hit_player(S, dmg)
  local cb = S.cb
  local d = math.min(cb.brace, dmg); cb.brace = cb.brace - d; dmg = dmg - d
  local absorb = math.min(cb.sh, dmg)
  cb.sh = cb.sh - absorb
  S.hull = math.max(0, S.hull - (dmg - absorb))
  return absorb + d, dmg - absorb
end

local function end_if_over(S)
  local cb = S.cb
  if cb.done then return true end
  if cb.eh <= 0 then cb.done = 'win'; return true end
  if S.hull <= 0 then cb.done = 'lose'; return true end
  return false
end

local function rt(ck) return ck.die .. '+' .. (ck.val + ck.bonus) .. ' vs ' .. ck.diff end

-- the player's one action for this turn; afterwards it is the enemy's move
function K.order(S, key)
  local cb = S.cb
  if cb.done or cb.ph ~= 'you' then return end
  local o
  for _k, v in ipairs(K.orders(S)) do if v.key == key then o = v end end
  if not o or not o.on then return end
  local e = K.ENEMIES[cb.en]
  if o.cmd then cb.used[tostring(o.member.id)] = true end
  if o.ab then cb.ab[o.slot] = true end
  if o.ab == 'overload' or o.ab == 'pierce' then
    local ck = R.roll(S, 4, enemy_evade(S), { 'Quick Draw', 'Hothead' })
    cb.spot = 0
    local nm = o.ab == 'overload' and 'Overload' or 'Pierce'
    if ck.ok then
      local dmg = R.gun_dmg(S)
      local ab = 0
      if o.ab == 'pierce' then cb.eh = math.max(0, cb.eh - dmg) else ab = hit_enemy(S, dmg); cb.stun = true end
      fx(S, 1, 'shot', true, dmg - ab, ab, true)
      line(S, ck.who .. ' fires the ' .. nm .. ', ' .. rt(ck) .. '. Hit for ' .. dmg .. (o.ab == 'pierce' and ', straight through their shields.' or '. Their systems go dark.'))
    else
      fx(S, 1, 'shot', false)
      line(S, ck.who .. ' fires the ' .. nm .. ', ' .. rt(ck) .. '. Miss.')
    end
  elseif o.ab == 'harden' then
    cb.harden = true; fx(S, 1, 'harden', true)
    line(S, 'The plates lock down. The next hit is stopped cold.')
  elseif o.ab == 'reflect' then
    cb.reflect = o.pw; fx(S, 1, 'reflect', true, o.pw)
    line(S, 'The mesh is tuned to throw back ' .. o.pw .. ' from the next hit.')
  elseif o.ab == 'spot' then
    cb.scan = true; cb.spot = o.pw; fx(S, 1, 'scan', true)
    line(S, 'The canopy crew marks every move they make. Their evade is down ' .. o.pw .. ' for your next shot.')
  elseif o.ab == 'jam' then
    cb.jam = o.pw; fx(S, 1, 'jam', true, o.pw)
    line(S, 'The array floods their targeting. Their next shot needs ' .. o.pw .. ' more.')
  elseif o.ab == 'sprint' then
    local ck = R.roll(S, 5, e.flee - R.flee_bonus(S) - o.pw, { 'Steady Hand', 'Born Flyer' })
    fx(S, 1, 'flee', ck.ok)
    if ck.ok then cb.done = 'fled'; line(S, ck.who .. ' opens the ion drive wide, ' .. rt(ck) .. '. Gone.')
    else line(S, ck.who .. ' opens the ion drive wide, ' .. rt(ck) .. '. They stay with you.') end
  elseif o.cmd == 'Stim' then
    local l = R.stim(S)
    fx(S, 1, 'stim', true)
    line(S, o.member.name .. ' works fast. ' .. (l or ''))
  elseif key == 'fire' or o.cmd == 'Broadside' then
    local bs = o.cmd == 'Broadside'
    local ck = R.roll(S, 4, enemy_evade(S), { 'Quick Draw', 'Hothead' })
    cb.spot = 0
    local dmg = R.gun_dmg(S) * (bs and 2 or 1)
    if ck.ok then
      local crit = ck.die == 6
      if crit then dmg = dmg + 3 end
      local ab = hit_enemy(S, dmg)
      fx(S, 1, bs and 'broadside' or 'shot', true, dmg - ab, ab, crit)
      line(S, ck.who .. (bs and ' lets loose a broadside, ' or ' fires, ') .. rt(ck) .. '. Hit for ' .. dmg .. (crit and ', a critical' or '') .. (ab > 0 and (', shields took ' .. ab) or '') .. '.')
    else
      fx(S, 1, bs and 'broadside' or 'shot', false)
      line(S, ck.who .. (bs and ' lets loose a broadside, ' or ' fires, ') .. rt(ck) .. '. Miss.')
    end
  elseif key == 'shield' then
    local was = cb.sh
    cb.sh = R.shield_max(S) + 2
    fx(S, 1, 'shield', true, cb.sh - was)
    line(S, 'You route power to the shields. Shields at ' .. cb.sh .. '.')
  elseif key == 'scan' then
    local ck = R.roll(S, 2, 7 - R.scan_bonus(S))
    fx(S, 1, 'scan', ck.ok)
    if ck.ok then cb.scan = true; line(S, ck.who .. ' reads their systems, ' .. rt(ck) .. '. You can see what they plan, and they are easier to hit.')
    else line(S, ck.who .. ' cannot get a clean read, ' .. rt(ck) .. '.') end
  elseif key == 'flee' then
    local ck = R.roll(S, 5, e.flee - R.flee_bonus(S), { 'Steady Hand', 'Born Flyer' })
    fx(S, 1, 'flee', ck.ok)
    if ck.ok then cb.done = 'fled'; line(S, ck.who .. ' breaks away, ' .. rt(ck) .. '.')
    else line(S, ck.who .. ' cannot shake them, ' .. rt(ck) .. '.') end
  elseif key == 'talk' or o.cmd == 'Sweet Talk' then
    local diff = e.talk - (cb.intent == 5 and 3 or 0) - (o.cmd and 3 or 0)
    local ck = R.roll(S, 3, diff, { 'Silver Tongue', 'Smooth Talk', 'Showman', 'Jailbird' })
    fx(S, 1, 'talk', ck.ok)
    if ck.ok then cb.done = 'talk'; line(S, ck.who .. ' talks them down, ' .. rt(ck) .. '.')
    else line(S, ck.who .. ' cannot sell it, ' .. rt(ck) .. '.') end
  elseif o.cmd == 'Evade' then
    cb.pev = cb.pev + 4
    fx(S, 1, 'evade', true, 4)
    line(S, o.member.name .. ' throws the ship about. Harder to hit this turn.')
  elseif o.cmd == 'Patch' then
    local was = S.hull
    S.hull = math.min(R.hull_max(S), S.hull + 3)
    fx(S, 1, 'patch', true, S.hull - was)
    line(S, o.member.name .. ' patches a breach. Hull up ' .. (S.hull - was) .. '.')
  elseif o.cmd == 'Brace' then
    cb.brace = cb.brace + 4
    fx(S, 1, 'brace', true, 4)
    line(S, o.member.name .. ' braces the bulkheads. The next 4 damage is absorbed.')
  elseif key == 'surr' then
    cb.surr = true
    fx(S, 1, 'surr', true)
    if cb.en == 3 then
      line(S, 'You signal surrender. The reavers do not take prisoners.')
    else
      cb.done = 'surr'
      line(S, 'You cut the engines and signal surrender.')
    end
  end
  if not end_if_over(S) then cb.ph = 'them' end
end

-- the enemy's answer, then the round turns over and it is your move again
function K.enemy_turn(S)
  local cb = S.cb
  if cb.done or cb.ph ~= 'them' then return end
  local e = K.ENEMIES[cb.en]
  cb.eev = 0
  local i = cb.intent
  if cb.stun then
    cb.stun = false
    i = 0
    fx(S, 2, 'stun', true)
    line(S, 'They drift with their systems dark. No move this turn.')
  end
  if i == 1 then
    local pe = K.player_evade(S) + (cb.jam or 0)
    cb.jam = 0
    local d = R.rnd(S, 6) + 1
    local tot = d + e.acc + 1
    if tot >= pe then
      local crit = d == 6
      local dmg = e.dmg + (cb.charged and 3 or 0) + (crit and 2 or 0)
      local ab, hl
      if cb.harden then cb.harden = false; ab, hl = dmg, 0
      else ab, hl = hit_player(S, dmg) end
      fx(S, 2, 'shot', true, hl, ab, crit or cb.charged)
      line(S, 'They fire' .. (cb.charged and ' a charged shot' or '') .. ', ' .. d .. '+' .. (e.acc + 1) .. ' vs ' .. pe .. '. Hit for ' .. dmg .. (crit and ', a critical' or '') .. '. Shields took ' .. ab .. ', hull ' .. hl .. '.')
      if (cb.reflect or 0) > 0 then
        hit_enemy(S, cb.reflect)
        line(S, 'The mesh throws ' .. cb.reflect .. ' back at them.')
        cb.reflect = 0
      end
      if hl >= 4 then
        local h = R.hurt(S)
        if h then line(S, 'The deck bucks. ' .. h) end
      end
      if cb.en == 3 and hl > 0 then
        local keys = { 'helm', 'engine' }
        if K.armed(S) then keys[3] = 'guns' end
        cb.dis = keys[R.rnd(S, #keys) + 1]; cb.disr = 2
        line(S, 'Your ' .. cb.dis .. ' station goes dark for 2 turns.')
      end
    else
      fx(S, 2, 'shot', false, 0, 0, cb.charged)
      line(S, 'They fire' .. (cb.charged and ' a charged shot' or '') .. ', ' .. d .. '+' .. (e.acc + 1) .. ' vs ' .. pe .. '. It goes wide.')
    end
    cb.charged = false
  elseif i == 2 then cb.charged = true; fx(S, 2, 'charge', true); line(S, 'They charge their guns. The next shot hits harder.')
  elseif i == 3 then cb.eev = 3; fx(S, 2, 'weave', true); line(S, 'They weave and jink. Harder to hit next turn.')
  elseif i == 4 then local was = cb.eh; cb.eh = math.min(e.hull, cb.eh + 3); fx(S, 2, 'repair', true, cb.eh - was); line(S, 'They patch their hull. Hull up ' .. (cb.eh - was) .. '.')
  elseif i == 5 then fx(S, 2, 'hail', true); line(S, 'They hail you and hold fire. Talk is easier now.') end
  if end_if_over(S) then return end
  if cb.disr > 0 then cb.disr = cb.disr - 1 end
  cb.es = math.min(e.sh, cb.es + 1)
  local smax = R.shield_max(S)
  if cb.sh < smax then cb.sh = math.min(smax, cb.sh + R.shield_gain(S)) end
  cb.pev, cb.brace = 0, 0
  cb.round = cb.round + 1
  cb.ph = 'you'
  if cb.round > K.MAX_ROUNDS then cb.done = 'draw'; line(S, 'They break off and burn away.'); return end
  K.new_intent(S)
end
K.end_round = K.enemy_turn

-- apply the result, return summary lines
function K.finish(S)
  local cb = S.cb
  local e = K.ENEMIES[cb.en]
  local L = {}
  local function add(s) L[#L + 1] = s end
  local r = cb.done
  for _k, m in ipairs(R.party(S)) do R.work(S, m.id, 2) end
  S.flags = S.flags or {}
  if r == 'win' then R.rel_bond(S, 9400); S.flags.won_fight = true end
  -- the finale of the final job is only done if the fight is won
  if S.flags.final_fight then
    S.flags.final_fight = nil
    if r == 'win' then S.flags.final_ok = true; add('The job is done. Word of it will travel.') end
  end
  if r == 'lose' then
    for _k, m in ipairs(R.party(S)) do if R.cond(S, m.id).hurt == 0 then R.cond(S, m.id).hurt = 1; R.cond(S, m.id).hd = S.day end end
  end
  if r == 'win' then
    -- salvage: credits, parts, whatever their hold carried, fuel from their tanks, plates for the hull
    local cr = ({ 60, 90, 140, 120 })[cb.en] + R.rnd(S, 41)
    local parts = ({ 2, 3, 5, 4 })[cb.en] + (cb.scan and 1 or 0)
    local good = ({ 0, 10, 12, 11 })[cb.en]
    if good == 0 then good = ({ 1, 3, 5, 6, 4 })[R.rnd(S, 5) + 1] end
    local want = 2 + R.rnd(S, 2)
    local room = math.max(0, R.hold_cap(S) - R.hold_used(S))
    local crates = math.min(room, want)
    local fuel = math.min(R.fuel_max(S) - S.fuel, 4 + R.rnd(S, 5))
    S.cr = S.cr + cr
    S.parts = (S.parts or 0) + parts
    if crates > 0 then S.cargo[good] = (S.cargo[good] or 0) + crates end
    S.fuel = S.fuel + math.max(0, fuel)
    local was = S.hull
    S.hull = math.min(R.hull_max(S), S.hull + 2)
    R.morale_add(S, 1)
    add('The ' .. e.name .. ' tumbles away in pieces. You go through the wreck.')
    if (cb.bounty or 0) > 0 then S.cr = S.cr + cb.bounty; add('The Marshals pay the bounty: ' .. cb.bounty .. ' credits.') end
    add('Salvage: ' .. cr .. ' credits, ' .. parts .. ' spare parts' .. (cb.scan and ' (your scan showed where to cut)' or '') .. '.')
    local gn = D.GOODS[good]:lower()
    local what = gn:find('crates') and (crates .. ' ' .. gn) or (crates .. ' crates of ' .. gn)
    if crates > 0 then add('Cargo: ' .. what .. (D.CONTRA[good] and ', contraband' or '') .. (crates < want and (', ' .. (want - crates) .. ' left behind, no room') or '') .. '.')
    else add('Their hold had ' .. want .. ' crates of ' .. gn .. ', but yours is full.') end
    local bits = {}
    if fuel > 0 then bits[#bits + 1] = fuel .. ' fuel from their tanks' end
    if S.hull > was then bits[#bits + 1] = 'hull plates, hull up ' .. (S.hull - was) end
    if #bits > 0 then add('Also ' .. table.concat(bits, ' and ') .. '.') end
  elseif r == 'fled' then add('You burn clear and the ' .. e.name .. ' falls behind. Fuel down 3.'); S.fuel = math.max(0, S.fuel - 3)
  elseif r == 'talk' then add('The ' .. e.name .. ' lets you pass, this time.')
    if cb.kind == 'patrol' then add('The cutter still logs your name.') end
  elseif r == 'draw' then add('Neither ship has the heart to keep at it. The ' .. e.name .. ' is gone.')
  elseif r == 'surr' then
    local lost = 0
    for g = 1, #D.GOODS do local q = S.cargo[g] or 0; local l = q // 2; S.cargo[g] = q - l; lost = lost + l end
    S.hull = math.max(1, S.hull)
    add('They strip half your hold, ' .. lost .. ' crates, and let you go.')
    if cb.en == 4 then R.seize(S); add('The Enforcer takes the contraband too.') end
  else
    local lost = 0
    for g = 1, #D.GOODS do local q = S.cargo[g] or 0; local l = q // 3; S.cargo[g] = q - l; lost = lost + l end
    local fine = S.cr * 20 // 100
    S.cr = S.cr - fine
    S.hull = 1
    S.day = S.day + 1
    R.morale_add(S, -2)
    add('Your ship goes dark. You wake a day later, adrift. ' .. lost .. ' crates and ' .. fine .. ' credits are gone, the hull barely holds, and everyone aboard is hurt.')
    if cb.en == 4 then R.seize(S); add('The contraband is gone too.') end
  end
  S.cb = nil
  return L
end

-- saved form: ints only
function K.pack(S)
  local c = S.cb
  local f = c.fx or { s = 0, k = 0, h = 0, d = 0, a = 0, c = 0 }
  return table.concat({ c.en, c.eh, c.es, c.sh, 0, c.round, c.intent, c.scan and 1 or 0, c.charged and 1 or 0, c.eev, c.pev, c.brace,
    c.surr and 1 or 0, c.disr, ({ helm = 1, engine = 2, guns = 3 })[c.dis] or 0, c.kind == 'patrol' and 1 or 0,
    c.ph == 'them' and 2 or 1, f.s, f.k, f.h, f.d, f.a, f.c, c.bounty or 0, c.ret == 'port' and 1 or 0,
    ((c.ab or {})[1] and 1 or 0) + ((c.ab or {})[3] and 2 or 0) + ((c.ab or {})[4] and 4 or 0) + ((c.ab or {})[6] and 8 or 0),
    c.stun and 1 or 0, c.harden and 1 or 0, c.reflect or 0, c.spot or 0, c.jam or 0 }, ',')
end

function K.unpack(S, v, used)
  local en = K.ENEMIES[v[1]]
  if not en then return false end
  S.cb = { en = v[1], eh = v[2], es = v[3], sh = v[4], round = v[6], intent = v[7], scan = v[8] == 1, charged = v[9] == 1,
           eev = v[10], pev = v[11], brace = v[12], surr = v[13] == 1, disr = v[14], dis = ({ 'helm', 'engine', 'guns' })[v[15]] or '',
           kind = v[16] == 1 and 'patrol' or 'raid', ph = v[17] == 2 and 'them' or 'you', used = {},
           log = { 'The fight resumes. Round ' .. v[6] .. ', ' .. (v[17] == 2 and 'their move.' or 'your move.') } }
  S.cb.bounty, S.cb.ret = v[24] or 0, v[25] == 1 and 'port' or nil
  local m = v[26] or 0
  S.cb.ab = { [1] = m % 2 == 1 or nil, [3] = (m // 2) % 2 == 1 or nil, [4] = (m // 4) % 2 == 1 or nil, [6] = (m // 8) % 2 == 1 or nil }
  S.cb.stun, S.cb.harden = v[27] == 1, v[28] == 1
  S.cb.reflect, S.cb.spot, S.cb.jam = v[29] or 0, v[30] or 0, v[31] or 0
  if (v[18] or 0) > 0 then S.cb.fx = { s = v[18], k = v[19], h = v[20], d = v[21], a = v[22], c = v[23] } end
  for n in (used or ''):gmatch('[^|]+') do S.cb.used[n] = true end
  return true
end
return K
