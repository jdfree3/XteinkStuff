-- Rim Runner story scenes. Text is assembled from the banks (bank1 to bank3) and shaped by the run:
-- who is aboard and what they are like, how they feel about each other, the cargo, the note, the act,
-- quests, injuries and flags. Every pick comes from a seeded stream, so a reload shows the same scene.
local D = require('data')
local G = require('gen')
local R = require('game')
local B1 = require('bank1')
local B2 = require('bank2')
local B3 = require('bank3')

local ST = {}

local function lower1(s) return s:sub(1, 1):lower() .. s:sub(2) end
local function clean(s) return (s:gsub('[%-\226\128\147\226\128\148]', ' '):gsub('  +', ' ')) end

local function picker(seed, k)
  local r = G.stream(seed, 7000 + k)
  return function(n) return r.int(math.max(1, n)) + 1 end
end

------------------------------------------------------------------ context

-- what is true right now, for conditional lines
local function context(S, st, A, Bm)
  local c = {}
  local used = R.hold_used(S)
  c.cargo, c.nocargo = used > 0, used == 0
  local con = 0
  for g in pairs(D.CONTRA) do con = con + (S.cargo[g] or 0) end
  c.contra = con > 0
  c.lowmorale, c.highmorale = (S.morale or 3) <= 1, (S.morale or 3) >= 4
  c.hurt = R.anyone_hurt(S)
  for _k, m in ipairs(R.party(S)) do if R.cond(S, m.id).tired then c.tired = true end end
  c.debt, c.debtfree = (S.debt or 0) > 0, (S.debt or 0) <= 0
  c['act' .. R.act(S)] = true
  if st.lane then c[st.lane] = true end
  c.rich, c.poor = S.cr >= 1500, S.cr < 150
  c.lowfuel = S.fuel * 4 < R.fuel_max(S)
  if S.side then c['side' .. S.side] = true end
  c.solo = #R.party(S) < 2
  for f, v in pairs(S.flags or {}) do if v then c['flag:' .. f] = true end end
  if A and Bm then
    local v = R.rel(S, A.id, Bm.id)
    c.warm, c.cold = v >= 3, v <= -3
  end
  -- the cargo most aboard
  local best, bq = nil, 0
  for g = 1, #D.GOODS do if (S.cargo[g] or 0) > bq then best, bq = g, S.cargo[g] end end
  local tok = {
    ship = S.ship.name, cap = S.cap.first, good = best and D.GOODS[best]:lower() or 'cargo',
    debt = tostring(S.debt or 0), side = S.side and R.FAC[S.side] or 'nobody',
    home = S.map.sys[S.map.home].name,
  }
  local t = R.next_inst(S)
  tok.due = t and tostring(math.max(0, t.paid - (S.paid or 0))) or '0'
  return c, tok
end

local function ok(c, e)
  if type(e) == 'string' then return true end
  for w in (e[2] or ''):gmatch('%S+') do if not c[w] then return false end end
  return true
end
local function text(e) return type(e) == 'string' and e or e[1] end
local function conds(e) return type(e) == 'table' and e[2] and e[2] ~= '' end

-- pick from a pool; lines that match the moment are three times as likely as plain ones
local function pick(p, c, pool)
  local cand = {}
  for _k, e in ipairs(pool) do
    if ok(c, e) then
      cand[#cand + 1] = e
      if conds(e) then cand[#cand + 1] = e; cand[#cand + 1] = e end
    end
  end
  if #cand == 0 then return '' end
  return text(cand[p(#cand)])
end

local function fill(s, tok, extra)
  return (s:gsub('{(%w+)}', function(k) return (extra and extra[k]) or tok[k] or ('{' .. k .. '}') end))
end

-- people talk in contractions; the banks are written out in full
local CONTRACT = {
  { '([Dd])o not%f[%A]', '%1on\'t' }, { '([Dd])oes not%f[%A]', '%1oesn\'t' }, { '([Dd])id not%f[%A]', '%1idn\'t' },
  { '%f[%a]([Ii])s not%f[%A]', '%1sn\'t' }, { '([Aa])re not%f[%A]', '%1ren\'t' }, { '([Ww])as not%f[%A]', '%1asn\'t' },
  { '([Ww])ere not%f[%A]', '%1eren\'t' }, { '([Hh])as not%f[%A]', '%1asn\'t' }, { '([Hh])ave not%f[%A]', '%1aven\'t' },
  { '([Hh])ad not%f[%A]', '%1adn\'t' }, { '([Ww])ould not%f[%A]', '%1ouldn\'t' }, { '([Cc])ould not%f[%A]', '%1ouldn\'t' },
  { '([Ss])hould not%f[%A]', '%1houldn\'t' }, { '([Ww])ill not%f[%A]', '%1on\'t' }, { '([Cc])annot%f[%A]', '%1an\'t' },
  { '%f[%a]I am (%a)', 'I\'m %1' }, { '%f[%a]([Yy])ou are (%a)', '%1ou\'re %2' }, { '%f[%a]([Ww])e are (%a)', '%1e\'re %2' },
  { '%f[%a]([Tt])hey are (%a)', '%1hey\'re %2' }, { '%f[%a]([Ii])t is (%a)', '%1t\'s %2' }, { '%f[%a]([Tt])hat is (%a)', '%1hat\'s %2' },
  { '%f[%a]([Tt])here is (%a)', '%1here\'s %2' }, { '%f[%a]I will (%a)', 'I\'ll %1' }, { '%f[%a]([Ww])e will (%a)', '%1e\'ll %2' },
  { '%f[%a]([Yy])ou will (%a)', '%1ou\'ll %2' }, { '%f[%a]I would (%a)', 'I\'d %1' }, { '%f[%a]([Ll])et us%f[%A]', '%1et\'s' },
}
local function talk(s)
  for _k, c in ipairs(CONTRACT) do s = s:gsub(c[1], c[2]) end
  return s
end

-- small numbers read better as words
local NUMW = { 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve' }
local function num(n) return NUMW[n] or tostring(n) end
local function upper1(s) return s:sub(1, 1):upper() .. s:sub(2) end

------------------------------------------------------------------ people

local function stage(S, m)
  if m.id == 0 then return nil end
  local q = R.pq(S, m.id)
  if q.s >= 3 then return 'done' elseif q.s >= 1 then return 'mid' end
  return 'pre'
end
local function chain(S, m) return m.id ~= 0 and R.chain(S.cands[m.id]) or nil end

local function verb(p, S, m)
  if m.id == 0 then local v = B1.CAPVOICE[S.cap.bg] or B1.VERB.Captain; return v[p(#v)] end
  local v = B1.VERB[m.quirk] or B1.VERB._
  return v[p(#v)]
end

-- one line of what a person is up to, from the most telling thing about them
local function beat(p, S, m, tok)
  local cw = R.cond_word(S, m.id)
  local pools = {}
  if cw and B1.COND[cw] then pools[#pools + 1] = B1.COND[cw]; pools[#pools + 1] = B1.COND[cw] end
  if B1.QUIRK[m.quirk] then pools[#pools + 1] = B1.QUIRK[m.quirk] end
  if B1.ORIGIN[m.trait] then pools[#pools + 1] = B1.ORIGIN[m.trait] end
  if B1.DOING[m.role] then pools[#pools + 1] = B1.DOING[m.role] end
  local pool = pools[p(#pools)]
  return fill(pool[p(#pool)], tok, { N = m.name })
end

------------------------------------------------------------------ scenes

-- what a speaker does while talking, now and then
local GESTURE = {
  'without looking up', 'after a moment', 'with a shrug', 'turning a mug in both hands', 'half to the ship',
  'leaning back against the bulkhead', 'not quite smiling', 'rubbing tired eyes', 'with a glance at the hatch',
  'after a long pause', 'picking at a loose thread', 'with a small laugh', 'setting the mug down', 'eyes on the deck',
  'more quietly now', 'with a sideways look', 'as the drive changed pitch', 'tapping the table',
}

-- a spoken line with its tag after the first sentence: "Was I?" Ansel said. "An old tune."
-- used remembers who has already had a colourful verb in this scene, so the rest is plain said
local function tagged(p, S, m, line, used, gest)
  line = talk(line)
  local s1, rest = line:match('^(.-[%.%?!])%s+(.+)$')
  if not s1 then s1 = line end
  local v
  if s1:sub(-1) == '?' then v = 'asked'
  elseif used[m.id] then v = 'said'
  else v = verb(p, S, m); used[m.id] = true end
  if gest and not v:find(',') then v = v .. ', ' .. GESTURE[p(#GESTURE)] end
  if s1:sub(-1) == '.' then s1 = s1:sub(1, -2) .. ',' end
  return '"' .. s1 .. '" ' .. m.name .. ' ' .. v .. '.' .. (rest and (' "' .. rest .. '"') or '')
end

-- a beat of what someone is doing, then what they say, with no tag needed
local function lead(beat_text, line) return beat_text .. ' "' .. talk(line) .. '"' end

-- a paragraph with the face of whoever is talking; side 2 sits on the right
local function said(m, s, side) return { s, who = m.id, side = side or 1 } end

local function solo(S, st, p, c, tok)
  local cand = {}
  for _k, s in ipairs(B3.SOLO) do
    if (not s.bg or s.bg == S.cap.bg) and ok(c, { '', s.c }) then
      cand[#cand + 1] = s
      if s.c or s.bg then cand[#cand + 1] = s end
    end
  end
  local s = cand[p(#cand)]
  local out = {}
  for i, para in ipairs(s.p) do out[i] = fill(para, tok) end
  return { title = s.t, paras = out }
end

local function focus(S, st, p, c, tok, m)
  local ch, sg = chain(S, m), stage(S, m)
  local f = B3.FOCUS[ch] and B3.FOCUS[ch][sg]
  if not f then return nil end
  local paras = {}
  local open = { '{N} had the ship nearly to themselves.', 'Ship night. Everyone else aboard was asleep except {N}.', '{N} took the quiet watch alone, by choice.', 'The galley was empty except for {N} and a cold mug.', 'Somewhere between ports, {N} found a corner of the ship where nobody else was.' }
  paras[1] = fill(open[p(#open)], tok, { N = m.name }) .. ' ' .. fill(f[p(#f)], tok, { N = m.name })
  paras[2] = beat(p, S, m, tok)
  local q = R.pq(S, m.id)
  if q.s > 0 and q.s < 3 then
    paras[2] = paras[2] .. ' There ' .. (3 - q.s == 1 and 'was one step' or ('were ' .. num(3 - q.s) .. ' steps')) .. ' left on that road, and ' .. m.name .. ' knew it.'
  end
  paras[1] = said(m, paras[1])
  return { title = m.name, paras = paras }
end

local function topic_for(p, S, c, A, Bm)
  local w = {}
  local function add(t, n) for _i = 1, n do w[#w + 1] = t end end
  local ch, sg = chain(S, A), stage(S, A)
  if ch and B2.GOAL[ch] and B2.GOAL[ch][sg] then for _k, t in ipairs(B2.GOAL[ch][sg]) do add(t, 4) end end
  local v = R.rel(S, A.id, Bm.id)
  if Bm.id == 0 or A.id == 0 then
    if v >= 3 then for _k, t in ipairs(B2.CAPWARM) do add(t, 3) end end
    if v <= -3 then for _k, t in ipairs(B2.CAPCOLD) do add(t, 5) end end
  else
    if v >= 3 then for _k, t in ipairs(B2.WARM) do add(t, 3) end end
    if v <= -3 then for _k, t in ipairs(B2.COLD) do add(t, 5) end end
  end
  for _k, t in ipairs(B2.STATE) do if ok(c, { '', t.c }) then add(t, 2) end end
  for _k, t in ipairs(B2.TOPICS) do if ok(c, { '', t.c }) then add(t, 1) end end
  return w[p(#w)]
end

local function vignette(S, st)
  local party = R.party(S)
  local p = picker(S.seed + st.c * 31 + (S.day or 0), 100 + st.c)
  if #party < 2 or p(100) <= 12 then
    local c, tok = context(S, st)
    tok.dest = S.fl and S.map.sys[S.fl.to].name or tok.home
    return solo(S, st, p, c, tok)
  end
  local A = party[st.a] or party[1]
  local Bm = party[st.b] or party[2]
  if A == Bm then Bm = party[A == party[1] and 2 or 1] end
  -- the crew member with a goal leads the talk
  if A.id == 0 then A, Bm = Bm, A end
  local c, tok = context(S, st, A, Bm)
  tok.dest = S.fl and S.map.sys[S.fl.to].name or tok.home
  tok.A, tok.B = A.name, Bm.name
  if p(100) <= 25 then
    local f = focus(S, st, p, c, tok, A)
    if f then return f end
  end
  local top = topic_for(p, S, c, A, Bm)
  local paras = {}
  local l = top.l
  local used = {}
  -- the setting, then each of them comes into the talk with a beat of what they are doing
  paras[1] = fill(pick(p, c, B1.SETTINGS), tok)
  paras[2] = said(A, lead(beat(p, S, A, tok), fill(l[1], tok)))
  if p(2) == 1 then paras[3] = lead(beat(p, S, Bm, tok), fill(l[2], tok))
  else paras[3] = tagged(p, S, Bm, fill(l[2], tok), used, false) end
  paras[3] = said(Bm, paras[3], 2)
  paras[4] = said(A, tagged(p, S, A, fill(l[3], tok), used, p(2) == 1))
  if p(3) == 1 then paras[5] = '"' .. talk(fill(l[4], tok)) .. '"'
  else paras[5] = tagged(p, S, Bm, fill(l[4], tok), used, p(3) == 1) end
  paras[5] = said(Bm, paras[5], 2)
  local closers = c.warm and B1.CLOSE_WARM or (c.cold and B1.CLOSE_COLD or B1.CLOSE)
  local cl = {}
  for _k, e in ipairs(closers) do if ok(c, e) then cl[#cl + 1] = e end end
  paras[6] = fill(text(cl[p(#cl)]), tok)
  return { title = top.t, paras = paras }
end

local function depart(S, st)
  local f, t = S.map.sys[st.a], S.map.sys[st.b]
  local p = picker(S.seed + st.c * 17 + st.b, 200 + st.c)
  local c, tok = context(S, st)
  tok.from, tok.dest = f.name, t.name
  local party = R.party(S)
  local paras = {}
  local lane = B3.LANE[st.lane] or B3.LANE.plain
  paras[1] = fill(pick(p, c, B3.DEPART), tok) .. ' The next stop was ' .. t.name .. ', ' .. num(st.jumps) .. (st.jumps == 1 and ' day' or ' days') .. ' out from ' .. f.name .. '. ' .. fill(lane[p(#lane)], tok)
  local m = party[p(#party)]
  local mood = {}
  for _k, e in ipairs(B3.DEPART_MOOD) do if ok(c, e) then mood[#mood + 1] = e end end
  if #mood > 0 and p(3) == 1 then
    paras[2] = fill(text(mood[p(#mood)]), tok, { N = m.name })
  else
    local says = B3.DEPART_SAY[m.role] or B3.DEPART_SAY.Captain
    paras[2] = said(m, lead(beat(p, S, m, tok), fill(says[p(#says)], tok)))
  end
  local n = R.hold_used(S)
  local hold = n == 0 and 'The hold was empty' or (upper1(num(n)) .. (n == 1 and ' crate rode' or ' crates rode') .. ' in the hold')
  paras[3] = hold .. ', and the tanks held ' .. S.fuel .. ' units of fuel. There was nothing left to do but fly.'
  return { title = 'Leaving ' .. f.name, paras = paras }
end

local function place(S, st)
  local sys = S.map.sys[st.a]
  local p = picker(S.seed + st.a * 13, 300 + st.a)
  local c, tok = context(S, st)
  tok.from = sys.name
  local paras = {}
  local kt = B3.KIND[sys.kind]
  local ft = B3.FACTION[sys.faction] or B3.FACTION[1]
  paras[1] = sys.name .. ' is ' .. D.KIND_A[sys.kind] .. '. ' .. kt[p(#kt)] .. ' ' .. ft[p(#ft)]
  if sys.faction <= 3 and R.rep(S, sys.faction) ~= 0 then
    paras[1] = paras[1] .. ' Word of the ' .. S.ship.name .. ' has reached here, and ' .. R.FAC[sys.faction] .. ' count the ship as ' .. R.rep_word(R.rep(S, sys.faction)) .. '.'
  end
  paras[2] = ''
  local party = R.party(S)
  local m = party[p(#party)]
  if B3.REACT_Q[m.quirk] and p(3) == 1 then paras[3] = m.name .. ' ' .. B3.REACT_Q[m.quirk]
  else local r = B3.REACT[m.role] or B3.REACT.Captain; paras[3] = m.name .. ' ' .. fill(r[p(#r)], tok) end
  if paras[3]:find('"') then paras[3] = said(m, paras[3]) end
  paras[4] = 'Locals will tell you that ' .. sys.name .. ' makes ' .. D.GOODS[sys.makes]:lower() .. ' and wants ' .. D.GOODS[sys.needs]:lower() .. ', and both are worth knowing before you start haggling.'
  local nb = {}
  for _k, j in ipairs(sys.adj or {}) do if S.map.known[j] then nb[#nb + 1] = S.map.sys[j].name end end
  if #nb > 0 then
    local k = math.min(#nb, 3)
    local list = k == 1 and nb[1] or (table.concat(nb, ', ', 1, k - 1) .. ' and ' .. nb[k])
    paras[4] = paras[4] .. ' From the dock you can see the lane markers for ' .. list .. '.'
  end
  paras[6] = fill(pick(p, c, B3.ARRIVE_CLOSE), tok)
  return { title = sys.name, paras = paras }
end

local HOME_STARTER = {
  'A stovepipe drive hums low in the stern, built for range and not much else. The hold is small, the weapons are nonexistent, and the Captain has made peace with all three.',
  'Three tank pods bulge along the hull, ugly and roomy. Fuel burns fast, but there is room to spare.',
  'An ion cannon sits in a turret on the dorsal ridge, the only thing aboard worth its weight in credits. The hold is small, but nobody argues with a gun.',
}
ST.HOME_STARTER = HOME_STARTER

local function launch(S, st)
  local home = S.map.sys[S.map.home]
  local party = R.party(S)
  local cap = S.cap
  local p = picker(S.seed, 50)
  local paras = {}
  local kt = B3.KIND[home.kind]
  paras[1] = 'Day one. ' .. home.name .. ' is where the story starts: ' .. lower1(kt[p(#kt)])
  paras[2] = 'The ship is the ' .. S.ship.name .. (S.ship.cls and (', a ' .. S.ship.cls:lower() .. ' hull') or '') .. '. ' .. HOME_STARTER[S.starter] .. ' Age has caught up with the hull, and so has the Ariati: the ship comes with a note for ' .. R.NOTE .. ' credits. ' .. R.INST[1].paid .. ' must be paid by day ' .. R.INST[1].day .. ', ' .. R.INST[2].paid .. ' in all by day ' .. R.INST[2].day .. ', and the rest by the end of the season.'
  local crew = {}
  for i = 2, #party do crew[#crew + 1] = party[i].name .. ' the ' .. party[i].role:lower() end
  if #crew == 0 then
    paras[3] = 'Nobody else signed on. Captain ' .. cap.first .. ' ' .. cap.last .. ' is the pilot, the cook, the cargo hand and the chaplain, and finds the arrangement honest if tiring.'
  else
    paras[3] = 'Captain ' .. cap.first .. ' ' .. cap.last .. ' stands on the dock with a crew of ' .. #crew .. ': ' .. table.concat(crew, ', ') .. '. They have never flown together, and every one of them knows it.'
    for i = 2, #party do
      local q = party[i]
      if q.cd then paras[#paras + 1] = q.name .. ' ' .. lower1(q.cd.story) .. ' ' .. beat(p, S, q, { ship = S.ship.name }) end
    end
  end
  paras[#paras + 1] = 'The Captain carries ' .. R.START_CR .. ' credits, an empty hold and a head full of lanes. Wages come due every seventh day. The season lasts ' .. R.DAYS .. ' days, in three acts of twenty.'
  paras[#paras + 1] = 'The dock lights flicker green. The Captain takes the last look at the port and turns to the ship. It is time to go and make a name on the Rim.'
  return { title = 'Clearing the Docks', paras = paras }
end

local function act(S, st)
  local n = st.a
  local set = B3.ACT[n]
  local _c, tok = context(S, st)
  tok.from = S.map.sys[S.loc].name
  local v = (S.missed or 0) > 0 and set.behind or set.ahead
  local paras = {}
  for i, para in ipairs(v) do paras[i] = fill(para, tok) end
  paras[#paras + 1] = 'Now open: ' .. (n == 2 and 'Mk II work at the shipyards and a fourth berth.' or 'Mk III work at the shipyards and a fifth berth.') .. ' The note stands at ' .. (S.debt or 0) .. ' credits.'
  return { title = R.ACT_NAME[n], paras = paras }
end

local function walkout(S, st)
  local cd = S.cands[st.a]
  local role = D.ROLES[cd.role].name:lower()
  local n = cd.first
  local p = picker(S.seed + st.a, 450)
  local paras = {
    fill(B3.WALKOUT[p(#B3.WALKOUT)], {}, { N = n .. ' the ' .. role }),
    said({ id = st.a }, 'At the dock, a bag sat packed by the airlock. ' .. n .. ' made no speech. "' .. talk(B3.WALKOUT_SAY[p(#B3.WALKOUT_SAY)]) .. '"'),
    'The Captain could have argued. Instead the Captain nodded, shook a hand and watched ' .. n .. ' walk down the ramp into the crowd. The berth would stay empty until the cantina offered someone new.',
    'The crew felt it for days. Better wages, better luck or a round at the cantina might keep the next one aboard.',
  }
  return { title = 'An Empty Berth', paras = paras }
end

local function recruit(S, st)
  local cd = S.cands[st.a]
  local ro = D.ROLES[cd.role]
  local port = S.map.sys[S.loc]
  local p = picker(S.seed + st.a * 19, 400 + st.a)
  local _c, tok = context(S, st)
  tok.from = port.name
  local m = { id = cd.id, name = cd.first, role = ro.name, quirk = cd.quirk.name, trait = D.ORIGINS[cd.origin].trait }
  local says = B3.DEPART_SAY[ro.name]
  local paras = {
    fill(B3.CANTINA[p(#B3.CANTINA)], tok),
    cd.first .. ' ' .. cd.last .. ' sat at the back booth, a ' .. ro.name:lower() .. ' with a tidy kit bag and an untidy past. ' .. cd.first .. ' ' .. lower1(cd.story),
    beat(p, S, m, tok),
    said(m, 'The signing fee was ' .. R.hire_fee(cd) .. ' credits, and wages came to ' .. R.wage(cd) .. ' a week. ' .. tagged(p, S, m, fill(says[p(#says)], tok, { dest = 'wherever' }), {}, false) .. ' The Captain shook on it.'),
  }
  return { title = 'A New Hand', paras = paras }
end

local function epilogue(S, st)
  local nw = R.net_worth(S)
  local ending = R.ending(S)
  local _c, tok = context(S, st)
  tok.from = S.map.sys[S.loc].name
  local paras = {}
  for _k, para in ipairs(B3.END[ending] or B3.END.flying) do paras[#paras + 1] = fill(para, tok) end
  local p = picker(S.seed, 900)
  for _k, m in ipairs(R.party(S)) do
    if m.id ~= 0 then
      local cd = S.cands[m.id]
      local v = R.rel(S, m.id, 0)
      local line
      if cd.pqdone then line = B3.FATE.quest[R.chain(cd)]
      elseif v >= 3 then line = B3.FATE.warm[p(#B3.FATE.warm)]
      elseif v <= -3 then line = B3.FATE.cold[p(#B3.FATE.cold)]
      elseif R.cond(S, m.id).hurt > 0 then line = B3.FATE.hurt[1]
      else line = B3.FATE.role[m.role] end
      paras[#paras + 1] = fill(line, tok, { N = m.name })
    end
  end
  local st2 = {}
  for f = 1, 3 do st2[#st2 + 1] = R.FAC[f] .. ' ' .. R.rep_word(R.rep(S, f)) end
  paras[#paras + 1] = 'Net worth at the end was ' .. nw .. ' credits, ' .. ((S.debt or 0) > 0 and ('with ' .. S.debt .. ' still owed on the note') or 'with the note paid in full') .. '. The dockside gossip had a name for that: ' .. R.rank(nw) .. '. Standing: ' .. table.concat(st2, ', ') .. '.'
  return { title = R.ENDING_NAME[ending] or 'End of the Season', paras = paras }
end

------------------------------------------------------------------ public

-- Build the text of a scene. st = { kind, a, b, c, jumps, lane }
function ST.make(S, st)
  local f = ({ launch = launch, depart = depart, vignette = vignette, place = place, epilogue = epilogue, walkout = walkout, recruit = recruit, act = act })[st.kind]
  local s = f(S, st)
  local out = {}
  local faces = {}
  for _k, para in ipairs(s.paras) do
    if type(para) == 'table' then out[#out + 1] = clean(para[1]); faces[#out] = para
    elseif para and para ~= '' then out[#out + 1] = clean(para) end
  end
  return { title = clean(s.title), paras = out, faces = faces }
end

-- Is a crew scene due for this departure? A flight pair is chosen from the seed and the day.
function ST.pair(S, day)
  local party = R.party(S)
  if #party < 2 then return 1, 1 end
  local r = G.stream(S.seed, 8000 + day)
  local a = r.int(#party) + 1
  local b
  repeat b = r.int(#party) + 1 until b ~= a
  return a, b
end

return ST
