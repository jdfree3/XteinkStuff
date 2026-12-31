-- Rim Runner, milestone 2: a seeded new run (captain, crew pick, bare ship, sector map) and the trading
-- loop: port, market, dock, travel along generated lanes with events, weekly wages, a 60 day season.
-- Everything is generated from one seed; art is drawn with vector primitives. For XTOS Licorice, API 2.x.

local D = require('data')
local G = require('gen')
local A = require('art')
local R = require('game')
local ST = require('story')
local C = require('cockpit')
local K = require('combat')
local PG = require('portrait')

-- portraits come from the rendered layers where the host can show them, else the vector drawing.
-- They look to the right; flip turns one to the left. No backdrop and no frame anywhere.
local function portrait(gg, x, y, size, look, flip)
  if PG.draw(gg, x, y, size, look, true, flip) then return end
  A.portrait(gg, x, y, size, look)
end

local W, H = kit.W, kit.H
local TOP = 8
local SHORT_BG = { 'Soldier', 'Smuggler', 'Pilot', 'Doctor', 'Hustler' }
local ABBR = { 'Grt', 'Wit', 'Cha', 'Gun', 'Plt', 'Sav' }

local S = { screen = 'home', seed = 1, rolls = 0, cap = nil, cands = nil, hired = {}, sel = 1, ship = nil,
            starter = 1, map = nil, showall = false, day = 1, cr = 0, owed = 0, rn = 0, arr = 1, loc = 1, fuel = 0, hull = 0,
            cargo = {}, hag = nil, ev = nil, over = nil, note = nil, gsel = 1, dest = nil, started = false, fl = nil }
local ERR = nil

local function hex(n) return string.format('%06X', n % 16777216) end
local function in_rect(x, y, rx, ry, rw, rh) return x >= rx and x < rx + rw and y >= ry and y < ry + rh end
local function txt(gg, x, y, s, f) gg:text(x, y, s, { font = kit.font(f or 'small') }) end
local function para(gg, x, y, s, w, maxl, f)
  local ls = kit.wrap(s, f or 'small', w)
  local lh = kit.line_h(f or 'small') + 1
  local n = math.min(#ls, maxl or 99)
  if n < #ls and n > 0 then ls[n] = ls[n]:gsub('%s*%S+$', '') .. '...' end
  for i = 1, n do txt(gg, x, y, ls[i], f); y = y + lh end
  return y
end
local GAME_SCREENS = { episode = true, port = true, market = true, dock = true, fly = true, status = true, event = true, flight = true, crew = true, look = true, cantina = true, combat = true }

local function SH() return C.pick(S.seed) end
local MENU = { 364, 58, 104, 28 }

-- game screens get the cockpit indicator strip; setup screens keep the plain header
local function header(gg, title, sub, menu)
  if S.started and GAME_SCREENS[S.screen] then
    C.hud(gg, S, R, title, sub, menu)
  else
    C.plate(gg, title, sub)
  end
end
local function btn(gg, x, y, w, h, label, on, f, o)
  o = o or {}
  if f then o.f = f end
  C.key(gg, SH(), x, y, w, h, label, on, o)
end

------------------------------------------------------------------ story

-- A story is laid out as blocks: plain paragraphs, which may run over a page break, and spoken ones,
-- which keep the speaker's portrait beside them and stay whole. x, w and y are fixed here, once a scene.
local ST_Y0, ST_Y1, ST_LH, FACE = 78, 662, 24, 88
local function face_look(id) return id == 0 and S.cap.look or (S.cands[id] and S.cands[id].look) end

local function lay_story(sc, FACE, gap)
  local pages, cur, y = {}, {}, ST_Y0
  local function turn() if #cur > 0 then pages[#pages + 1] = cur end; cur, y = {}, ST_Y0 end
  for i, p in ipairs(sc.paras) do
    local f = sc.faces[i]
    local look = f and face_look(f.who)
    if look then
      local ls = kit.wrap(p, 'small', W - 66 - FACE - 14)
      local h = math.max(FACE + 4, #ls * ST_LH)
      if y + h > ST_Y1 then turn() end
      local right = f.side == 2
      cur[#cur + 1] = { y = y, x = right and 32 or 32 + FACE + 14, ls = ls, look = look, fx = right and W - 34 - FACE or 34, flip = right,
                        face = FACE, dy = math.max(0, (FACE + 4 - #ls * ST_LH) // 2) }
      y = y + h + gap - 2
    else
      local ls = kit.wrap(p, 'small', W - 66)
      local k = 1
      while k <= #ls do
        local room = (ST_Y1 - y) // ST_LH
        if room < math.min(2, #ls - k + 1) then turn(); room = (ST_Y1 - y) // ST_LH end
        local part = {}
        while k <= #ls and #part < room do part[#part + 1] = ls[k]; k = k + 1 end
        cur[#cur + 1] = { y = y, x = 32, ls = part, dy = 0 }
        y = y + #part * ST_LH
      end
      y = y + gap
    end
  end
  turn()
  if #pages == 0 then pages[1] = {} end
  return pages
end

local laid
local function story_pages(st)
  local key = table.concat({ st.kind, st.a, st.b, st.c, S.seed, S.day, S.loc }, ':')
  if laid and laid.key == key and laid.st == st then return laid.title, laid.pages end
  local sc = ST.make(S, st)
  local pages = lay_story(sc, FACE, 16)
  if #pages > 1 then
    -- a few lines left over: smaller faces and closer lines may save the page turn
    local tight = lay_story(sc, 76, 8)
    if #tight < #pages then pages = tight end
  end
  laid = { key = key, st = st, title = sc.title, pages = pages }
  return sc.title, pages
end

local function show_story(kind, a, b, c, ret, extra)
  S.story = { kind = kind, a = a or 0, b = b or 0, c = c or 0, jumps = extra and extra.jumps or 0, lane = extra and extra.lane or 'plain', page = 1, ret = ret }
  S.screen = 'story'
end

local function draw_story(gg)
  local st = S.story
  local title, pages = story_pages(st)
  if st.page > #pages then st.page = #pages end
  st.pages = #pages
  C.story_frame(gg, title, st.page, #pages)
  for _k, b in ipairs(pages[st.page]) do
    if b.look then
      portrait(gg, b.fx, b.y + 2, b.face, b.look, b.flip)
    end
    for i, l in ipairs(b.ls) do txt(gg, b.x, b.y + b.dy + (i - 1) * ST_LH, l, 'small') end
  end
  if st.page > 1 then btn(gg, 358, 730, 110, 54, 'Back', true) end
  btn(gg, 12, 730, st.page > 1 and 336 or 456, 54, st.page < #pages and 'Next' or 'Continue', true, nil, { lit = st.page >= #pages })
end

local function tap_story(x, y)
  local st = S.story
  if not st then S.screen = 'port'; return end
  if st.page > 1 and in_rect(x, y, 358, 730, 110, 54) then st.page = st.page - 1; return end
  local lx = 12
  local lw = st.page > 1 and 336 or 456
  if in_rect(x, y, lx, 730, lw, 54) then
    if not st.pages then local _t, pg = story_pages(st); st.pages = #pg end
    if st.page < st.pages then st.page = st.page + 1
    else
      local ret = st.ret
      S.story = nil
      if ret == 'event' and not S.ev then ret = S.fl and 'flight' or 'port' end
      if ret == 'flight' and not S.fl then ret = 'port' end
      if ret == 'episode' and not S.ep then ret = 'port' end
      S.screen = ret
    end
  end
end

------------------------------------------------------------------ run state

local function new_seed()
  local t = math.floor(kit.now_ms() or 424242) % 1000003
  return (t * 7 + 12345) % 16777213 + 1
end

local function build(seed, looks)
  S.seed = seed
  G.looks = looks or G.LOOKS
  S.rolls = 0
  S.cap = G.captain(seed, 0)
  S.cands = G.candidates(seed)
  S.hired, S.sel = {}, 1
  S.ships, S.shipi = G.ships(seed), 1
  S.ship = S.ships[1]
  S.cargo = {}
  S.starter = 1
  S.map = G.map(seed)
  S.showall = false
  S.started, S.ev, S.over, S.note, S.dest, S.gsel, S.fl = false, nil, nil, nil, nil, 1, nil
  S.cb, S.cbend = nil, nil
  S.mods, S.parts, S.ysel = nil, 0, 1
  S.recruits, S.added, S.flags, S.seen, S.epday, S.ep = {}, {}, {}, {}, 0, nil
  S.pq, S.rum, S.scan, S.cond, S.rel, S.burnwk = {}, {}, {}, {}, {}, -1
  S.visited, S.trips, S.story = {}, 0, nil
  S.restyled, S.was = {}, nil
  S.morale, S.stn, S.gone, S.rested, S.csel = 3, {}, {}, nil, 1
end

local LOOK = { 'face', 'hair', 'beard', 'coat', 'prop', 'eyes', 'mouth' }

local function save()
  local c = S.cap
  local l = c.look
  local sc = S.screen
  if sc == 'market' or sc == 'dock' or sc == 'fly' or sc == 'status' or sc == 'crew' or sc == 'look' or sc == 'cantina' then sc = 'port' end
  local cg, kn = {}, {}
  for g = 1, #D.GOODS do if (S.cargo[g] or 0) > 0 then cg[#cg + 1] = g .. ':' .. S.cargo[g] end end
  for i = 1, #S.map.sys do if S.map.known[i] then kn[#kn + 1] = i end end
  local lines = {
    'seed=' .. S.seed, 'looks=' .. G.looks, 'screen=' .. sc, 'rolls=' .. S.rolls, 'name=' .. c.first .. '|' .. c.last, 'bg=' .. c.bg,
    string.format('look=%d,%d,%d,%d,%d,%d,%d', l.face, l.hair, l.beard, l.coat, l.prop, l.eyes, l.mouth),
    'extra=' .. table.concat(c.extra, ','), 'hired=' .. table.concat(S.hired, ','), 'starter=' .. S.starter, 'hullc=' .. (S.shipi or 0), 'sel=' .. S.sel,
  }
  if S.started then
    lines[#lines + 1] = 'game=1'
    lines[#lines + 1] = string.format('state=%d,%d,%d,%d,%d,%d,%d,%d,%d', S.day, S.cr, S.owed, S.rn, S.arr, S.loc, S.fuel, S.hull, S.sold_total or 0)
    local mm = {}
    for i = 1, 6 do local v, mk = R.mod(S, i); mm[#mm + 1] = v * 10 + mk end
    lines[#lines + 1] = 'mods=' .. table.concat(mm, ',')
    lines[#lines + 1] = 'parts=' .. (S.parts or 0)
    lines[#lines + 1] = 'cargo=' .. table.concat(cg, ',')
    lines[#lines + 1] = 'known=' .. table.concat(kn, ',')
    if S.hag then lines[#lines + 1] = 'hag=' .. S.hag.arr .. ',' .. S.hag.pct end
    local im = {}
    for k, t in pairs(S.imp or {}) do if t.n ~= 0 then im[#im + 1] = k .. ':' .. t.n .. ':' .. t.d end end
    if #im > 0 then lines[#lines + 1] = 'imp=' .. table.concat(im, ',') end
    if S.ev and S.ev.stage == 'choose' then lines[#lines + 1] = 'ev=' .. S.ev.ev.kind .. ',' .. S.ev.ev.ei .. ',' .. S.ev.ev.k end
    if S.cb then lines[#lines + 1] = 'cb=' .. K.pack(S); local u = {}; for n in pairs(S.cb.used) do u[#u + 1] = n end; table.sort(u); lines[#lines + 1] = 'cbu=' .. table.concat(u, '|'); lines[#lines + 1] = 'cbsel=' .. (S.cb.sel or '') end
    if S.over then lines[#lines + 1] = 'over=' .. S.over end
    lines[#lines + 1] = string.format('crew=%d,%d,%d,%d,%d,%d,%d', S.morale or 3, S.nwprev or 0, S.rested or 0, (S.stn and S.stn.helm) or -1, (S.stn and S.stn.engine) or -1, (S.stn and S.stn.guns) or -1, 0)
    local gn = {}
    for i = 1, #S.cands do if S.gone and S.gone[i] then gn[#gn + 1] = i end end
    lines[#lines + 1] = 'gone=' .. table.concat(gn, ',')
    -- crew whose look was changed on the crew screen; everyone else is made again from the seed
    local rs = {}
    for i = 1, #S.cands do
      if S.restyled[i] then
        local v = {}
        for k, key in ipairs(LOOK) do v[k] = S.cands[i].look[key] end
        rs[#rs + 1] = i .. ':' .. table.concat(v, '.')
      end
    end
    if #rs > 0 then lines[#lines + 1] = 'restyled=' .. table.concat(rs, ',') end
    local vs = {}
    for i = 1, #S.map.sys do if S.visited and S.visited[i] then vs[#vs + 1] = i end end
    lines[#lines + 1] = 'visited=' .. table.concat(vs, ',')
    lines[#lines + 1] = 'trips=' .. (S.trips or 0)
    local rc, ad, fg, sn = {}, {}, {}, {}
    for _k, ri in ipairs(S.recruits or {}) do rc[#rc + 1] = ri end
    for _k, a in ipairs(S.added or {}) do ad[#ad + 1] = a[1] .. ':' .. a[2] end
    for f in pairs(S.flags or {}) do fg[#fg + 1] = f end
    for f in pairs(S.seen or {}) do sn[#sn + 1] = f end
    table.sort(fg); table.sort(sn)
    lines[#lines + 1] = 'recruits=' .. table.concat(rc, ',')
    lines[#lines + 1] = 'added=' .. table.concat(ad, ',')
    lines[#lines + 1] = 'flags=' .. table.concat(fg, '|')
    lines[#lines + 1] = 'seen=' .. table.concat(sn, '|')
    lines[#lines + 1] = 'epday=' .. (S.epday or 0)
    if S.ep and S.ep.stage == 'choose' then lines[#lines + 1] = 'ep=' .. S.ep.id .. ':' .. (S.ep.who or 0) .. ':' .. (S.ep.page or 1) end
    local pq, rm, sc = {}, {}, {}
    for cid, q in pairs(S.pq or {}) do pq[#pq + 1] = cid .. ':' .. q.s .. ':' .. q.d end
    for i in pairs(S.rum or {}) do rm[#rm + 1] = i end
    for i, d in pairs(S.scan or {}) do sc[#sc + 1] = i .. ':' .. d end
    table.sort(pq); table.sort(rm); table.sort(sc)
    lines[#lines + 1] = 'pq=' .. table.concat(pq, ',')
    local cn, rl = {}, {}
    for id, c in pairs(S.cond or {}) do cn[#cn + 1] = id .. ':' .. c.w .. ':' .. (c.tired and 1 or 0) .. ':' .. c.hurt .. ':' .. c.hd end
    for k, v in pairs(S.rel or {}) do if v ~= 0 then rl[#rl + 1] = k .. ':' .. v end end
    table.sort(cn); table.sort(rl)
    lines[#lines + 1] = 'cond=' .. table.concat(cn, ',')
    lines[#lines + 1] = 'rel=' .. table.concat(rl, ',')
    lines[#lines + 1] = 'burn=' .. (S.burnwk or -1)
    lines[#lines + 1] = 'terms=' .. (S.terms or 1)
    lines[#lines + 1] = string.format('camp=%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d', S.debt or 0, S.paid or 0, S.missed or 0, S.inst or 0,
      R.rep(S, 1) + 10, R.rep(S, 2) + 10, R.rep(S, 3) + 10, S.side or 0, S.arc or 0, S.actseen or 1, S.tows or 0)
    local px = {}
    for i, t in pairs(S.px or {}) do
      local v = {}
      for g = 1, #D.GOODS do v[g] = t[g] or 0 end
      px[#px + 1] = i .. ':' .. t.d .. ':' .. table.concat(v, '.')
    end
    table.sort(px)
    lines[#lines + 1] = 'px=' .. table.concat(px, ',')
    lines[#lines + 1] = 'rum=' .. table.concat(rm, ',')
    lines[#lines + 1] = 'scn=' .. table.concat(sc, ',')
    local sy = S.story
    if sy and S.screen == 'story' then
      lines[#lines + 1] = string.format('story=%s,%d,%d,%d,%d,%s,%d,%s', sy.kind, sy.a, sy.b, sy.c, sy.jumps, sy.lane, sy.page, sy.ret)
    end
    if S.fl then
      local f = S.fl
      lines[#lines + 1] = string.format('fl=%d,%d,%d,%d,%d,%d,%d,%s', f.from, f.to, f.dep, f.jumps, f.pos, f.risk, f.cost, f.lane)
      if f.ev then lines[#lines + 1] = 'fev=' .. f.ev.kind .. ',' .. f.ev.ei .. ',' .. f.ev.k end
    end
  end
  kit.write('run.txt', table.concat(lines, '\n'))
end

local function ints(s)
  local t = {}
  for v in (s or ''):gmatch('%-?%d+') do t[#t + 1] = tonumber(v) end
  return t
end

local function load()
  local s = kit.read('run.txt')
  if not s then return false end
  local kv = kit.kv(s)
  local seed = tonumber(kv.seed)
  if not seed then return false end
  build(seed, tonumber(kv.looks) or 1)
  S.rolls = tonumber(kv.rolls) or 0
  local f, l = (kv.name or ''):match('^(.-)|(.*)$')
  if f and f ~= '' then S.cap.first, S.cap.last = f, l end
  S.cap.bg = tonumber(kv.bg) or 1
  local lk = ints(kv.look)
  if #lk >= 7 then S.cap.look = { face = lk[1], hair = lk[2], beard = lk[3], coat = lk[4], prop = lk[5], eyes = lk[6], mouth = lk[7] } end
  local ex = ints(kv.extra)
  local used = 0
  for i = 1, 6 do S.cap.extra[i] = ex[i] or 0; used = used + S.cap.extra[i] end
  S.cap.pts = 4 - used
  S.hired = ints(kv.hired)
  S.recruits = {}
  for k, ri in ipairs(ints(kv.recruits)) do S.recruits[k] = ri; S.cands[#S.cands + 1] = G.recruit(S.seed, k, ri, S.cands, S.cap.first) end
  for i, v in (kv.restyled or ''):gmatch('(%d+):([%d%.]+)') do
    local cd = S.cands[tonumber(i)]
    if cd then
      local k = 0
      for n in v:gmatch('%d+') do k = k + 1; if LOOK[k] then cd.look[LOOK[k]] = tonumber(n) end end
      S.restyled[tonumber(i)] = true
    end
  end
  S.starter = tonumber(kv.starter) or 1
  -- saves from before the hull choice keep their old seeded ship
  local hc = tonumber(kv.hullc)
  if hc and S.ships[hc] then S.shipi = hc; S.ship = S.ships[hc] else S.shipi = 0; S.ship = G.ship(seed) end
  S.mods, S.parts = nil, tonumber(kv.parts) or 0
  local mm = ints(kv.mods)
  if #mm == 6 then S.mods = {}; for i = 1, 6 do S.mods[i] = { mm[i] // 10, math.max(1, mm[i] % 10) } end end
  S.sel = tonumber(kv.sel) or 1
  local sc = kv.screen
  local ok = { creator = true, pick = true, ship = true, port = true, event = true, ledger = true, flight = true, story = true, combat = true, episode = true }
  S.screen = ok[sc] and sc or (sc == 'sector' and 'ship' or 'home')
  if kv.game == '1' then
    local st = ints(kv.state)
    if #st >= 8 then
      S.day, S.cr, S.owed, S.rn, S.arr, S.loc, S.fuel, S.hull = st[1], st[2], st[3], st[4], st[5], st[6], st[7], st[8]
      S.sold_total = st[9] or 0
      S.started = true
      S.cargo = {}
      for g, q in (kv.cargo or ''):gmatch('(%d+):(%d+)') do S.cargo[tonumber(g)] = tonumber(q) end
      S.added = {}
      for sa, sk in (kv.added or ''):gmatch('(%d+):(%d+)') do
        local a, k = tonumber(sa), tonumber(sk)
        if G.add_system(S.map, S.seed, #S.added + 1, a, k) then S.added[#S.added + 1] = { a, k } end
      end
      S.map.known = {}
      for _k, i in ipairs(ints(kv.known)) do S.map.known[i] = true end
      S.flags, S.seen = {}, {}
      for f in (kv.flags or ''):gmatch('[^|]+') do S.flags[f] = true end
      for f in (kv.seen or ''):gmatch('[^|]+') do S.seen[f] = true end
      S.epday = tonumber(kv.epday) or 0
      S.ep = nil
      local eid, ew, epg = (kv.ep or ''):match('^([%w_]+):?(%d*):?(%d*)$')
      if eid and R.ep_by_id(eid) then S.ep = { id = eid, stage = 'choose', who = (tonumber(ew) or 0) > 0 and tonumber(ew) or nil, page = tonumber(epg) or 1 } end
      S.pq, S.rum, S.scan = {}, {}, {}
      for sc, q, d in (kv.pq or ''):gmatch('(%d+):(%d+):(%d+)') do
        local c = tonumber(sc); S.pq[c] = { s = tonumber(q), d = tonumber(d) }
        if S.pq[c].s >= 3 and S.cands[c] then S.cands[c].pqdone = true end
      end
      for _k, i in ipairs(ints(kv.rum)) do S.rum[i] = true end
      S.cond, S.rel = {}, {}
      for id, w, t, h, hd in (kv.cond or ''):gmatch('(%d+):(%d+):(%d):(%d):(%d+)') do
        S.cond[tonumber(id)] = { w = tonumber(w), tired = t == '1', hurt = tonumber(h), hd = tonumber(hd) }
      end
      for a, b, v in (kv.rel or ''):gmatch('(%d+):(%d+):(%-?%d+)') do S.rel[a .. ':' .. b] = tonumber(v) end
      S.burnwk = tonumber(kv.burn) or -1
      R.set_terms(S, tonumber(kv.terms) or 1)
      local cp = ints(kv.camp)
      if #cp >= 10 then
        S.debt, S.paid, S.missed, S.inst = cp[1], cp[2], cp[3], cp[4]
        S.rep = { cp[5] - 10, cp[6] - 10, cp[7] - 10 }
        S.side = cp[8] > 0 and cp[8] or nil
        S.arc, S.actseen = cp[9], cp[10]
        S.tows = cp[11] or 0
      else
        S.debt, S.paid, S.missed, S.inst, S.rep, S.side, S.arc, S.actseen = R.NOTE, 0, 0, 0, { 0, 0, 0 }, nil, 0, 1
      end
      for i, d in (kv.scn or ''):gmatch('(%d+):(%d+)') do S.scan[tonumber(i)] = tonumber(d) end
      S.px = {}
      for i, d, v in (kv.px or ''):gmatch('(%d+):(%d+):([%d%.]+)') do
        local t = { d = tonumber(d) }
        local g = 0
        for n in v:gmatch('%d+') do g = g + 1; t[g] = tonumber(n) end
        S.px[tonumber(i)] = t
      end
      local hg = ints(kv.hag)
      if #hg >= 2 then S.hag = { arr = hg[1], pct = hg[2] } end
      S.over = kv.over
      local cw = ints(kv.crew)
      S.morale = cw[1] or 3
      S.nwprev = cw[2]
      S.rested = (cw[3] and cw[3] > 0) and cw[3] or nil
      S.stn = {}
      if cw[4] and cw[4] >= 0 then S.stn.helm = cw[4] end
      if cw[5] and cw[5] >= 0 then S.stn.engine = cw[5] end
      if cw[6] and cw[6] >= 0 then S.stn.guns = cw[6] end
      S.gone = {}
      for _k, i in ipairs(ints(kv.gone)) do S.gone[i] = true end
      S.visited = {}
      for _k, i in ipairs(ints(kv.visited)) do S.visited[i] = true end
      S.trips = tonumber(kv.trips) or 0
      S.imp = {}
      for k, n, d in (kv.imp or ''):gmatch('(%d+):(%-?%d+):(%d+)') do S.imp[tonumber(k)] = { n = tonumber(n), d = tonumber(d) } end
      local ev = ints((kv.ev or ''):gsub('^%a+', ''))
      local kind = (kv.ev or ''):match('^(%a+)')
      if kind and #ev >= 2 then S.ev = { ev = R.make_event(S, kind, ev[1], ev[2]), stage = 'choose' } end
      local fl = ints((kv.fl or ''):gsub('[%a]+$', ''))
      if #fl >= 7 then
        S.fl = { from = fl[1], to = fl[2], dep = fl[3], jumps = fl[4], pos = fl[5], risk = fl[6], cost = fl[7], lane = (kv.fl or ''):match('(%a+)$') or 'plain' }
        local fk = (kv.fev or ''):match('^(%a+)')
        local fe = ints((kv.fev or ''):gsub('^%a+', ''))
        if fk and #fe >= 2 then S.fl.ev = R.make_event(S, fk, fe[1], fe[2]) end
      end
    end
  end
  if not S.started and (S.screen == 'port' or S.screen == 'event' or S.screen == 'ledger' or S.screen == 'flight') then S.screen = 'ship' end
  S.story = nil
  if S.screen == 'story' then
    local k, a, b, c, j, ln, pg, rt = (kv.story or ''):match('^(%a+),(%-?%d+),(%-?%d+),(%-?%d+),(%-?%d+),(%a+),(%d+),(%a+)$')
    if k and S.started then
      S.story = { kind = k, a = tonumber(a), b = tonumber(b), c = tonumber(c), jumps = tonumber(j), lane = ln, page = tonumber(pg), ret = rt }
    else
      S.screen = S.started and 'port' or 'ship'
    end
  end
  S.cb, S.cbend = nil, nil
  if kv.cb then K.unpack(S, ints(kv.cb), kv.cbu); if S.cb and kv.cbsel and kv.cbsel ~= '' then S.cb.sel = kv.cbsel end end
  if S.screen == 'combat' and not S.cb then S.screen = S.fl and 'flight' or 'port' end
  if S.cb then S.screen = 'combat' end
  if S.screen == 'event' and not S.ev then S.screen = S.fl and 'flight' or 'port' end
  if S.screen == 'flight' and not S.fl then S.screen = 'port' end
  if S.screen == 'episode' and not S.ep then S.screen = 'port' end
  if S.screen == 'port' and S.fl then S.screen = 'flight' end
  if S.fl and S.fl.pos == 100 then S.note = 'Landed on day ' .. S.day .. '.' end
  if S.screen == 'ledger' and not S.over then S.screen = 'port' end
  return true
end

local function is_hired(i) for _k, v in ipairs(S.hired) do if v == i then return true end end return false end

local function ok_modal(msg)
  kit.show({ title = msg, rows = { { { 'OK', kit.close } } }, cancel = kit.close })
end

------------------------------------------------------------------ home

local function home_seed()
  local kv = kit.read('run.txt') and kit.kv(kit.read('run.txt')) or nil
  local sd = kv and tonumber(kv.seed)
  return sd or S.seed
end

local function draw_home(gg)
  local sh = C.pick(home_seed())
  local L = C.HOME[sh]
  C.home_scene(gg, sh, S, S.ship and S.ship.shape or 1, S.started and R.have(S) or nil)
  local has = kit.read('run.txt') ~= nil
  btn(gg, L.new[1], L.new[2], L.new[3], L.new[4], 'New Run', true, nil, { hatch = true, lit = false })
  btn(gg, L.cont[1], L.cont[2], L.cont[3], L.cont[4], has and 'Continue' or 'No save', has)
  C.home_decor(gg, sh, S)
  local sy = sh == 1 and 442 or 548
  if has then
    local kv = kit.kv(kit.read('run.txt'))
    txt(gg, 12, sy, kit.short('Seed ' .. hex(tonumber(kv.seed) or 0) .. ', ' .. (kv.name or ''):gsub('|', ' '), 40), 'small')
  end
  local ty = sh == 1 and 470 or 580
  para(gg, 12, ty, 'Sixty days to trade on the Rim, keep the crew paid and clear the Ariati note.', W - 24, 2)
  -- the build, bottom right: prebuild.py fills it in from the manifest
  local v = 'v@VERSION@'
  local vw = kit.width(kit.font('small'), v)
  gg:rect(W - 26 - vw, 772, vw + 6, 20, { fill = true, color = 0 })
  txt(gg, W - 23 - vw, 771, v, 'small')
  -- if the rendered art could not be shown, say why, so a photo of this screen tells the story
  if A.SP.why then
    local ls = kit.wrap('Art problem, ' .. A.SP.why, 'small', W - 60)
    local n = math.min(4, #ls)
    gg:rect(16, 766 - n * 22 - 8, W - 32, n * 22 + 8, { fill = true, color = 0 })
    gg:rect(16, 766 - n * 22 - 8, W - 32, n * 22 + 8, { line_width = 2 })
    for i = 1, n do txt(gg, 26, 766 - n * 22 - 4 + (i - 1) * 22, ls[i], 'small') end
  end
end

local function tap_home(x, y)
  local L = C.HOME[C.pick(home_seed())]
  if C.hit(x, y, L.new) then build(new_seed()); S.screen = 'creator'
  elseif C.hit(x, y, L.cont) then
    if load() then if S.screen == 'home' then S.screen = 'creator' end else ok_modal('No saved run yet.') end
  end
end

------------------------------------------------------------------ captain creator

-- the look settings, each cycled with arrows. Names follow the artwork layers.
local OPT = {
  { 'Face', 'face', { 'Oval', 'Round', 'Square', 'Long', 'Broad', 'Heart' } },
  { 'Hair', 'hair', { 'Bald', 'Swept', 'Mohawk', 'Curls', 'Shaggy', 'Topknot', 'Buzz cut', 'Long', 'Ponytail', 'Braids', 'Afro', 'Dreads',
    'Pompadour', 'Bob', 'Side part', 'Spikes' } },
  { 'Eyes', 'eyes', { 'Plain', 'Sharp', 'Heavy' } },
  { 'Mouth', 'mouth', { 'Level', 'Curved', 'Smirk' } },
  { 'Beard', 'beard', { 'None', 'Mustache', 'Goatee', 'Short beard', 'Mutton chops', 'Full beard', 'Stubble', 'Handlebar', 'Walrus', 'Braided', 'Forked' } },
  { 'Coat', 'coat', { 'Uniform', 'Doctor coat', 'Tank top', 'Leather', 'Flight suit', 'Work vest', 'Duster', 'Poncho', 'Bomber', 'Space suit', 'Dress suit' } },
  { 'Extra', 'prop', { 'None', 'Shades', 'Bandana', 'Pipe', 'Bandolier', 'Eyepatch', 'Western hat', 'Officer cap', 'Knit cap', 'Goggles', 'Glasses',
    'Cigar', 'Headset', 'Scarf', 'Scar', 'Optic' } },
}
local CARD = { 12, 58, 456, 192 }
local ROW0, ROWH, CELL_W, CELL_H, ARW = 258, 50, 222, 44, 40
local TAB_Y, READ_Y, READ_H, STAT_Y = 466, 506, 140, 652
local SEED_BTN = { 356, 8, 112, 34 }
local function cell(i) return 12 + ((i - 1) % 2) * (CELL_W + 12), ROW0 + ((i - 1) // 2) * ROWH end

local function cap_name() return S.cap.first .. ' ' .. S.cap.last end

-- background tabs sized to their labels so none overflows
local function bg_tabs()
  local f = kit.font('small')
  local ws, tot = {}, 0
  for i = 1, 5 do ws[i] = kit.width(f, SHORT_BG[i]) + 12; tot = tot + ws[i] end
  local gap = 4
  local extra = (W - 24 - 4 * gap - tot) / 5
  local out, x = {}, 12
  for i = 1, 5 do
    local w = math.max(30, math.floor(ws[i] + extra))
    out[i] = { x, w }
    x = x + w + gap
  end
  return out
end

-- the Captain's ID card, filled in by the choices below it. The picture sits on the card, unframed.
local function id_card(gg, c, bg, o)
  local x, y, w, h = CARD[1], CARD[2], CARD[3], CARD[4]
  local r = 12
  gg:polygon({ x + r, y, x + w - r, y, x + w, y + r, x + w, y + h - r, x + w - r, y + h, x + r, y + h, x, y + h - r, x, y + r }, { line_width = 3 })
  gg:polygon({ x + r + 2, y + 5, x + w - r - 2, y + 5, x + w - 5, y + r + 2, x + w - 5, y + h - r - 2, x + w - r - 2, y + h - 5, x + r + 2, y + h - 5, x + 5, y + h - r - 2, x + 5, y + r + 2 }, { line_width = 1 })
  local px, py = x + 10, y + h - 6 - 140
  if not PG.draw(gg, px, py, 140, c.look, true) then A.portrait(gg, px, py, 140, c.look) end
  local cx, cw = x + 160, w - 172
  local f = kit.font('small')
  txt(gg, cx, y + 6, 'Rim Crew Pass', 'small')
  local no = 'No. ' .. hex(S.seed)
  txt(gg, cx + cw - kit.width(f, no), y + 6, no, 'small')
  gg:line(cx, y + 29, cx + cw, y + 29, { line_width = 2 })
  txt(gg, cx, y + 33, kit.short(cap_name(), 20), 'medium')
  txt(gg, cx, y + 62, 'Captain, ' .. bg.name:lower(), 'small')
  gg:line(cx, y + 87, cx + cw, y + 87, { line_width = 1 })
  txt(gg, cx, y + 90, kit.short('Skill  ' .. bg.skill, 30), 'small')
  txt(gg, cx, y + 111, kit.short('Trait  ' .. o.trait, 30), 'small')
  -- stats in a 3 by 2 grid, as the steppers below set them
  local st = G.captain_stats(c)
  local ab = { 'Grt', 'Wit', 'Cha', 'Gun', 'Plt', 'Sav' }
  C.hatch(gg, cx, y + 134, cw, 5, 4, 1)
  for i = 1, 6 do
    local col, row = (i - 1) % 3, (i - 1) // 3
    txt(gg, cx + col * (cw // 3), y + 142 + row * 22, ab[i] .. ' ' .. st[i], 'small')
  end
end

-- the seven look settings, shared by the captain creator and the crew's look page
local function draw_opts(gg, look)
  local fs = kit.font('small')
  for i, op in ipairs(OPT) do
    local x, y = cell(i)
    local n = #op[3]
    local v = look[op[2]] or 1
    gg:rect(x, y, CELL_W, CELL_H, { line_width = 1 })
    btn(gg, x, y, ARW, CELL_H, '<', true, 'small')
    btn(gg, x + CELL_W - ARW, y, ARW, CELL_H, '>', true, 'small')
    local cx, cw = x + ARW, CELL_W - 2 * ARW
    local lab = op[1] .. ' ' .. v .. '/' .. n
    txt(gg, cx + (cw - kit.width(fs, lab)) // 2, y + 1, lab, 'small')
    local name = kit.short(op[3][v] or '?', 14)
    txt(gg, cx + (cw - kit.width(fs, name)) // 2, y + 21, name, 'small')
  end
end
local function tap_opts(x, y, look)
  for i, op in ipairs(OPT) do
    local cx, cy = cell(i)
    if in_rect(x, y, cx, cy, CELL_W, CELL_H) then
      local n = #op[3]
      local v = look[op[2]] or 1
      if x < cx + CELL_W // 2 then v = (v - 2) % n + 1 else v = v % n + 1 end
      look[op[2]] = v
      return true
    end
  end
  return false
end

local function draw_creator(gg)
  local c = S.cap
  local bg = D.CAP_BG[c.bg]
  local o = D.ORIGINS[bg.origin]
  -- a slim header so the ID card has room; the seed is printed on the card
  txt(gg, 12, 8, 'Your Captain', 'large')
  txt(gg, 20 + kit.width(kit.font('large'), 'Your Captain'), 18, 'Step 1 of 3', 'small')
  btn(gg, SEED_BTN[1], SEED_BTN[2], SEED_BTN[3], SEED_BTN[4], 'New seed', true, 'small')
  gg:line(0, 48, W, 48, { line_width = 2 })
  gg:line(0, 52, W, 52, { line_width = 1 })
  gg:polygon({ W // 2 - 8, 50, W // 2, 44, W // 2 + 8, 50, W // 2, 56 }, { fill = true })
  id_card(gg, c, bg, o)
  draw_opts(gg, c.look)
  local x8, y8 = cell(8)
  btn(gg, x8, y8, CELL_W // 2 - 3, CELL_H, 'Name', true, 'small')
  btn(gg, x8 + CELL_W // 2 + 3, y8, CELL_W // 2 - 3, CELL_H, 'Random', true, 'small')
  local tabs = bg_tabs()
  for i = 1, 5 do
    local x, w = tabs[i][1], tabs[i][2]
    gg:rect(x, TAB_Y, w, 34, { line_width = c.bg == i and 4 or 1 })
    local label = SHORT_BG[i]
    txt(gg, x + (w - kit.width(kit.font('small'), label)) // 2, TAB_Y + 6, label, 'small')
  end
  C.readout(gg, 12, READ_Y, W - 24, READ_H)
  local lh = kit.line_h('small') + 1
  local ty = para(gg, 24, READ_Y + 6, bg.skill .. ', ' .. bg.stext .. ' ' .. o.trait .. ', ' .. o.ttext, W - 52, 2)
  local left = (READ_Y + READ_H - 6 - ty) // lh
  if left > 0 then para(gg, 24, ty + 2, G.captain_story(S.seed, c), W - 52, left) end
  local st = G.captain_stats(c)
  for i = 1, 6 do
    local col, row = (i - 1) % 3, (i - 1) // 3
    local x, y = 12 + col * 154, STAT_Y + row * 46
    gg:rect(x, y, 148, 44, { line_width = 1 })
    txt(gg, x + 8, y + 1, D.STATS[i], 'small')
    btn(gg, x + 4, y + 22, 38, 20, '-', c.extra[i] > 0, 'small')
    btn(gg, x + 106, y + 22, 38, 20, '+', c.pts > 0, 'small')
    local v = tostring(st[i])
    txt(gg, x + 74 - kit.width(kit.font('medium'), v) // 2, y + 17, v, 'medium')
  end
  btn(gg, 358, 748, 110, 46, 'Back', true)
  btn(gg, 12, 748, 336, 46, c.pts == 0 and 'Confirm Captain' or ('Spend ' .. c.pts .. ' points'), c.pts == 0, nil, { lit = c.pts == 0 })
end

local function tap_creator(x, y)
  local c = S.cap
  if in_rect(x, y, SEED_BTN[1], SEED_BTN[2], SEED_BTN[3], SEED_BTN[4]) then build(S.seed * 31 % 16777213 + 7); return end
  if tap_opts(x, y, c.look) then return end
  local x8, y8 = cell(8)
  if in_rect(x, y, x8, y8, CELL_W // 2, CELL_H) then
    S.rolls = S.rolls + 1
    local n = G.captain(S.seed, S.rolls); c.first, c.last = n.first, n.last; return
  end
  if in_rect(x, y, x8 + CELL_W // 2, y8, CELL_W // 2, CELL_H) then
    S.rolls = S.rolls + 1
    local n = G.captain(S.seed, S.rolls); c.first, c.last, c.look = n.first, n.last, n.look; return
  end
  local tabs = bg_tabs()
  for i = 1, 5 do if in_rect(x, y, tabs[i][1], TAB_Y, tabs[i][2], 34) then c.bg = i; return end end
  for i = 1, 6 do
    local col, row = (i - 1) % 3, (i - 1) // 3
    local sx, sy = 12 + col * 154, STAT_Y + row * 46
    if in_rect(x, y, sx + 4, sy + 22, 38, 20) and c.extra[i] > 0 then c.extra[i] = c.extra[i] - 1; c.pts = c.pts + 1; return end
    if in_rect(x, y, sx + 106, sy + 22, 38, 20) and c.pts > 0 then c.extra[i] = c.extra[i] + 1; c.pts = c.pts - 1; return end
  end
  if in_rect(x, y, 358, 748, 110, 46) then S.screen = 'home'; return end
  if in_rect(x, y, 12, 748, 336, 46) then
    if c.pts == 0 then S.screen = 'pick' else ok_modal('Spend all ' .. c.pts .. ' stat points first.') end
  end
end

------------------------------------------------------------------ crew pick

local CH, CG, CY0 = 104, 6, 96
local function card_xy(i) return 12 + ((i - 1) % 2) * 232, CY0 + ((i - 1) // 2) * (CH + CG) end

local function best_stats(st)
  local idx = { 1, 2, 3, 4, 5, 6 }
  table.sort(idx, function(a, b) if st[a] ~= st[b] then return st[a] > st[b] end return a < b end)
  return idx[1], idx[2]
end

local function draw_pick(gg)
  header(gg, 'Hire Up To Two', 'Six drifters at the cantina, ' .. #S.hired .. ' of 2 hired')
  for i, cd in ipairs(S.cands) do
    local x, y = card_xy(i)
    local hired = is_hired(i)
    gg:rect(x, y, 224, CH, { line_width = (i == S.sel) and 4 or 2 })
    A.bolts(gg, x, y, 224, CH, 4, 2)
    portrait(gg, x + 8, y + 8, 76, cd.look)
    txt(gg, x + 92, y + 4, kit.short(cd.first, 10), 'medium')
    txt(gg, x + 92, y + 27, D.ROLES[cd.role].name, 'small')
    local a, b = best_stats(cd.stats)
    txt(gg, x + 92, y + 45, D.STATS[a] .. ' ' .. cd.stats[a], 'small')
    txt(gg, x + 92, y + 63, D.STATS[b] .. ' ' .. cd.stats[b], 'small')
    if hired then txt(gg, x + 92, y + 81, 'HIRED', 'small'); gg:rect(x + 88, y + 79, 62, 22, { line_width = 2 }) else txt(gg, x + 92, y + 81, R.wage(cd) .. ' cr a week', 'small') end
  end
  local cd = S.cands[S.sel]
  local r = D.ROLES[cd.role]
  local og = D.ORIGINS[cd.origin]
  local py = CY0 + 3 * (CH + CG) + 2
  C.readout(gg, 12, py, W - 24, 722 - py)
  txt(gg, 24, py + 8, cd.first .. ' ' .. cd.last, 'medium')
  local wtxt = r.name .. ', ' .. R.wage(cd) .. ' cr a week'
  txt(gg, W - 24 - kit.width(kit.font('small'), wtxt), py + 12, wtxt, 'small')
  local sl = {}
  for i = 1, 6 do sl[#sl + 1] = ABBR[i] .. ' ' .. cd.stats[i] end
  txt(gg, 24, py + 36, table.concat(sl, '  '), 'small')
  local y = py + 60
  -- two pages: what they do, then their story; tap the box to turn
  local pg = S.pickpg or 1
  if pg == 1 then
    y = para(gg, 24, y, 'Skill, ' .. r.skill .. '. ' .. r.stext, W - 52, 2)
    y = para(gg, 24, y, 'Command, ' .. r.cmd .. '. ' .. r.ctext, W - 52, 2)
    y = para(gg, 24, y, 'Quirk, ' .. cd.quirk.name .. '. ' .. cd.quirk.text, W - 52, 2)
    para(gg, 24, y, 'Trait, ' .. og.trait .. '. ' .. og.ttext, W - 52, 2)
  else
    para(gg, 24, y, cd.story, W - 52, (690 - y) // 21)
  end
  local hint = pg == 1 and 'Tap for story' or 'Tap for skills'
  txt(gg, W - 26 - kit.width(kit.font('small'), hint), 694, hint, 'small')
  S.pickbox = py
  btn(gg, 12, 730, 200, 54, is_hired(S.sel) and 'Release' or ('Hire ' .. kit.short(cd.first, 8)), true)
  btn(gg, 222, 730, 136, 54, 'Next', true, nil, { lit = true })
  btn(gg, 368, 730, 100, 54, 'Back', true)
end

local function tap_pick(x, y)
  for i = 1, 6 do
    local cx, cy = card_xy(i)
    if in_rect(x, y, cx, cy, 224, CH) then if S.sel ~= i then S.pickpg = 1 end S.sel = i; return end
  end
  if S.pickbox and y > S.pickbox and y < 722 then S.pickpg = (S.pickpg or 1) == 1 and 2 or 1; return end
  if in_rect(x, y, 368, 730, 100, 54) then S.screen = 'creator'
  elseif in_rect(x, y, 12, 730, 200, 54) then
    if is_hired(S.sel) then
      for k, v in ipairs(S.hired) do if v == S.sel then table.remove(S.hired, k); break end end
    elseif #S.hired < 2 then S.hired[#S.hired + 1] = S.sel
    else ok_modal('Only two can join at the start. Release one first.') end
  elseif in_rect(x, y, 222, 730, 136, 54) then
    if #S.hired == 2 then S.screen = 'ship'
    else
      kit.show({ title = 'Set out short handed?', lines = { 'You may hire up to two now. Fewer hands means smaller wages until a cantina has someone worth signing.' },
        rows = { { { 'Go on', function() kit.close(); S.screen = 'ship' end }, { 'Stay', kit.close } } }, cancel = kit.close })
    end
  end
end

------------------------------------------------------------------ ship setup

-- a boxed tag after a good's name marks contraband; it shrinks to a boxed C where room is short
local function contra_tag(gg, x, y, room, f)
  local fn = kit.font(f or 'small')
  local s = 'Contraband'
  if kit.width(fn, s) + 10 > room then s = 'C' end
  local w = kit.width(fn, s) + 10
  gg:rect(x, y, w, kit.line_h(f or 'small') + 2, { line_width = 2 })
  gg:text(x + 5, y + 1, s, { font = fn })
  return w
end

local function cargo_text()
  local t = {}
  for g = 1, #D.GOODS do if (S.cargo[g] or 0) > 0 then t[#t + 1] = D.GOODS[g] .. ' ' .. S.cargo[g] .. (D.CONTRA[g] and ' (contraband)' or '') end end
  return #t > 0 and table.concat(t, ', ') or nil
end

local SHIP_Y, CARD_Y, CARD_H = 244, 354, 84

local function draw_ship(gg)
  local sh = S.ship
  header(gg, 'Your Ship', 'Step 3 of 3, hull no. ' .. sh.serial)
  A.space(gg, 12, 96, W - 24, 140, 20, S.seed)
  local have = R.have(S)
  if not A.SP.ship_big(gg, 90, 99, sh.shape, have, 5, 134, S.seed) then A.ship_fit(gg, 18, 102, W - 36, 128, sh.shape, have) end
  A.frame(gg, 12, 96, W - 24, 140)
  -- the hull, cycled with arrows
  btn(gg, 12, SHIP_Y, 44, 52, '<', S.ships ~= nil, 'medium')
  btn(gg, W - 56, SHIP_Y, 44, 52, '>', S.ships ~= nil, 'medium')
  gg:rect(60, SHIP_Y, W - 120, 52, { line_width = 2 })
  local f = kit.font('small')
  local t1 = 'The ' .. sh.name .. (sh.cls and (', ' .. sh.cls) or '')
  txt(gg, 60 + (W - 120 - kit.width(kit.font('medium'), t1)) // 2, SHIP_Y + 2, kit.short(t1, 24), 'medium')
  local t2 = 'Hull ' .. sh.hull .. '   Fuel ' .. R.fuel_max(S) .. '   Hold ' .. R.hold_cap(S)
  txt(gg, 60 + (W - 120 - kit.width(f, t2)) // 2, SHIP_Y + 29, t2, 'small')
  txt(gg, 12, SHIP_Y + 58, kit.short(sh.says or 'An old hull with a few good years left.', 46), 'small')
  gg:line(12, CARD_Y - 30, W - 12, CARD_Y - 30, { line_width = 1 })
  txt(gg, 12, CARD_Y - 26, 'Pick one starting module.', 'small')
  for i, st in ipairs(D.STARTERS) do
    local y = CARD_Y + (i - 1) * (CARD_H + 6)
    gg:rect(12, y, W - 24, CARD_H, { line_width = S.starter == i and 4 or 2 })
    A.bolts(gg, 12, y, W - 24, CARD_H, 5, 2)
    txt(gg, 24, y + 6, kit.short(st.name .. ', ' .. st.mod, 26), 'medium')
    txt(gg, 24, y + 36, 'Gives: ' .. st.gives, 'small')
    txt(gg, 24, y + 58, 'Lacks: ' .. st.lacks, 'small')
  end
  local names = {}
  names[1] = S.cap.first
  for _k, i in ipairs(S.hired) do names[#names + 1] = S.cands[i].first end
  C.readout(gg, 12, 632, W - 24, 88)
  para(gg, 26, 642, 'Five bays stay empty until a shipyard sells you more. Crew: ' .. table.concat(names, ', ') .. '.', W - 52, 3)
  btn(gg, 358, 730, 110, 54, 'Back', true)
  btn(gg, 12, 730, 336, 54, 'Launch', true, nil, { lit = true })
end

local function tap_ship(x, y)
  if S.ships and y >= SHIP_Y and y < SHIP_Y + 52 then
    local n = #S.ships
    local i = S.shipi or 1
    if x < W // 2 then i = (i - 2) % n + 1 else i = i % n + 1 end
    S.shipi, S.ship = i, S.ships[i]
    return
  end
  for i = 1, 3 do if in_rect(x, y, 12, CARD_Y + (i - 1) * (CARD_H + 6), W - 24, CARD_H) then S.starter = i; S.mods = nil; return end end
  if in_rect(x, y, 358, 730, 110, 54) then S.screen = 'pick'
  elseif in_rect(x, y, 12, 730, 336, 54) then
    R.start(S)
    S.started = true
    S.note = 'You cleared the docks with ' .. S.cr .. ' credits and an empty hold. Wages come due every seventh day.'
    S.visited = { [S.loc] = true }
    S.trips = 0
    show_story('launch', 0, 0, 0, 'port')
  end
end

------------------------------------------------------------------ port

local function rtxt(gg, xr, y, s, f)
  gg:text(xr - kit.width(kit.font(f or 'small'), s), y, s, { font = kit.font(f or 'small') })
end

-- a spend that would leave an empty hold and no fuel money asks first
local function guard(n, fn)
  if R.strands(S, n) then
    kit.show({ title = 'Strand the ship?', lines = { 'That leaves ' .. (S.cr - n) .. ' credits. With the hold empty, the cheapest jump out needs ' .. R.fuel_short(S) .. ' in fuel.' },
      rows = { { { 'Spend anyway', function() kit.close(); fn() end } }, { { 'Cancel', kit.close } } }, cancel = kit.close })
  else fn() end
end

-- after money changes hands in port: an empty hold and no fuel money calls the tanker, or ends the run
local function after_spend()
  if not S.over and R.check_end(S) then show_story('epilogue', 0, 0, 0, 'ledger') end
end

local function note_due()
  local t = R.next_inst(S)
  if not t then return 0, nil end
  return math.max(0, t.paid - (S.paid or 0)), t
end

local function note_lines()
  local L = { 'The Ariati note on the ' .. S.ship.name .. ': ' .. (S.debt or 0) .. ' owed, ' .. (S.paid or 0) .. ' paid.' }
  local due, t = note_due()
  if (S.debt or 0) <= 0 then L[#L + 1] = 'Paid in full. The ship is yours.'
  elseif t then L[#L + 1] = 'Next installment: ' .. due .. ' more by the end of day ' .. t.day .. '. Miss two and they take the ship.'
  else L[#L + 1] = 'The rest is due by the end of day ' .. R.DAYS .. '.' end
  local st = {}
  for f = 1, 3 do st[#st + 1] = R.FAC[f]:gsub('^the ', ''):gsub('^%l', string.upper) .. ' ' .. R.rep_word(R.rep(S, f)) end
  L[#L + 1] = 'Standing: ' .. table.concat(st, ', ') .. '.'
  if not R.can_pay_here(S) then L[#L + 1] = 'Payments are taken at any hub, or at an Ariati port.' end
  return L
end

local function note_modal()
  local here = R.can_pay_here(S) and (S.debt or 0) > 0
  local function pay(n) return function()
    kit.close()
    n = math.min(n, S.cr, S.debt or 0)
    if n <= 0 then return end
    guard(n, function() local d = R.pay_note(S, n); S.note = d > 0 and ('Paid ' .. d .. ' on the note. ' .. S.debt .. ' left.') or nil; after_spend() end)
  end end
  local rows = {}
  if here then
    local due = note_due()
    rows[#rows + 1] = { { 'Pay 100', pay(100) }, { 'Pay 500', pay(500) } }
    if due > 0 then rows[#rows + 1] = { { 'Pay the ' .. due .. ' due', pay(due) } } end
    rows[#rows + 1] = { { 'Pay all you can', pay(math.min(S.cr, S.debt)) } }
  end
  rows[#rows + 1] = { { 'Close', kit.close } }
  kit.show({ title = 'The Ariati note', lines = note_lines(), rows = rows, cancel = kit.close })
end

local function menu_modal()
  kit.show({ title = 'Menu', rows = { { { 'The Ariati note', function() kit.close(); note_modal() end } }, { { 'Quit to title', function() kit.close(); S.screen = 'home' end } }, { { 'Close', kit.close } } }, cancel = kit.close })
end

local function next_wage_day() return ((S.day - 1) // 7 + 1) * 7 + 1 end

local function draw_port(gg)
  local p = S.map.sys[S.loc]
  local sh = SH()
  header(gg, nil, nil)
  A.port(gg, 12, 76, W - 24, 164, p.kind, S.seed % 9973 + S.loc * 13, S.ship.shape, R.have(S), A.place_name(p))
  C.window(gg, sh, 12, 76, W - 24, 164)
  gg:rect(12, 76, W - 24, 164, { line_width = 3 })
  C.readout(gg, 12, 246, W - 24, 300)
  txt(gg, 26, 254, p.name, 'medium')
  txt(gg, 26, 284, D.KIND_NAME[p.kind] .. ', ' .. D.FACTIONS[p.faction], 'small')
  gg:line(26, 312, W - 26, 312, { line_width = 1 })
  R.note_prices(S)
  local y = para(gg, 26, 320, '> Carrying: ' .. (cargo_text() or 'nothing') .. '.', W - 52, 2)
  y = para(gg, 26, y + 2, '> Locals make ' .. D.GOODS[p.makes]:lower() .. ' and pay well for ' .. D.GOODS[p.needs]:lower() .. '.', W - 52, 2)
  y = para(gg, 26, y + 2, '> Day ' .. S.day .. ' of ' .. R.DAYS .. '. Wages ' .. R.weekly(S) .. ' due day ' .. next_wage_day() .. '.', W - 52, 2)
  -- the note, with a pay button where it can be paid
  local due, t = note_due()
  local paynow = R.can_pay_here(S) and (S.debt or 0) > 0
  local nl
  if (S.debt or 0) <= 0 then nl = '> The Ariati note is paid. The ship is yours.'
  elseif t and due > 0 then nl = '> Ariati note: ' .. due .. ' more by day ' .. t.day .. '.'
  elseif t then nl = '> Ariati note: paid ahead, ' .. S.debt .. ' left.'
  else nl = '> Ariati note: ' .. S.debt .. ' owed by day ' .. R.DAYS .. '.' end
  if not paynow and (S.debt or 0) > 0 then nl = nl .. ' Pay at a hub or an Ariati port.' end
  y = para(gg, 26, y + 4, nl, W - 52, 3)
  local ry = y + 4
  local rl = R.rel_line(S)
  if rl then ry = para(gg, 26, ry, '> ' .. rl, W - 52, 2) end
  if S.note then para(gg, 26, ry, '> ' .. S.note, W - 52, math.max(1, (538 - ry) // 21))
  elseif (S.trips or 0) < 2 then
    para(gg, 26, ry, '> Tip: buy what a port makes and sell it where it is wanted; the market marks both. Tap a reading at the top for details.', W - 52, math.max(1, (538 - ry) // 21))
  end
  local noC = p.kind == 'rock'
  local L = C.PORT[sh]
  C.port_decor(gg, sh, S)
  btn(gg, L.market[1], L.market[2], L.market[3], L.market[4], 'Market', true, nil, { hatch = true })
  btn(gg, L.dock[1], L.dock[2], L.dock[3], L.dock[4], 'Dock', true)
  btn(gg, L.fly[1], L.fly[2], L.fly[3], L.fly[4], 'Fly', true, nil, { lit = true, big = true })
  btn(gg, L.cantina[1], L.cantina[2], L.cantina[3], L.cantina[4], 'Cantina', not noC)
  btn(gg, L.crew[1], L.crew[2], L.crew[3], L.crew[4], 'Crew', true)
  btn(gg, L.ship[1], L.ship[2], L.ship[3], L.ship[4], 'Ship', true)
  btn(gg, L.menu[1], L.menu[2], L.menu[3], L.menu[4], 'Menu', true)
  -- the note key: pays where the Ariati take payments, and shows the note elsewhere
  btn(gg, L.pay[1], L.pay[2], L.pay[3], L.pay[4], paynow and 'Pay note' or 'Note', true, nil, { lit = paynow and due > 0 })
end

local function tap_port(x, y)
  local L = C.PORT[SH()]
  if C.hit(x, y, L.menu) then menu_modal(); return end
  if C.hit(x, y, L.pay) then note_modal(); return end
  if C.hit(x, y, L.market) then S.screen = 'market'; S.note = nil; S.gsel = 1
  elseif C.hit(x, y, L.dock) then S.screen = 'dock'; S.note = nil
  elseif C.hit(x, y, L.fly) then S.screen = 'fly'; S.dest = nil; S.note = nil
  elseif C.hit(x, y, L.cantina) then
    if S.map.sys[S.loc].kind == 'rock' then ok_modal('A rock and dock has no cantina. Try a hub or a town.')
    else S.screen = 'cantina'; S.note = nil; S.csel = 1 end
  elseif C.hit(x, y, L.crew) then S.screen = 'crew'; S.note = nil; S.csel = 1
  elseif C.hit(x, y, L.ship) then S.screen = 'status'; S.note = nil; S.ysel = S.ysel or 1 end
end

------------------------------------------------------------------ market

local MY0 = 128
local function mrh(n) return n <= 8 and 44 or 30 end

local function draw_market(gg)
  local p = S.map.sys[S.loc]
  local sh = SH()
  local L = C.MKT[sh]
  header(gg, 'Market', p.name .. ', hold ' .. R.hold_used(S) .. ' of ' .. R.hold_cap(S))
  local rows = R.rows(S)
  local n = #rows
  if S.gsel > n then S.gsel = 1 end
  local rh = mrh(n)
  local narrow = L.lw < 400
  local f = (n <= 8 and not narrow) and 'medium' or 'small'
  local ty = (rh - kit.line_h(f)) // 2 - 1
  local lx, lw = L.lx, L.lw
  local cb, cs, ch = lx + lw - 124, lx + lw - 62, lx + lw - 10
  -- where the tags are cut to a boxed C, the column heading explains it
  local anyc = false
  for _i, row in ipairs(rows) do if D.CONTRA[row.g] then anyc = true end end
  if anyc and narrow then
    local w = contra_tag(gg, lx + 32, 96, 0, 'small')
    txt(gg, lx + 36 + w, 98, 'contraband', 'small')
  else
    -- the key for the arrows, where there is room before the price columns
    local kx = lx + 8
    local need = 16 + kit.width(kit.font('small'), 'made here') + 24 + kit.width(kit.font('small'), 'wanted')
    if kx + need < cb - 50 then
      gg:polygon({ kx, 101, kx + 12, 101, kx + 6, 113 }, { fill = true }); txt(gg, kx + 16, 98, 'made here', 'small')
      local k2 = kx + 16 + kit.width(kit.font('small'), 'made here') + 12
      gg:polygon({ k2, 113, k2 + 12, 113, k2 + 6, 101 }, { fill = true }); txt(gg, k2 + 16, 98, 'wanted', 'small')
    else txt(gg, lx + 32, 98, 'Good', 'small') end
  end
  rtxt(gg, cb, 98, 'Buy', 'small'); rtxt(gg, cs, 98, 'Sell', 'small'); rtxt(gg, ch, 98, 'Held', 'small')
  for i, row in ipairs(rows) do
    local g = row.g
    local y = MY0 + (i - 1) * rh
    gg:rect(lx, y, lw, rh - 2, { line_width = i == S.gsel and 4 or 1 })
    local tr = row.stocked and R.trend(S, g) or 0
    local my = y + rh // 2
    if tr < 0 then gg:polygon({ lx + 8, my - 7, lx + 22, my - 7, lx + 15, my + 7 }, { fill = true })
    elseif tr > 0 then gg:polygon({ lx + 8, my + 7, lx + 22, my + 7, lx + 15, my - 7 }, { fill = true }) end
    local gname = (narrow and g == 11) and 'Whiskey' or D.GOODS[g]
    txt(gg, lx + 32, y + ty, gname, f)
    if D.CONTRA[g] then
      local nx = lx + 40 + (narrow and kit.width(kit.font(f), gname) or kit.width(kit.font(f), 'Whiskey crates'))
      contra_tag(gg, nx, y + (rh - kit.line_h('small')) // 2 - 2, cb - 46 - nx, 'small')
    end
    rtxt(gg, cb, y + ty, row.stocked and tostring(R.buy_price(S, g)) or '-', f)
    rtxt(gg, cs, y + ty, tostring(R.sell_price(S, g)), f)
    rtxt(gg, ch - 4, y + ty, tostring(S.cargo[g] or 0), f)
  end
  local row = rows[S.gsel]
  local g = row.g
  local tr = row.stocked and R.trend(S, g) or 0
  local tline = not row.stocked and 'Not stocked, salvage rate.' or (tr < 0 and 'Cheap here, made locally.' or (tr > 0 and 'Wanted here, sells high.' or 'An ordinary price.'))
  if D.CONTRA[g] then
    tline = 'Contraband, Marshals seize it.'
  elseif R.depth(g) > 1 and tr ~= 0 then
    tline = tr < 0 and 'Made here, but supply is thin.' or 'Wanted, but few can afford it.'
  elseif R.depth(g) > 1 then tline = 'A luxury: each crate moves the price.'
  end
  C.readout(gg, 12, 478, W - 24, 82)
  R.note_prices(S)
  local bi, bp, bd = R.best_seen(S, g)
  local seen = bi and ('Best seen: ' .. kit.short(S.map.sys[bi].name, 14) .. ' pays ' .. bp .. ', day ' .. bd .. '.') or 'Not seen it sell anywhere else yet.'
  para(gg, 26, 486, '> Usual ' .. D.BASE[g] .. '. ' .. tline, W - 52, 1)
  txt(gg, 26, 507, '> ' .. (S.note or seen), 'small')
  if S.note then txt(gg, 26, 528, '> ' .. seen, 'small') end
  local pr = R.buy_price(S, g)
  local canbuy = row.stocked and R.hold_used(S) < R.hold_cap(S) and S.cr >= pr
  local canself = (S.cargo[g] or 0) > 0
  if L.panel then
    -- the side-key ships use the free band for the prices seen elsewhere
    local px, py, pw, ph = L.panel[1], L.panel[2], L.panel[3], L.panel[4]
    gg:rect(px, py, pw, ph, { line_width = 2 }); A.bolts(gg, px, py, pw, ph, 7, 2)
    C.scope(gg, px + pw - 58, py + ph // 2, 42, S.seed, S.loc)
    txt(gg, px + 14, py + 8, 'Seen paying for ' .. D.GOODS[g]:lower(), 'small')
    gg:line(px + 14, py + 32, px + pw - 116, py + 32, { line_width = 1 })
    local seen = {}
    for i, t in pairs(S.px or {}) do if i ~= S.loc and t[g] then seen[#seen + 1] = { i, t[g], t.d } end end
    table.sort(seen, function(a, b) return a[2] > b[2] end)
    if #seen == 0 then para(gg, px + 14, py + 40, 'No other port yet. Visit more ports and their prices are noted here.', pw - 140, 3) end
    for k = 1, math.min(3, #seen) do
      local e = seen[k]
      local yy = py + 38 + (k - 1) * 26
      txt(gg, px + 14, yy, kit.short(S.map.sys[e[1]].name, 14), 'small')
      local v = e[2] .. ', day ' .. e[3]
      txt(gg, px + pw - 116 - kit.width(kit.font('small'), v), yy, v, 'small')
    end
  end
  for k, lab in ipairs({ 'Buy 1', 'Buy 5', 'Buy max' }) do local r = L.buy[k]; btn(gg, r[1], r[2], r[3], r[4], lab, canbuy) end
  for k, lab in ipairs({ 'Sell 1', 'Sell 5', 'Sell all' }) do local r = L.sell[k]; btn(gg, r[1], r[2], r[3], r[4], lab, canself) end
  btn(gg, L.back[1], L.back[2], L.back[3], L.back[4], 'Back', true)
  local hl = 'Haggle'
  if R.can_haggle(S) then hl = 'Haggle, ' .. R.haggle_check(S).faces .. ' in 6' else hl = 'Haggled this visit' end
  btn(gg, L.hag[1], L.hag[2], L.hag[3], L.hag[4], hl, R.can_haggle(S), nil, { lit = R.can_haggle(S) })
end

local function tap_market(x, y)
  local L = C.MKT[SH()]
  local rows = R.rows(S)
  local rh = mrh(#rows)
  for i = 1, #rows do
    if in_rect(x, y, L.lx, MY0 + (i - 1) * rh, L.lw, rh - 2) then S.gsel = i; S.note = nil; return end
  end
  if S.gsel > #rows then S.gsel = 1 end
  local g = rows[S.gsel].g
  local amt = { 1, 5, 999 }
  for k = 1, 3 do
    if C.hit(x, y, L.buy[k]) then local _n, m = R.buy(S, g, amt[k]); S.note = m; return end
    if C.hit(x, y, L.sell[k]) then
      local n, m = R.sell(S, g, amt[k]); S.note = m
      if n > 0 then S.sold_total = (S.sold_total or 0) + n end
      after_spend()
      return
    end
  end
  if C.hit(x, y, L.back) then S.screen = 'port'; S.note = nil
  elseif C.hit(x, y, L.hag) and R.can_haggle(S) then
    local hc = R.haggle_check(S)
    kit.show({ title = 'Haggle?', lines = { hc.who .. ' rolls Charm, ' .. hc.faces .. ' in 6.', 'Win: buying and selling here are 8 percent better for this visit. Lose: 5 percent worse. One try per visit.' },
      rows = { { { 'Haggle', function()
        kit.close()
        local ck = R.haggle(S)
        kit.show({ title = ck.ok and 'They give ground' or 'They dig in',
          lines = { R.roll_text(ck), ck.ok and 'Prices here are 8 percent better for this visit.' or 'Prices here are 5 percent worse for this visit.' },
          rows = { { { 'OK', kit.close } } }, cancel = kit.close })
      end } }, { { 'Not now', kit.close } } }, cancel = kit.close })
  elseif C.hit(x, y, L.hag) then ok_modal('One haggle per visit. Prices reset when you leave.')
  end
end

------------------------------------------------------------------ dock

local function gauge(gg, y, label, v, mx)
  txt(gg, 12, y, label .. ' ' .. v .. ' of ' .. mx, 'small')
  gg:rect(12, y + 24, W - 24, 26, { line_width = 2 })
  local w = math.floor((W - 32) * v / math.max(1, mx))
  if w > 0 then gg:rect(16, y + 28, w, 18, { fill = true }) end
end

local function draw_dock(gg)
  local p = S.map.sys[S.loc]
  header(gg, 'Dock', p.name .. ', credits ' .. S.cr)
  local sh = SH()
  local L = C.DOCK[sh]
  local BR = C.bar(sh, 'single')
  gauge(gg, 100, 'Fuel', S.fuel, R.fuel_max(S))
  gauge(gg, 170, 'Hull', S.hull, R.hull_max(S))
  txt(gg, 12, 250, 'Fuel ' .. R.fuel_price(S) .. ' credits a unit, repairs ' .. R.repair_price(S) .. ' a point.', 'small')
  local fneed, hneed = R.fuel_max(S) - S.fuel, R.hull_max(S) - S.hull
  local fok, hok = fneed > 0 and S.cr >= R.fuel_price(S), hneed > 0 and S.cr >= R.repair_price(S)
  local fwhy = fneed <= 0 and 'Tank full' or 'No credits'
  local hwhy = hneed <= 0 and 'Hull sound' or 'No credits'
  btn(gg, L.f10[1], L.f10[2], L.f10[3], L.f10[4], fok and 'Fuel +10' or fwhy, fok)
  btn(gg, L.fill[1], L.fill[2], L.fill[3], L.fill[4], fok and 'Fill tank' or fwhy, fok)
  btn(gg, L.r1[1], L.r1[2], L.r1[3], L.r1[4], hok and 'Repair 1' or hwhy, hok)
  btn(gg, L.rall[1], L.rall[2], L.rall[3], L.rall[4], hok and 'Repair all' or hwhy, hok)
  C.readout(gg, 12, 446, W - 24, 80)
  txt(gg, 26, 454, '> Fill tank ' .. fneed * R.fuel_price(S) .. ', repair all ' .. hneed * R.repair_price(S) .. ' credits.', 'small')
  para(gg, 26, 478, '> ' .. (S.note or ('Rest a day: all rested, the hurt mend. Wages due day ' .. next_wage_day() .. '.')), W - 52, 2)
  C.dock_decor(gg, sh, S)
  if sh ~= 1 then
    -- the dock panel lists the lanes out and what each costs in fuel
    local px = sh % 2 == 0 and 210 or 26
    txt(gg, px, 548, 'Lanes from here, fuel', 'small')
    local ly = 576
    for _k, b in ipairs(R.neighbours(S)) do
      if ly > 690 then break end
      local e = R.edge(S, S.loc, b)
      local c = R.fuel_cost(S, e)
      local nm = S.map.sys[b].name
      while #nm > 3 and kit.width(kit.font('small'), nm) > 178 do nm = kit.drop_last(nm) end
      txt(gg, px, ly, nm, 'small')
      local v = c .. (S.fuel >= c and '' or ', short')
      txt(gg, px + 236 - kit.width(kit.font('small'), v), ly, v, 'small')
      ly = ly + 24
    end
  end
  local PB = C.bar(sh, 'pair')
  btn(gg, PB.main[1], PB.main[2], PB.main[3], PB.main[4], 'Rest a day', true)
  btn(gg, PB.back[1], PB.back[2], PB.back[3], PB.back[4], 'Back', true)
end

local function tap_dock(x, y)
  local msg = nil
  local sh = SH()
  local L = C.DOCK[sh]
  if C.hit(x, y, L.f10) then local n = R.refuel(S, 10); msg = n > 0 and ('Took on ' .. n .. ' fuel.') or nil
  elseif C.hit(x, y, L.fill) then local n = R.refuel(S, 999); msg = n > 0 and ('Topped up with ' .. n .. ' fuel.') or nil
  elseif C.hit(x, y, L.r1) then local n = R.repair(S, 1); msg = n > 0 and 'Patched one point of hull.' or nil
  elseif C.hit(x, y, L.rall) then local n = R.repair(S, 999); msg = n > 0 and ('Repaired ' .. n .. ' points of hull.') or nil
  elseif C.hit(x, y, C.bar(sh, 'pair').back) then S.screen = 'port'; S.note = nil; return
  elseif C.hit(x, y, C.bar(sh, 'pair').main) then
    local L = R.rest(S, 1)
    msg = 'A quiet day at the dock. Everyone sleeps, and the tired ones wake up rested.' .. (#L > 0 and (' ' .. table.concat(L, ' ')) or '')
    if S.over or R.check_end(S) then show_story('epilogue', 0, 0, 0, 'ledger'); return end
  end
  if msg then S.note = msg end
end

------------------------------------------------------------------ fly

local MAPX, MAPY = 22, 96

local function fly_info()
  local d = S.dest
  if not d then return nil end
  local e = R.edge(S, S.loc, d)
  return e, d
end

local LANE = { patrol = 'Patrolled lane', plain = 'Plain lane', raider = 'Raider lane' }

local function draw_fly(gg)
  local p = S.map.sys[S.loc]
  header(gg, 'Fly', 'From ' .. p.name .. ', fuel ' .. S.fuel .. ' of ' .. R.fuel_max(S))
  A.map(gg, MAPX, MAPY, S.map, { font = kit.font('small'), loc = S.loc, sel = S.dest, rumor = S.rum, pay = (S.debt or 0) > 0, visited = S.visited })
  local e, d = fly_info()
  C.readout(gg, 12, 478, W - 24, 240)
  local y = 490
  local BR = C.bar(SH(), 'pair')
  if d and R.rumored(S, d) then
    local q = S.map.sys[d]
    txt(gg, 26, y, q.name .. ', rumored', 'medium')
    local ck = R.check(S, 2, 8 - R.scan_bonus(S), { 'Book Smart', 'Night Owl' })
    y = para(gg, 26, y + 30, '> Talk in a cantina put ' .. D.KIND_A[q.kind] .. ' here. A scan from the bridge might find it: ' .. ck.who .. ', Wits against ' .. ck.diff .. ', ' .. ck.faces .. ' in 6. One sweep a day.', W - 52, 4)
    if S.fnote then para(gg, 26, y + 4, '> ' .. S.fnote, W - 52, 4) end
    local can = not (S.scan and S.scan[d] == S.day)
    btn(gg, BR.back[1], BR.back[2], BR.back[3], BR.back[4], 'Back', true)
    btn(gg, BR.main[1], BR.main[2], BR.main[3], BR.main[4], 'Scan, ' .. ck.faces .. ' in 6', can, nil, { lit = can })
    return
  end
  if S.fnote and d then y = para(gg, 26, y, '> ' .. S.fnote, W - 52, 3) + 4 end
  if d then
    local q = S.map.sys[d]
    txt(gg, 26, y, q.name .. ', ' .. D.KIND_NAME[q.kind], 'medium')
    y = y + 30
    if e then
      local cost = R.fuel_cost(S, e)
      y = para(gg, 26, y, '> ' .. LANE[e.type] .. ', ' .. e.jumps .. (e.jumps == 1 and ' jump' or ' jumps') .. ', ' .. e.jumps .. (e.jumps == 1 and ' day' or ' days') .. '. Fuel ' .. cost .. '. Risk ' .. e.risk .. ' of 5.' .. (e.storm and ' Ring storm on this lane.' or ''), W - 52, 3)
      if S.fuel < cost then
        if R.can_burn(S, e) then y = para(gg, 26, y + 2, '> Short ' .. (cost - S.fuel) .. ' fuel. The Stovepipe Drive can Burn to cover it, once a week, for 1 hull.', W - 52, 2)
        else txt(gg, 26, y + 2, '> Not enough fuel for this lane.', 'small'); y = y + 24 end
      end
    elseif d == S.loc then
      txt(gg, 26, y, '> You are here.', 'small'); y = y + 24
    else
      txt(gg, 26, y, '> No direct lane from here.', 'small'); y = y + 24
    end
    if q.makes then
      y = para(gg, 26, y + 4, '> Makes ' .. D.GOODS[q.makes]:lower() .. ', wants ' .. D.GOODS[q.needs]:lower() .. '.', W - 52, 2)
      local t = S.px and S.px[d]
      local sl
      if d == S.loc then sl = nil
      elseif t then
        local parts = {}
        for g = 1, #D.GOODS do
          if (S.cargo[g] or 0) > 0 and #parts < 3 then parts[#parts + 1] = t[g] .. ' for ' .. D.GOODS[g]:lower() end
        end
        if #parts == 0 then parts[1] = t[q.needs] .. ' for ' .. D.GOODS[q.needs]:lower() end
        sl = '> Seen day ' .. t.d .. ': pays ' .. table.concat(parts, ', ') .. '.'
      else sl = '> Prices here not seen yet.' end
      if sl then y = para(gg, 26, y + 2, sl, W - 52, 3) end
    end
    if (q.kind == 'hub' or q.faction == 1) and (S.debt or 0) > 0 then
      local dy = y + 4
      A.paymark(gg, 32, dy + 11)
      txt(gg, 44, dy, 'Takes Ariati note payments.', 'small')
    end
  else
    y = para(gg, 26, y, '> Tap a port to plan a trip. Heavy lane patrolled, thin lane plain, dashed lane raiders, ring a storm. A dot marks a port you have visited.', W - 52, 4)
    if (S.debt or 0) > 0 then
      A.paymark(gg, 32, y + 15)
      txt(gg, 44, y + 4, 'Takes Ariati note payments.', 'small')
    end
  end
  local e2 = select(1, fly_info())
  local can = e2 ~= nil and S.fuel >= R.fuel_cost(S, e2)
  local burn = e2 ~= nil and not can and R.can_burn(S, e2)
  btn(gg, BR.back[1], BR.back[2], BR.back[3], BR.back[4], 'Back', true)
  btn(gg, BR.main[1], BR.main[2], BR.main[3], BR.main[4], burn and 'Burn, hull -1' or (e2 and ('Fly, ' .. R.fuel_cost(S, e2) .. ' fuel') or 'Fly'), can or burn, nil, { lit = can or burn })
end

local function finish_trip()
  S.ev = nil
  S.fl = nil
  R.arrive(S)
  local ml = R.mend(S, true)
  if #ml > 0 then S.note = (S.note and (S.note .. ' ') or '') .. table.concat(ml, ' ') end
  S.visited = S.visited or {}
  local first = not S.visited[S.loc]
  S.visited[S.loc] = true
  if S.over or R.check_end(S) then
    show_story('epilogue', 0, 0, 0, 'ledger')
    return
  end
  local nxt = R.ep_queue(S) and 'episode' or 'port'
  if R.act(S) > (S.actseen or 1) then
    S.actseen = R.act(S)
    show_story('act', S.actseen, 0, 0, nxt)
  elseif first then
    show_story('place', S.loc, 0, 0, nxt)
  else
    S.screen = nxt
  end
end

local function tap_fly(x, y)
  local BR = C.bar(SH(), 'pair')
  if C.hit(x, y, BR.back) then S.screen = 'port'; S.dest = nil; S.fnote = nil; return end
  if C.hit(x, y, BR.main) and S.dest and R.rumored(S, S.dest) then
    local ok, msg = R.scan_rumor(S, S.dest)
    if not ok then ok_modal(msg) else S.fnote = msg end
    return
  end
  if C.hit(x, y, BR.main) then
    S.fnote = nil
    local e = select(1, fly_info())
    if not e then return end
    local from, dep = S.loc, S.day
    local gone = R.walkout(S)
    if gone then show_story('walkout', gone, 0, 0, 'port'); S.dest = nil; return end
    local res, why = R.travel(S, S.dest, S.fuel < R.fuel_cost(S, e) and R.can_burn(S, e))
    if not res then ok_modal(why); return end
    local nm = S.map.sys[S.loc].name
    local parts = { 'Landed at ' .. nm .. ' on day ' .. S.day .. '.' }
    for _k, l in ipairs(res.lines) do parts[#parts + 1] = l end
    local st = R.settle(S)
    if st then parts[#parts + 1] = st end
    S.note = table.concat(parts, ' ')
    S.hag = nil
    S.fl = { from = from, to = S.loc, dep = dep, jumps = e.jumps, pos = 0, ev = res.ev, lane = e.type, risk = e.risk, cost = res.cost }
    S.dest = nil
    S.screen = 'flight'
    S.trips = (S.trips or 0) + 1
    if S.trips == 1 or G.stream(S.seed, 8100 + dep).int(100) < 45 then
      show_story('depart', from, S.loc, dep, 'flight', { jumps = e.jumps, lane = e.lane or e.type })
    end
    return
  end
  if x >= MAPX and x < MAPX + 436 and y >= MAPY and y < MAPY + 380 then
    local best, bd = nil, 38 * 38
    for i, p in ipairs(S.map.sys) do
      if S.map.known[i] or R.rumored(S, i) then
        local px, py = A.map_pt(S.map, i, MAPX, MAPY)
        local dx, dy = px - x, py - y
        local d2 = dx * dx + dy * dy
        if d2 < bd then bd, best = d2, i end
      end
    end
    if best ~= S.dest then S.fnote = nil end
    S.dest = best
  end
end

------------------------------------------------------------------ flight

local TRK_X0, TRK_X1, TRK_Y = 60, 420, 220

local function draw_flight(gg)
  local f = S.fl
  local a, b = S.map.sys[f.from], S.map.sys[f.to]
  header(gg, nil, nil)
  A.space(gg, 12, 76, W - 24, 200, 24, S.seed + f.dep)
  A.wring(gg, TRK_X0, TRK_Y, 14, 3); A.wring(gg, TRK_X1, TRK_Y, 14, 3)
  gg:circle(TRK_X0, TRK_Y, 4, { fill = true, color = 0 }); gg:circle(TRK_X1, TRK_Y, 4, { fill = true, color = 0 })
  local n = 24
  for k = 0, n - 1 do
    local x0 = TRK_X0 + 18 + (TRK_X1 - TRK_X0 - 36) * k // n
    A.wq(gg, x0, TRK_Y, x0 + 6, TRK_Y, 2)
  end
  local ext = A.SP.ext[S.ship.shape]
  if not A.SP.ship_small(gg, 17 + ext[1] + (W - 34 - ext[2] - 2) * f.pos // 100, 81, S.ship.shape, R.have(S)) then
    A.ship_fit(gg, 0, 84, 190, TRK_Y - 24 - 84, S.ship.shape, R.have(S), 18 + (W - 36 - 190) * f.pos // 100)
  end
  A.frame(gg, 12, 76, W - 24, 200)
  local function label(cx, nm)
    nm = kit.short(nm, 18)
    local tw = kit.width(kit.font('small'), nm)
    local lx = math.max(12, math.min(W - 12 - tw, cx - tw // 2))
    gg:text(lx, 282, nm, { font = kit.font('small') })
  end
  label(TRK_X0, a.name)
  label(TRK_X1, b.name)
  -- progress bar with a tick for each day and a marker where an event can strike
  local bx, by, bw, bh = 24, 316, W - 48, 34
  gg:rect(bx, by, bw, bh, { line_width = 3 })
  if f.pos > 0 then gg:rect(bx + 4, by + 4, (bw - 8) * f.pos // 100, bh - 8, { fill = true }) end
  for k = 1, f.jumps - 1 do
    local tx = bx + bw * k // f.jumps
    gg:line(tx, by + bh, tx, by + bh + 8, { line_width = 2 })
  end
  txt(gg, bx, by + bh + 10, 'Day ' .. f.dep, 'small')
  local dl = 'Day ' .. (f.dep + f.jumps)
  txt(gg, bx + bw - kit.width(kit.font('small'), dl), by + bh + 10, dl, 'small')
  local pct = f.pos .. ' percent of the way'
  txt(gg, W // 2 - kit.width(kit.font('small'), pct) // 2, by + bh + 10, pct, 'small')
  C.readout(gg, 12, 392, W - 24, 330)
  txt(gg, 26, 400, 'To ' .. b.name, 'medium')
  txt(gg, 26, 428, (LANE[f.lane] or 'Lane') .. ', ' .. f.jumps .. (f.jumps == 1 and ' day' or ' days') .. ', risk ' .. (f.risk or 0) .. ' of 5', 'small')
  gg:line(26, 454, W - 26, 454, { line_width = 1 })
  local y = 462
  if f.pos == 0 then
    y = para(gg, 26, y, '> Cleared the dock at ' .. a.name .. '. The lane to ' .. b.name .. ' takes ' .. f.jumps .. (f.jumps == 1 and ' day' or ' days') .. ' and burned ' .. f.cost .. ' fuel.', W - 52, 4)
    if f.ev then para(gg, 26, y + 6, '> Something is out there on this lane.', W - 52, 1) end
  elseif f.pos < 100 then
    para(gg, 26, y, '> Back on course after the trouble. The rest of the lane is clear.', W - 52, 3)
  else
    y = para(gg, 26, y, '> Touchdown at ' .. b.name .. ' on day ' .. S.day .. '.', W - 52, 2)
    if S.note and S.note ~= '' then para(gg, 26, y + 6, '> ' .. S.note, W - 52, 8) end
  end
  local BR = C.bar(SH(), 'single').main
  btn(gg, BR[1], BR[2], BR[3], BR[4], f.pos == 100 and 'Dock' or (f.pos == 0 and f.ev and 'Fly on, into the unknown' or 'Fly on'), true, nil, { lit = true })
end

local function tap_flight(x, y)
  if not C.hit(x, y, C.bar(SH(), 'single').main) then return end
  local f = S.fl
  if f.pos == 100 then finish_trip(); return end
  local was0 = f.pos == 0
  if f.pos == 0 and f.ev then
    f.pos = 50
    S.ev = { ev = f.ev, stage = 'choose' }
    f.ev = nil
    S.screen = 'event'
  else
    f.pos = 100
  end
  if was0 and (S.trips == 1 and f.dep == S.fl.dep or G.stream(S.seed, 8200 + f.dep).int(100) < 60) then
    local a, b = ST.pair(S, f.dep)
    show_story('vignette', a, b, f.dep, S.screen)
  end
end

------------------------------------------------------------------ events

local function draw_faces(gg, x, y, n)
  for k = 1, 6 do
    gg:rect(x + (k - 1) * 22, y, 18, 18, { line_width = 2 })
    if k <= n then gg:rect(x + (k - 1) * 22 + 3, y + 3, 12, 12, { fill = true }) end
  end
end

local EV_Y0 = 354
local function draw_event(gg)
  local es = S.ev
  local ev = es.ev
  local title, text = R.event_text(S, ev)
  local sub = S.fl and (S.map.sys[S.fl.from].name .. ' to ' .. S.map.sys[S.fl.to].name .. ', day ' .. S.day) or ('Day ' .. S.day)
  header(gg, nil, nil)
  A.event_icon(gg, 12, 76, W - 24, 130, ev.kind, S.ship.shape, R.have(S), S.seed + S.day)
  local function head(h)
    C.readout(gg, 12, 212, W - 24, h)
    txt(gg, 26, 220, title, 'medium')
    txt(gg, 26, 248, sub, 'small')
    gg:line(26, 274, W - 26, 274, { line_width = 1 })
  end
  if es.stage == 'choose' then
    head(136)
    para(gg, 26, 280, '> ' .. text, W - 52, 3)
    local ch = R.choices(S, ev)
    for i, c in ipairs(ch) do
      local y = EV_Y0 + (i - 1) * 92
      local on = c.enabled ~= false
      gg:rect(12, y, W - 24, 86, { line_width = on and 3 or 1 })
      if on then A.bolts(gg, 12, y, W - 24, 86, 5, 2) end
      txt(gg, 24, y + 4, on and c.label or ('(' .. c.label .. ')'), 'medium')
      if c.stat and c.key ~= 'fight' then
        local ck = R.check(S, c.stat, c.diff, c.plus)
        txt(gg, 24, y + 34, ck.who .. ', ' .. D.STATS[c.stat] .. ' ' .. ck.val .. (ck.bonus > 0 and (' +' .. ck.bonus) or ''), 'small')
        if c.fail then txt(gg, 24, y + 60, c.fail, 'small') end
        local od = ck.faces .. ' in 6'
        txt(gg, W - 26 - kit.width(kit.font('small'), od), y + 8, od, 'small')
        draw_faces(gg, 330, y + 34, ck.faces)
      elseif c.note then
        txt(gg, 24, y + 38, c.note, 'small')
      end
    end
  else
    head(510)
    local y = para(gg, 26, 280, '> ' .. text, W - 52, 3) + 6
    for _k, l in ipairs(es.lines) do y = para(gg, 26, y, '> ' .. l, W - 52, 5) + 6 end
    para(gg, 26, y, '> Hull ' .. S.hull .. ' of ' .. R.hull_max(S) .. ', fuel ' .. S.fuel .. ', credits ' .. S.cr .. '.', W - 52, 2)
    local BR = C.bar(SH(), 'single').main
    btn(gg, BR[1], BR[2], BR[3], BR[4], 'Continue', true)
  end
end

local function tap_event(x, y)
  local es = S.ev
  local ev = es.ev
  if es.stage == 'choose' then
    local ch = R.choices(S, ev)
    for i, c in ipairs(ch) do
      if in_rect(x, y, 12, EV_Y0 + (i - 1) * 92, W - 24, 86) then
        if c.enabled == false then ok_modal('You need guns or a Gunner for that.'); return end
        if c.key == 'fight' then
          K.start(S, ev)
          S.ev = nil
          S.cbend = nil
          S.screen = 'combat'
          return
        end
        es.lines = R.resolve(S, ev, c)
        es.stage = 'done'
        return
      end
    end
  elseif C.hit(x, y, C.bar(SH(), 'single').main) then
    S.ev = nil
    if S.fl then S.screen = 'flight' else finish_trip() end
  end
end

------------------------------------------------------------------ episodes

local EP_Y0, EP_H, EP_GAP, EP_LINES = 436, 86, 92, 6

local function ep_art(gg, e)
  local p = S.map.sys[S.loc]
  if e.art == 'port' then
    A.port(gg, 12, 76, W - 24, 120, p.kind, S.seed % 9973 + S.loc * 13, S.ship.shape, R.have(S), A.place_name(p))
    if A.SP.off then A.frame(gg, 12, 76, W - 24, 120) else gg:rect(12, 76, W - 24, 120, { line_width = 3 }) end
  elseif e.art == 'wreck' or e.art == 'raid' or e.art == 'patrol' then
    A.event_icon(gg, 12, 76, W - 24, 120, e.art, S.ship.shape, R.have(S), S.seed + S.day)
  else
    A.scene(gg, 12, 76, W - 24, 120, e.art, S.seed + S.day, S.ship.shape, R.have(S))
  end
end

local function draw_episode(gg)
  local es = S.ep
  local e = R.ep_by_id(es.id)
  header(gg, nil, nil)
  ep_art(gg, e)
  local done = es.stage ~= 'choose'
  C.readout(gg, 12, 202, W - 24, done and 520 or 228)
  txt(gg, 26, 210, kit.short(R.ep_tokens(S, e.title), 34), 'medium')
  local mate = e.quest and R.ep_mate(S)
  txt(gg, 26, 238, (mate and (e.type .. ', ' .. mate.first) or e.type) .. ', ' .. S.map.sys[S.loc].name, 'small')
  gg:line(26, 264, W - 26, 264, { line_width = 1 })
  local BR = C.bar(SH(), 'single').main
  if not done then
    local ls = kit.wrap(R.ep_tokens(S, e.text), 'small', W - 52)
    local np = math.max(1, (#ls + EP_LINES - 1) // EP_LINES)
    local pg = math.min(es.page or 1, np)
    for j = 1, EP_LINES do
      local l = ls[(pg - 1) * EP_LINES + j]
      if l then txt(gg, 26, 270 + (j - 1) * 21, l, 'small') end
    end
    if np > 1 then
      -- page dots on the subtitle line and a turned corner: tap the readout to turn the page
      for k = 1, np do
        local cx = W - 26 - (np - k) * 18 - 6
        gg:circle(cx, 248, 6, { line_width = 2 })
        if k == pg then gg:circle(cx, 248, 3, { fill = true }) end
      end
      local fx, fy = W - 18, 424
      gg:polygon({ fx - 26, fy, fx, fy - 26, fx, fy }, { fill = true })
      gg:line(fx - 26, fy, fx, fy - 26, { line_width = 1 })
      local hint = pg < np and 'Tap for more' or 'Tap to go back'
      txt(gg, fx - 32 - kit.width(kit.font('small'), hint), fy - 22, hint, 'small')
    end
    for i, c in ipairs(e.ch) do
      local y = EP_Y0 + (i - 1) * EP_GAP
      local on = R.ep_choice_on(S, c)
      gg:rect(12, y, W - 24, EP_H, { line_width = on and 3 or 1 })
      if on then A.bolts(gg, 12, y, W - 24, EP_H, 5, 2) end
      local lab = R.ep_tokens(S, on and c.label or ('(' .. c.label .. ')'))
      local lw = W - 50 - (c.stat and (kit.width(kit.font('small'), '6 in 6') + 12) or 0)
      if kit.width(kit.font('medium'), lab) > lw then
        while #lab > 4 and kit.width(kit.font('medium'), lab .. '...') > lw do lab = kit.drop_last(lab) end
        lab = lab .. '...'
      end
      txt(gg, 24, y + 4, lab, 'medium')
      if c.stat then
        local ck = R.check(S, c.stat, c.diff, c.plus)
        txt(gg, 24, y + 34, ck.who .. ', ' .. D.STATS[c.stat] .. ' ' .. ck.val .. (ck.bonus > 0 and (' +' .. ck.bonus) or ''), 'small')
        txt(gg, 24, y + 58, kit.short('Fail: ' .. R.fx_brief(c.fail and c.fail.fx), 40), 'small')
        local od = ck.faces .. ' in 6'
        txt(gg, W - 26 - kit.width(kit.font('small'), od), y + 8, od, 'small')
        draw_faces(gg, 330, y + 34, ck.faces)
      else
        txt(gg, 24, y + 38, c.cost and ('Costs ' .. c.cost .. ' credits, no roll') or (c.note or 'No roll'), 'small')
      end
    end
    btn(gg, BR[1], BR[2], BR[3], BR[4], 'Walk on by', true)
  else
    local y = 270
    for _k, l in ipairs(es.lines) do
      if y > 690 then break end
      y = para(gg, 26, y, '> ' .. l, W - 52, math.max(1, (712 - y) // 21)) + 4
    end
    btn(gg, BR[1], BR[2], BR[3], BR[4], es.fight and 'To the fight' or 'Continue', true, nil, { lit = true })
  end
end

local function tap_episode(x, y)
  local es = S.ep
  local e = R.ep_by_id(es.id)
  local BR = C.bar(SH(), 'single').main
  if es.stage == 'choose' then
    if C.hit(x, y, BR) then
      R.ep_skip(S, e)
      S.ep = nil; S.screen = 'port'
      return
    end
    if in_rect(x, y, 12, 202, W - 24, 228) then
      local np = math.max(1, (#kit.wrap(R.ep_tokens(S, e.text), 'small', W - 52) + EP_LINES - 1) // EP_LINES)
      es.page = (es.page or 1) % np + 1
      return
    end
    for i, c in ipairs(e.ch) do
      if in_rect(x, y, 12, EP_Y0 + (i - 1) * EP_GAP, W - 24, EP_H) then
        local on, why = R.ep_choice_on(S, c)
        if not on then ok_modal(why); return end
        local lines, fight = R.ep_resolve(S, e, c)
        es.lines, es.fight, es.stage = lines, fight, 'done'
        return
      end
    end
  elseif C.hit(x, y, BR) then
    local fight = es.fight
    S.ep = nil
    if S.over or R.check_end(S) then show_story('epilogue', 0, 0, 0, 'ledger'); return end
    if fight then
      K.start(S, { kind = 'raid', diff = fight[1] == 3 and 11 or 8, bounty = fight[2], ret = 'port' })
      S.cbend = nil
      S.screen = 'combat'
    else
      S.screen = 'port'
    end
  end
end

------------------------------------------------------------------ combat

local function combat_view()
  local cb = S.cb
  if cb then return cb.log, cb end
  local ce = S.cbend
  return ce and ce.log or {}, nil
end

-- short labels under each ship for what just happened
local function fx_tags(f, done)
  local fl, fr
  if f then
    local F = K.FX
    local function dmg(heavy)
      if f.h == 0 then return 'Miss' end
      local s = f.d > 0 and ('Hull -' .. f.d) or ''
      if f.a > 0 then s = s .. (s ~= '' and ', shield -' or 'Shield -') .. f.a end
      if f.c == 1 then s = heavy .. ', ' .. s end
      return s
    end
    if f.s == 1 then
      if f.k == F.shot or f.k == F.broadside then fr = dmg('Crit')
      elseif f.k == F.shield then fl = 'Shields up'
      elseif f.k == F.scan then if f.h == 1 then fr = 'Scanned' else fl = 'Scan failed' end
      elseif f.k == F.talk then fr = f.h == 1 and 'Standing down' or 'No deal'
      elseif f.k == F.flee then fl = f.h == 1 and 'Away clean' or 'Still on us'
      elseif f.k == F.evade then fl = 'Evading'
      elseif f.k == F.patch then fl = 'Hull +' .. f.d
      elseif f.k == F.brace then fl = 'Braced'
      elseif f.k == F.surr then fl = 'Surrender'; if done ~= 'surr' then fr = 'Refused' end
      elseif f.k == F.harden then fl = 'Hardened'
      elseif f.k == F.reflect then fl = 'Reflecting ' .. f.d
      elseif f.k == F.jam then fr = 'Jammed'
      elseif f.k == F.stim then fl = 'Patched up' end
    else
      if f.k == F.shot then fl = dmg('Heavy')
      elseif f.k == F.charge then fr = 'Charging'
      elseif f.k == F.weave then fr = 'Weaving'
      elseif f.k == F.repair then fr = 'Hull +' .. f.d
      elseif f.k == F.hail then fr = 'Hailing'
      elseif f.k == F.stun then fr = 'Stunned' end
    end
  end
  if done == 'win' then fr = 'Destroyed' elseif done == 'lose' then fl = 'Dead in space'
  elseif done == 'draw' then fr = 'Breaking off' end
  return fl, fr
end

local CB_X, CB_Y, CB_W, CB_H, CB_GAP = 12, 472, 148, 58, 64
-- up to 12 orders in 4 rows; a full crew of 5 can make 14, so the grid tightens to 5 rows
local function cb_compact() return S.cb and S.cb.ordr and #S.cb.ordr > 12 end
local function order_xy(i)
  local y0, gap = CB_Y, CB_GAP
  if cb_compact() then y0, gap = 470, 52 end
  return CB_X + ((i - 1) % 3) * 154, y0 + ((i - 1) // 3) * gap
end
local function order_h() return cb_compact() and 48 or CB_H end

local function draw_combat(gg)
  local log, cb = combat_view()
  local ce = S.cbend or {}
  local st = cb or ce
  local enid = st.en or 1
  local e = K.ENEMIES[enid]
  local done = cb and cb.done or ce.done
  header(gg, nil, nil)
  local eh = st.eh or 0
  local es = (cb and cb.es) or ce.es or 0
  local sh = (cb and cb.sh) or ce.sh or 0
  local fl, fr = fx_tags(st.fx, done)
  local sl, sr
  if cb then
    if cb.disr > 0 then sl = cb.dis:sub(1, 1):upper() .. cb.dis:sub(2) .. ' down, ' .. cb.disr .. (cb.disr == 1 and ' turn' or ' turns') end
    sr = (cb.scan and 'Plan: ' or '') .. K.intent_text(S)
  end
  A.battle(gg, 12, 76, W - 24, 232, {
    seed = S.seed + 77, shape = S.ship.shape, have = R.have(S), en = enid,
    ph = S.hull, pmax = R.hull_max(S), eh = done == 'win' and 0 or eh, emax = e.hull, sh = sh, es = es,
    fx = st.fx, FX = K.FX, done = done, pev = cb and cb.pev or 0, eev = cb and cb.eev or 0, brace = cb and cb.brace or 0,
    charged = cb and cb.charged, dis = cb and cb.disr > 0 and cb.dis or '',
    tl = 'Hull ' .. S.hull .. '/' .. R.hull_max(S) .. ', shield ' .. sh,
    tr = done == 'win' and 'Wrecked' or ('Hull ' .. eh .. '/' .. e.hull .. ', shield ' .. es),
    fl = fl, fr = fr, sl = sl, sr = sr })
  -- readout: who, whose move, what just happened
  local rh = cb and 150 or (722 - 314)
  C.readout(gg, 12, 314, W - 24, rh)
  txt(gg, 26, 322, e.name, 'medium')
  local sub
  if cb and not cb.done then sub = 'Round ' .. cb.round .. ' of ' .. K.MAX_ROUNDS .. (cb.ph == 'you' and ', your move' or ', their move')
  else sub = 'Fight over' end
  txt(gg, 26, 352, sub, 'small')
  gg:line(26, 378, W - 26, 378, { line_width = 1 })
  -- newest whole entries that fit, oldest first
  local rows = (rh - 76) // 21
  local ents = {}
  for _k, l in ipairs(log) do ents[#ents + 1] = kit.wrap('> ' .. l, 'small', W - 56) end
  if ce.res and not cb then for _k, l in ipairs(ce.res) do ents[#ents + 1] = kit.wrap(l, 'small', W - 56) end end
  -- a chosen order explains itself before the player commits to it
  local selo
  if cb and cb.ph == 'you' and not cb.done and cb.sel then
    for _k, o in ipairs(K.orders(S)) do if o.key == cb.sel and o.on then selo = o end end
    if selo then ents[#ents + 1] = kit.wrap('> ' .. selo.label .. ': ' .. K.explain(S, selo), 'small', W - 56) else cb.sel = nil end
  end
  local take, used = {}, 0
  for i = #ents, 1, -1 do
    if used + #ents[i] > rows then break end
    used = used + #ents[i]; take[#take + 1] = i
  end
  local ly = 384
  if #take == 0 and #ents > 0 then
    local e = ents[#ents]
    for j = math.max(1, #e - rows + 1), #e do txt(gg, 26, ly, e[j], 'small'); ly = ly + 21 end
  end
  for t = #take, 1, -1 do
    for _j, l in ipairs(ents[take[t]]) do txt(gg, 26, ly, l, 'small'); ly = ly + 21 end
  end
  local BR = C.bar(SH(), 'single').main
  if cb then
    local ords = K.orders(S)
    cb.ordr = ords
    for i, o in ipairs(ords) do
      local x, y = order_xy(i)
      local oh = order_h()
      btn(gg, x, y, CB_W, oh, '', o.on)
      local f1, f2 = kit.font('medium'), kit.font('small')
      local l1 = kit.short(o.label, 12)
      local l2 = kit.short(o.sub or '', 14)
      local t1, t2 = 3, 28
      if oh < CB_H then t1, t2 = 1, 24 end
      gg:text(x + (CB_W - kit.width(f1, l1)) // 2, y + t1, l1, { font = f1 })
      gg:text(x + (CB_W - kit.width(f2, l2)) // 2, y + t2, l2, { font = f2 })
      if not o.on and cb.ph == 'you' then gg:line(x + 8, y + oh - 8, x + 20, y + oh - 20, { line_width = 1 }) end
      if selo and o.key == selo.key then gg:rect(x - 3, y - 3, CB_W + 6, oh + 6, { line_width = 3 }) end
    end
    if cb.ph == 'you' and selo then btn(gg, BR[1], BR[2], BR[3], BR[4], selo.label .. ', go', true, nil, { lit = true })
    elseif cb.ph == 'you' then btn(gg, BR[1], BR[2], BR[3], BR[4], 'Your move: tap an order to see it', false)
    else btn(gg, BR[1], BR[2], BR[3], BR[4], 'Their move', true, nil, { lit = true }) end
  else
    btn(gg, BR[1], BR[2], BR[3], BR[4], 'Continue', true, nil, { lit = true })
  end
end

local function combat_over()
  local cb = S.cb
  if not (cb and cb.done) then return end
  local log, en, eh, done, fx, sh, es, ret = cb.log, cb.en, cb.eh, cb.done, cb.fx, cb.sh, cb.es, cb.ret
  local res = K.finish(S)
  S.cbend = { log = log, en = en, eh = eh, res = res, done = done, fx = fx, sh = sh, es = es, ret = ret }
end

local function tap_combat(x, y)
  local cb = S.cb
  local BR = C.bar(SH(), 'single').main
  if not cb then
    if C.hit(x, y, BR) then
      local ret = S.cbend and S.cbend.ret
      S.cbend = nil
      if ret == 'port' then S.screen = 'port'
      elseif S.fl then S.screen = 'flight' else finish_trip() end
    end
    return
  end
  local function go(key)
    cb.sel = nil
    if key == 'surr' then
      local msg = cb.en == 3 and 'Reavers do not often take a surrender. You may lose the turn for nothing.' or 'They take half your cargo and let you go. Once per fight.'
      kit.show({ title = 'Surrender?', lines = { msg }, rows = { { { 'Surrender', function() kit.close(); K.order(S, 'surr'); combat_over() end } }, { { 'Fight on', kit.close } } }, cancel = kit.close })
      return
    end
    K.order(S, key)
    combat_over()
  end
  if C.hit(x, y, BR) then
    if cb.ph == 'them' then K.enemy_turn(S); combat_over()
    elseif cb.ph == 'you' and cb.sel then go(cb.sel) end
    return
  end
  for i, o in ipairs(cb.ordr or {}) do
    local ox, oy = order_xy(i)
    if in_rect(x, y, ox, oy, CB_W, order_h()) then
      if cb.ph ~= 'you' then return end
      if not o.on then ok_modal(o.why ~= '' and o.why or 'Not available.'); return end
      -- first tap explains, a second tap on the same order (or the bar) carries it out
      if cb.sel == o.key then go(o.key) else cb.sel = o.key end
      return
    end
  end
end


------------------------------------------------------------------ ship and crew

local YR0, YRH = 270, 41
local YB1, YB2 = { 12, 676, 222, 46 }, { 246, 676, 222, 46 }

-- what the two yard buttons do for the selected slot: label, enabled, action
local function yard_actions()
  local i = S.ysel or 1
  local v, mk = R.mod(S, i)
  local yard = R.is_yard(S)
  local a, b
  if v == 0 then
    local o = R.yard_offer(S, i)
    local pr = R.slot_price(S)
    a = { yard and (S.cr >= pr and ('Fit, ' .. pr .. ' cr') or ('Fit needs ' .. pr .. ' cr')) or 'Yards at hubs', yard and S.cr >= pr, spend = pr, function()
      S.cr = S.cr - pr; S.mods[i] = { o, 1 }
      S.note = 'Fitted the ' .. D.MODS[i][o].name .. '. ' .. R.mod_text(i, o, 1)
      if i == 4 and S.cb then S.cb.sh = R.shield_max(S) end
    end }
    b = { yard and ('Buy part, ' .. D.PART_PRICE .. ' cr') or 'Parts at hubs', yard and S.cr >= D.PART_PRICE, spend = D.PART_PRICE, function()
      S.cr = S.cr - D.PART_PRICE; S.parts = (S.parts or 0) + 1; S.note = 'Bought a spare part. ' .. S.parts .. ' on hand.' end }
  else
    if mk < 3 and mk + 1 > R.mk_cap(S) then
      a = { D.MK[mk + 1] .. ' in ' .. R.ACT_NAME[R.mk_cap(S) + 1]:match('^(Act %a+)'), false, nil, locked = true }
    elseif mk < 3 then
      local u = D.UPG[mk + 1]
      local short = (S.parts or 0) < u[2] and ('needs ' .. u[2] .. ' parts') or (S.cr < u[1] and ('needs ' .. u[1] .. ' cr') or nil)
      a = { yard and ('Upgrade, ' .. (short or (u[1] .. ' cr'))) or 'Yards at hubs', yard and S.cr >= u[1] and (S.parts or 0) >= u[2], spend = u[1], function()
        S.cr = S.cr - u[1]; S.parts = S.parts - u[2]; S.mods[i][2] = mk + 1
        if i == 2 then S.fuel = math.min(S.fuel, R.fuel_max(S)) end
        S.note = 'The ' .. D.MODS[i][v].name .. ' is now ' .. D.MK[mk + 1] .. '. ' .. R.mod_text(i, v, mk + 1)
      end }
    else
      a = { 'Top mark', false, nil, top = true }
    end
    local sp = R.mod_refund(S)
    b = { yard and ('Sell, ' .. sp .. ' cr') or 'Sell at hubs', yard, function()
      local nm = D.MODS[i][v].name
      kit.show({ title = 'Sell the ' .. nm .. '?', lines = { 'The yard pays ' .. sp .. ' credits and the mounting is left empty.' },
        rows = { { { 'Sell', function()
          kit.close(); S.cr = S.cr + sp; S.mods[i] = { 0, 1 }
          S.fuel = math.min(S.fuel, R.fuel_max(S))
          S.note = 'Sold the ' .. nm .. ' for ' .. sp .. ' credits.'
        end } }, { { 'Keep it', kit.close } } }, cancel = kit.close })
    end }
  end
  return a, b, yard
end

local function draw_status(gg)
  local sh = S.ship
  local yard = R.is_yard(S)
  header(gg, 'Ship', sh.name .. (yard and ', at a shipyard' or ', hull no. ' .. sh.serial))
  local sel = S.ysel or 1
  local sv, sm = R.mod(S, sel)
  A.space(gg, 12, 92, W - 24, 172, 20, S.seed)
  if not A.SP.ship_big(gg, 17, 96, sh.shape, R.have(S), 0, 146, S.seed) then A.ship_fit(gg, 18, 104, 290, 118, sh.shape, R.have(S)) end
  A.tag(gg, 22, 232, 'Parts ' .. (S.parts or 0), 0)
  A.tag(gg, 302, 232, 'Hold ' .. R.hold_cap(S) .. ', tank ' .. R.fuel_max(S), 2)
  -- close up of the selected slot, framed like an inspection window
  local cx, cy, cs = 322, 100, 126
  local offer = sv == 0 and yard and R.yard_offer(S, sel) or nil
  A.module(gg, cx, cy, cs, sel, offer or sv, offer and 1 or sm)
  A.frame(gg, cx - 6, cy - 6, cs + 12, cs + 38)
  A.tag(gg, cx + cs // 2, cy + cs + 2, sv > 0 and D.MK[sm] or (offer and 'On offer' or 'Empty'), 1)
  A.frame(gg, 12, 92, W - 24, 172)
  for i = 1, 6 do
    local y = YR0 + (i - 1) * YRH
    local v = R.mod(S, i)
    gg:rect(12, y, W - 24, YRH - 4, { line_width = i == sel and 4 or 1 })
    txt(gg, 22, y + 7, i .. ' ' .. D.SLOT_NAME[i], 'small')
    if v == 0 then
      gg:line(150, y + 19, 170, y + 9, { line_width = 1 }); gg:line(160, y + 29, 180, y + 19, { line_width = 1 })
      txt(gg, 190, y + 7, 'Empty mounting', 'small')
    else
      txt(gg, 150, y + 7, R.mod_name(S, i), 'small')
    end
  end
  -- readout for the selected slot
  local i = sel
  local v, mk = R.mod(S, i)
  C.readout(gg, 12, 522, W - 24, 148)
  txt(gg, 26, 528, v > 0 and R.mod_name(S, i) or (D.SLOT_NAME[i] .. ', empty'), 'medium')
  gg:line(26, 558, W - 26, 558, { line_width = 1 })
  local L = {}
  if S.note then L[#L + 1] = S.note
  elseif v == 0 then
    local o = R.yard_offer(S, i)
    if yard then
      L[#L + 1] = 'This yard has the ' .. D.MODS[i][o].name .. ' this week. ' .. R.mod_text(i, o, 1)
      L[#L + 1] = 'Fitting it costs ' .. R.slot_price(S) .. ' credits.'
    else L[#L + 1] = 'Nothing fitted. Hub ports have shipyards that fit modules.' end
  else
    L[#L + 1] = 'Now: ' .. R.mod_text(i, v, mk)
    if mk < 3 then
      local u = D.UPG[mk + 1]
      L[#L + 1] = D.MK[mk + 1] .. ': ' .. R.mod_text(i, v, mk + 1) .. ' Costs ' .. u[1] .. ' credits and ' .. u[2] .. ' parts.'
    end
    if not yard then L[#L + 1] = 'Upgrades need a shipyard at a hub port.' end
  end
  L[#L + 1] = 'Credits ' .. S.cr .. ', parts ' .. (S.parts or 0) .. '.'
  local y = 564
  for _k, l in ipairs(L) do
    if y > 650 then break end
    y = para(gg, 26, y, '> ' .. l, W - 52, math.max(1, (670 - y) // 21))
  end
  local a, b = yard_actions()
  btn(gg, YB1[1], YB1[2], YB1[3], YB1[4], a[1], a[2], nil, { lit = a[2] })
  btn(gg, YB2[1], YB2[2], YB2[3], YB2[4], b[1], b[2])
  local BR = C.bar(SH(), 'single').main
  btn(gg, BR[1], BR[2], BR[3], BR[4], 'Back', true)
end

local function tap_status(x, y)
  if C.hit(x, y, C.bar(SH(), 'single').main) then S.screen = 'port'; S.note = nil; return end
  for i = 1, 6 do
    if in_rect(x, y, 12, YR0 + (i - 1) * YRH, W - 24, YRH - 4) then S.ysel = i; S.note = nil; return end
  end
  local a, b, yard = yard_actions()
  for _k, pr in ipairs({ { YB1, a }, { YB2, b } }) do
    local r, act = pr[1], pr[2]
    if in_rect(x, y, r[1], r[2], r[3], r[4]) then
      if act[2] and act[3] then
        local fn = act[3]
        guard(act.spend or 0, function() fn(); after_spend() end)
      elseif not yard then ok_modal('There is no shipyard here. Hub ports have one.')
      elseif act.top then ok_modal('This module is already at its best mark.')
      elseif act.locked then ok_modal(D.MK[R.mk_cap(S) + 1] .. ' work opens in ' .. R.ACT_NAME[R.mk_cap(S) + 1]:match('^(Act %a+)') .. ', or sooner if the Ariati note is paid ahead: ' .. R.INST[R.mk_cap(S)].paid .. ' paid in all.')
      elseif act[1]:sub(1, 7) == 'Upgrade' then ok_modal('An upgrade needs ' .. D.UPG[select(2, R.mod(S, S.ysel or 1)) + 1][1] .. ' credits and ' .. D.UPG[select(2, R.mod(S, S.ysel or 1)) + 1][2] .. ' spare parts. You have ' .. S.cr .. ' and ' .. (S.parts or 0) .. '.')
      else ok_modal('You cannot cover that yet.') end
      return
    end
  end
end

------------------------------------------------------------------ crew and cantina

local function member_look(m) return m.cd and m.cd.look or S.cap.look end

------------------------------------------------------------------ changing a look

local draw_crew

-- Changes apply as they are made; S.was holds the look from when the page was opened, for Undo.
local function open_look(m)
  if not m then return end
  local w = { id = m.id, flag = S.restyled[m.id] }
  for _k, key in ipairs(LOOK) do w[key] = member_look(m)[key] end
  S.was = w
  S.screen = 'look'
end

local function look_member()
  for _k, m in ipairs(R.party(S)) do if S.was and m.id == S.was.id then return m end end
end

local function look_changed(m)
  for _k, key in ipairs(LOOK) do if member_look(m)[key] ~= S.was[key] then return true end end
  return false
end

local function draw_look(gg)
  local m = look_member()
  if not m then S.screen = 'crew'; return draw_crew(gg) end
  header(gg, 'Change look', m.name)
  local look = member_look(m)
  if not PG.draw(gg, 28, 104, 140, look, true) then A.portrait(gg, 28, 104, 140, look) end
  txt(gg, 196, 108, kit.short(m.name, 14), 'large')
  txt(gg, 196, 146, m.role, 'medium')
  para(gg, 196, 180, 'A new look is free and changes nothing else.', W - 212, 3)
  gg:line(12, 246, W - 12, 246, { line_width = 2 })
  draw_opts(gg, look)
  local x8, y8 = cell(8)
  btn(gg, x8, y8, CELL_W, CELL_H, 'Random', true, 'small')
  C.readout(gg, 12, 474, W - 24, 242)
  local y = 488
  if m.cd then
    y = para(gg, 26, y, m.cd.story, W - 52, 5) + 6
    para(gg, 26, y, 'Quirk, ' .. m.cd.quirk.name .. '. ' .. m.cd.quirk.text, W - 52, 3)
  else
    y = para(gg, 26, y, D.CAP_BG[S.cap.bg].name .. '. Captain of the ' .. S.ship.name .. '.', W - 52, 2) + 6
    para(gg, 26, y, 'The whole crew knows this face.', W - 52, 2)
  end
  local BR = C.bar(SH(), 'pair')
  btn(gg, BR.main[1], BR.main[2], BR.main[3], BR.main[4], 'Undo changes', look_changed(m))
  btn(gg, BR.back[1], BR.back[2], BR.back[3], BR.back[4], 'Back', true)
end

local rolls = 0
local function tap_look(x, y)
  local m = look_member()
  if not m then S.screen = 'crew'; return end
  local look = member_look(m)
  local BR = C.bar(SH(), 'pair')
  if C.hit(x, y, BR.back) then S.screen = 'crew'; return end
  if C.hit(x, y, BR.main) then
    for _k, key in ipairs(LOOK) do look[key] = S.was[key] end
    S.restyled[m.id] = S.was.flag
    return
  end
  local x8, y8 = cell(8)
  if in_rect(x, y, x8, y8, CELL_W, CELL_H) then
    -- a generator of its own, so a new face never moves the dice of the run
    rolls = rolls + 1
    local n = G.look(G.rng((kit.now_ms() or 0) + rolls * 7919), G.LOOKS)
    for _k, key in ipairs(LOOK) do look[key] = n[key] end
  elseif not tap_opts(x, y, look) then return end
  if m.id > 0 then S.restyled[m.id] = true end
end

-- crew rows shrink as berths open up across the acts
local function crew_geo()
  local n = R.berths(S)
  local step = n <= 3 and 88 or (n == 4 and 70 or 58)
  local st0 = 122 + n * step + 26
  return n, step, st0, st0 + 4 * 34 + 2
end

function draw_crew(gg)
  header(gg, 'Crew', 'Berths and stations')
  txt(gg, 12, 96, 'Morale', 'small')
  A.pips(gg, 84, 97, S.morale or 3)
  local mtxt = (S.morale or 3) >= 4 and 'High, +1 on checks' or ((S.morale or 3) <= 1 and 'Low, crew may walk' or 'Steady')
  txt(gg, W - 12 - kit.width(kit.font('small'), mtxt), 96, mtxt, 'small')
  local party = R.party(S)
  if S.csel > #party then S.csel = 1 end
  local nrow, step, st0, ro = crew_geo()
  for slot = 1, nrow do
    local y = 122 + (slot - 1) * step
    local rh = step - 4
    local m = party[slot]
    if m then
      gg:rect(12, y, W - 24, rh, { line_width = slot == S.csel and 4 or 1 })
      A.bolt(gg, W - 20, y + 8, 2); A.bolt(gg, W - 20, y + rh - 8, 2)
      local ps = rh - 12
      portrait(gg, 20, y + 6, ps, member_look(m))
      txt(gg, 30 + ps, y + 2, m.name, 'medium')
      local cw = R.cond_word(S, m.id)
      if cw then
        local f = kit.font('small')
        local tw = kit.width(f, cw)
        local tx = W - 36 - tw
        gg:rect(tx - 6, y + 6, tw + 12, 24, { line_width = cw == 'Tired' and 1 or 2 })
        if cw == 'Down' then gg:rect(tx - 3, y + 9, tw + 6, 18, { line_width = 1 }) end
        txt(gg, tx, y + 8, cw, 'small')
      end
      local at = {}
      for _k, st in ipairs(R.STATION) do
        local sm = R.station_member(S, st.key)
        if sm and sm.id == m.id and R.station_open(S, st.key) then at[#at + 1] = st.name end
      end
      txt(gg, 30 + ps, y + (rh < 70 and 26 or 28), m.role .. (#at > 0 and (', at ' .. table.concat(at, ', ')) or ''), 'small')
      local sl = {}
      for i = 1, 6 do sl[#sl + 1] = ABBR[i] .. ' ' .. m.stats[i] end
      if rh >= 66 then txt(gg, 30 + ps, y + rh - 24, table.concat(sl, ' '), 'small') end
    else
      gg:rect(12, y, W - 24, rh, { line_width = 1 })
      txt(gg, 24, y + rh // 2 - 10, 'Empty berth. Hire a drifter at a cantina.', 'small')
    end
  end
  txt(gg, 12, st0 - 24, 'Stations, tap to assign', 'small')
  for k, st in ipairs(R.STATION) do
    local y = st0 + (k - 1) * 34
    local open = R.station_open(S, st.key)
    gg:rect(12, y, W - 24, 32, { line_width = open and 2 or 1 })
    txt(gg, 22, y + 5, st.name, 'small')
    if open then
      local sm = R.station_member(S, st.key)
      txt(gg, 104, y + 5, sm and sm.name or 'Auto', 'small')
      txt(gg, 230, y + 5, sm and (st.note .. ', +1') or st.note, 'small')
    else
      txt(gg, 104, y + 5, 'Locked. ' .. (st.need or ''), 'small')
    end
  end
  local m = party[S.csel]
  C.readout(gg, 12, ro, W - 24, 722 - ro)
  local y = ro + 12
  local function cp(yy, t, n) return para(gg, 26, yy, t, W - 52, math.max(0, math.min(n, (714 - yy) // 21))) end
  local cw = R.cond_word(S, m.id)
  if cw then
    local c = R.cond(S, m.id)
    local ct = cw == 'Tired' and 'Tired: -1 on checks, no station bonus. Rest a day at the dock or buy a round.'
      or (cw == 'Injured' and ('Injured: -1 on checks' .. (R.cond(S, m.id).tired and ', -2 while Tired too' or '') .. ', no station bonus. Mends in ' .. math.max(1, R.mend_days(S) - (S.day - c.hd)) .. ' days.')
      or 'Down: cannot act. Needs a clinic or a Medic at the next port.')
    y = cp(y, ct, 2)
  end
  y = cp(y, 'Skill, ' .. m.skill .. (m.cd and ('. ' .. D.ROLES[m.cd.role].stext) or ''), cw and 1 or 2)
  if m.cd then
    y = cp(y, 'Quirk, ' .. m.cd.quirk.name .. '. ' .. m.cd.quirk.text, cw and 1 or 2)
    y = cp(y, m.trait .. '. Wage ' .. R.wage(m.cd) .. ' a week.', 2)
    y = cp(y, R.pq_text(S, m.id), 2)
  else
    cp(y, m.trait .. '. Captain of the ' .. S.ship.name .. '.', 2)
  end
  local BR = C.bar(SH(), 'triple')
  btn(gg, BR.back[1], BR.back[2], BR.back[3], BR.back[4], 'Back', true)
  btn(gg, BR.main[1], BR.main[2], BR.main[3], BR.main[4], 'Change look', true)
  btn(gg, BR.aux[1], BR.aux[2], BR.aux[3], BR.aux[4], 'Dismiss', m.cd ~= nil, 'small')
end

local function tap_crew(x, y)
  local party = R.party(S)
  for slot = 1, #party do
    local _n, step = crew_geo()
    if in_rect(x, y, 12, 122 + (slot - 1) * step, W - 24, step - 4) then S.csel = slot; return end
  end
  for k, st in ipairs(R.STATION) do
    if in_rect(x, y, 12, select(3, crew_geo()) + (k - 1) * 34, W - 24, 32) then
      if R.station_open(S, st.key) then R.cycle_station(S, st.key) else ok_modal(st.need .. '.') end
      return
    end
  end
  local BR = C.bar(SH(), 'triple')
  if C.hit(x, y, BR.back) then S.screen = 'port'; return end
  if C.hit(x, y, BR.main) then open_look(party[S.csel]); return end
  if C.hit(x, y, BR.aux) then
    local m = party[S.csel]
    if not m or not m.cd then ok_modal('The Captain does not leave the ship.'); return end
    local i = m.id
    kit.show({ title = 'Dismiss ' .. m.name .. '?', lines = { 'They leave at once and the crew takes it hard. Morale drops by one.' },
      rows = { { { 'Dismiss', function() kit.close(); R.dismiss(S, i); S.csel = 1 end }, { 'Keep', kit.close } } }, cancel = kit.close })
  end
end

local function draw_cantina(gg)
  header(gg, 'Cantina', 'Drifters looking for work')
  local offer = R.cantina(S)
  if S.csel > math.max(1, #offer) then S.csel = 1 end
  if #offer == 0 then
    para(gg, 12, 110, 'Nobody new is nursing a drink here. Check back in a few days, or try another port.', W - 24, 3)
  end
  for slot, i in ipairs(offer) do
    local cd = S.cands[i]
    local y = 96 + (slot - 1) * 194
    gg:rect(12, y, W - 24, 188, { line_width = slot == S.csel and 4 or 1 })
    portrait(gg, 22, y + 8, 88, cd.look)
    txt(gg, 124, y + 4, cd.first .. ' ' .. kit.short(cd.last, 10), 'medium')
    txt(gg, 124, y + 32, D.ROLES[cd.role].name .. ', ' .. R.wage(cd) .. ' a week, fee ' .. R.hire_fee(cd), 'small')
    local sl, s2 = {}, {}
    for k = 1, 3 do sl[#sl + 1] = ABBR[k] .. ' ' .. cd.stats[k] end
    for k = 4, 6 do s2[#s2 + 1] = ABBR[k] .. ' ' .. cd.stats[k] end
    txt(gg, 124, y + 54, table.concat(sl, '  '), 'small')
    txt(gg, 124, y + 76, table.concat(s2, '  '), 'small')
    txt(gg, 22, y + 104, 'Skill, ' .. D.ROLES[cd.role].skill, 'small')
    para(gg, 22, y + 128, 'Quirk, ' .. cd.quirk.name .. '. ' .. cd.quirk.text, W - 44, 2)
  end
  local fb = R.free_berths(S)
  -- the room itself, until there is something to read
  local ry = 486
  if not S.note and A.SP.place(gg, 12, 486, 'cantina', 150) then gg:rect(12, 486, W - 24, 150, { line_width = 3 }); ry = 642 end
  C.readout(gg, 12, ry, W - 24, 722 - ry)
  txt(gg, 26, ry + 10, '> Free berths ' .. fb .. ', credits ' .. S.cr .. '.', 'small')
  txt(gg, 26, ry + 32, '> A round costs ' .. R.round_cost(S) .. ' credits, morale up one.', 'small')
  if S.note then para(gg, 26, 546, '> ' .. S.note, W - 52, 7) end
  local BR = C.bar(SH(), 'triple')
  btn(gg, BR.back[1], BR.back[2], BR.back[3], BR.back[4], 'Back', true)
  btn(gg, BR.main[1], BR.main[2], BR.main[3], BR.main[4], fb > 0 and 'Hire' or 'No berth', #offer > 0 and fb > 0)
  btn(gg, BR.aux[1], BR.aux[2], BR.aux[3], BR.aux[4], 'Round', R.can_round(S))
end

local function tap_cantina(x, y)
  local offer = R.cantina(S)
  for slot = 1, #offer do
    if in_rect(x, y, 12, 96 + (slot - 1) * 194, W - 24, 188) then S.csel = slot; return end
  end
  local BR = C.bar(SH(), 'triple')
  if C.hit(x, y, BR.back) then S.screen = 'port'; S.note = nil; return end
  if C.hit(x, y, BR.main) then
    local i = offer[S.csel]
    if not i then return end
    if R.free_berths(S) <= 0 then ok_modal('Every berth is taken. A new act adds one, and so does dismissing a hand on the Crew screen.'); return end
    guard(R.hire_fee(S.cands[i]), function()
      local ok, why = R.hire(S, i)
      if not ok then ok_modal(why); return end
      show_story('recruit', i, 0, 0, 'cantina')
      S.note = nil
    end)
    return
  end
  if C.hit(x, y, BR.aux) then
    guard(R.round_cost(S), function()
      local ok, why = R.round(S)
      if not ok then ok_modal(why) else S.note = 'You buy a round. Glasses clink and the crew loosens up.' .. (why and (' ' .. why) or ''); after_spend() end
    end)
  end
end

------------------------------------------------------------------ ledger

local function draw_ledger(gg)
  local nw = R.net_worth(S)
  local p = S.map.sys[S.loc]
  header(gg, R.ENDING_NAME[R.ending(S)] or 'Season\'s End', 'Day ' .. S.day .. ', ' .. p.name)
  A.port(gg, 12, 92, W - 24, 180, p.kind, S.seed % 9973 + S.loc * 13, S.ship.shape, R.have(S), A.place_name(p))
  C.readout(gg, 12, 280, W - 24, 370)
  txt(gg, 26, 288, 'Net worth ' .. nw, 'medium')
  txt(gg, 26, 318, R.rank(nw), 'small')
  gg:line(26, 344, W - 26, 344, { line_width = 1 })
  local y = 352
  local en = R.ending(S)
  if en == 'free' or en == 'legend' or en == 'exile' or en == 'flying' then
    y = para(gg, 26, y, '> ' .. R.ENDING_LINE[en], W - 52, 4)
  elseif S.over == 'down' then
    y = para(gg, 26, y, '> The Captain went Down with no clinic and no Medic in reach. The crew buries them on a rock with no name, and the ' .. S.ship.name .. ' is sold for its debts.', W - 52, 5)
  elseif S.over == 'stranded' then
    y = para(gg, 26, y, '> The tank is dry, the hold is empty and the purse cannot buy a single jump. The crew drifts at ' .. p.name .. '.', W - 52, 4)
  else
    y = para(gg, 26, y, '> Sixty days on the Rim are done. The ' .. S.ship.name .. ' still flies and the crew is still aboard.', W - 52, 3)
  end
  para(gg, 26, y + 4, '> Credits ' .. S.cr .. ', crates sold ' .. (S.sold_total or 0) .. ', wages owed ' .. S.owed .. '.', W - 52, 2)
  btn(gg, 12, 660, 456, 64, 'New Run', true, nil, { lit = true })
  btn(gg, 12, 734, 456, 54, 'Title', true)
end

local function tap_ledger(x, y)
  if in_rect(x, y, 12, 660, 456, 64) then build(new_seed()); S.screen = 'creator'
  elseif in_rect(x, y, 12, 734, 456, 54) then S.screen = 'home' end
end

------------------------------------------------------------------ status bar dropdowns

local PX, PW, PY = 12, 456, 90
local WEEK = 7

local function wage_days()
  local t = {}
  for d = 8, R.DAYS, WEEK do t[d] = true end
  return t
end

local function pop_calendar(gg)
  local y = PY + 8
  txt(gg, PX + 12, y, 'Season calendar', 'medium')
  local sf = kit.font('small')
  local lw = kit.width(sf, 'W9') + 6
  local gx, gy, ch = PX + 10 + lw, y + 36, 34
  local cw = (PW - 10 - lw - 10) // WEEK
  local wd = wage_days()
  local rows = (R.DAYS + WEEK - 1) // WEEK
  for r = 1, rows do
    txt(gg, PX + 10, gy + (r - 1) * ch + 8, 'W' .. r, 'small')
    for c = 1, WEEK do
      local d = (r - 1) * WEEK + c
      if d <= R.DAYS then
        local x, yy = gx + (c - 1) * cw, gy + (r - 1) * ch
        gg:rect(x, yy, cw, ch, { line_width = d == S.day and 4 or 1 })
        if d < S.day then gg:line(x + 3, yy + ch - 3, x + cw - 3, yy + 3, { line_width = 1 }) end
        gg:text(x + 6, yy + 7, tostring(d), { font = kit.font('small') })
        if wd[d] then gg:circle(x + cw - 11, yy + 11, 6, { line_width = 2 }) end
        if d == R.DAYS then gg:polygon({ x + cw - 18, yy + ch - 6, x + cw - 18, yy + ch - 20, x + cw - 6, yy + ch - 13 }, { fill = true }) end
      end
    end
  end
  local ly = gy + rows * ch + 10
  local lx = PX + 12
  gg:circle(lx + 6, ly + 10, 6, { line_width = 2 }); txt(gg, lx + 18, ly, 'Wages', 'small')
  lx = lx + 18 + kit.width(sf, 'Wages') + 14
  gg:polygon({ lx, ly + 16, lx, ly + 3, lx + 12, ly + 10 }, { fill = true }); txt(gg, lx + 18, ly, 'End', 'small')
  lx = lx + 18 + kit.width(sf, 'End') + 14
  gg:rect(lx, ly + 2, 16, 16, { line_width = 4 }); txt(gg, lx + 24, ly, 'Today', 'small')
  ly = ly + 28
  local nxt = ((S.day - 1) // WEEK + 1) * WEEK + 1
  txt(gg, PX + 12, ly, 'Day ' .. S.day .. ' of ' .. R.DAYS .. ', ' .. math.max(0, R.DAYS - S.day) .. ' days left.', 'small')
  txt(gg, PX + 12, ly + 22, 'Next wages on day ' .. nxt .. ', ' .. R.weekly(S) .. ' credits.', 'small')
  return ly + 54
end

local function pop_credits(gg)
  local y = PY + 8
  txt(gg, PX + 12, y, 'Purse', 'medium')
  local cv = 0
  for g = 1, #D.GOODS do cv = cv + (S.cargo[g] or 0) * D.BASE[g] * 8 // 10 end
  local rows = { { 'Credits', S.cr }, { 'Cargo at usual prices', cv }, { 'Wages owed', -S.owed }, { 'Net worth', R.net_worth(S) } }
  y = y + 40
  for i, r in ipairs(rows) do
    txt(gg, PX + 12, y, r[1], 'small')
    local v = tostring(r[2])
    gg:text(PX + PW - 12 - kit.width(kit.font('small'), v), y, v, { font = kit.font('small') })
    y = y + 28
    if i == 3 then gg:line(PX + 12, y - 2, PX + PW - 12, y - 2, { line_width = 1 }); y = y + 4 end
  end
  y = y + 8
  txt(gg, PX + 12, y, 'Crew, a week', 'small'); y = y + 26
  for _k, i in ipairs(S.hired) do
    local cd = S.cands[i]
    txt(gg, PX + 24, y, cd.first .. ', ' .. D.ROLES[cd.role].name, 'small')
    local v = tostring(R.wage(cd))
    gg:text(PX + PW - 12 - kit.width(kit.font('small'), v), y, v, { font = kit.font('small') })
    y = y + 26
  end
  return y + 6
end

local function gauge2(gg, x, y, w, v, mx)
  gg:rect(x, y, w, 24, { line_width = 2 })
  local fw = (w - 8) * v // math.max(1, mx)
  if fw > 0 then gg:rect(x + 4, y + 4, fw, 16, { fill = true }) end
end

local function pop_fuel(gg)
  local y = PY + 8
  txt(gg, PX + 12, y, 'Fuel', 'medium')
  gauge2(gg, PX + 12, y + 36, PW - 24, S.fuel, R.fuel_max(S))
  txt(gg, PX + 12, y + 68, S.fuel .. ' of ' .. R.fuel_max(S) .. ' units. Refuel ' .. R.fuel_price(S) .. ' credits a unit.', 'small')
  y = y + 100
  txt(gg, PX + 12, y, 'Lanes from here', 'small'); y = y + 28
  for _k, b in ipairs(R.neighbours(S)) do
    local e = R.edge(S, S.loc, b)
    local c = R.fuel_cost(S, e)
    txt(gg, PX + 24, y, kit.short(S.map.sys[b].name, 16), 'small')
    gg:text(PX + 250, y, e.type, { font = kit.font('small') })
    local v = c .. (S.fuel >= c and '' or ' (short)')
    gg:text(PX + PW - 12 - kit.width(kit.font('small'), v), y, v, { font = kit.font('small') })
    y = y + 26
  end
  return y + 6
end

local function pop_hull(gg)
  local y = PY + 8
  txt(gg, PX + 12, y, 'Hull', 'medium')
  local mx = R.hull_max(S)
  local cw = math.min(48, (PW - 24) // mx - 6)
  for i = 1, mx do
    local x = PX + 12 + (i - 1) * (cw + 6)
    gg:rect(x, y + 38, cw, 40, { line_width = 2 })
    if i <= S.hull then gg:rect(x + 4, y + 42, cw - 8, 32, { fill = true }) end
  end
  txt(gg, PX + 12, y + 92, S.hull .. ' of ' .. mx .. ' points. Repairs ' .. R.repair_price(S) .. ' credits a point.', 'small')
  local msg = S.hull * 3 <= mx and 'Badly damaged. One more bad hit and crates start burning off the racks.' or 'Sound enough for the Rim.'
  local ny = para(gg, PX + 12, y + 120, msg, PW - 24, 3)
  return ny + 6
end

local function pop_hold(gg)
  local y = PY + 8
  local cap, used = R.hold_cap(S), R.hold_used(S)
  txt(gg, PX + 12, y, 'Hold, ' .. used .. ' of ' .. cap .. ' crates', 'medium')
  local per = 20
  local gy = y + 40
  for i = 1, cap do
    local c, r = (i - 1) % per, (i - 1) // per
    local x, yy = PX + 12 + c * 22, gy + r * 22
    gg:rect(x, yy, 18, 18, { line_width = 1 })
    if i <= used then gg:rect(x + 3, yy + 3, 12, 12, { fill = true }) end
  end
  y = gy + ((cap + per - 1) // per) * 22 + 10
  gg:line(PX + 12, y, PX + PW - 12, y, { line_width = 1 })
  y = y + 8
  local any = false
  local total = 0
  for g = 1, #D.GOODS do
    local q = S.cargo[g] or 0
    if q > 0 then
      any = true
      txt(gg, PX + 12, y, D.GOODS[g], 'small')
      local v = q .. ' crates, ' .. (q * R.sell_price(S, g)) .. ' here'
      if D.CONTRA[g] then
        local nx = PX + 20 + kit.width(kit.font('small'), 'Whiskey crates')
        contra_tag(gg, nx, y - 1, PX + PW - 20 - kit.width(kit.font('small'), '99 crates, 9999 here') - nx, 'small')
      end
      total = total + q * R.sell_price(S, g)
      gg:text(PX + PW - 12 - kit.width(kit.font('small'), v), y, v, { font = kit.font('small') })
      y = y + 26
    end
  end
  if not any then txt(gg, PX + 12, y, 'The hold is empty.', 'small'); y = y + 26
  else
    gg:line(PX + 12, y, PX + PW - 12, y, { line_width = 1 })
    txt(gg, PX + 12, y + 6, 'Worth here', 'small')
    local v = tostring(total)
    gg:text(PX + PW - 12 - kit.width(kit.font('small'), v), y + 6, v, { font = kit.font('small') })
    y = y + 32
    local hot = 0
    for g in pairs(D.CONTRA) do hot = hot + (S.cargo[g] or 0) end
    if hot > 0 then
      local w = contra_tag(gg, PX + 12, y, 0, 'small')
      txt(gg, PX + 18 + w, y + 2, 'Contraband. Marshals seize it.', 'small')
      y = y + 28
    end
  end
  return y + 4
end

local POPS = { pop_calendar, pop_credits, pop_fuel, pop_hull, pop_hold }

local function draw_pop(gg)
  local bx = S.bar and S.bar[S.pop]
  -- measure first by drawing off the page is not possible, so draw the white panel at a generous height
  gg:rect(PX, PY, PW, 700, { fill = true, color = 0 })
  local bottom = POPS[S.pop](gg)
  S.pop_bottom = bottom
  gg:rect(PX, PY, PW, bottom - PY, { line_width = 3 })
  A.bolts(gg, PX, PY, PW, bottom - PY, 6, 2)
  if bx then
    local cx = bx[1] + bx[2] // 2
    gg:polygon({ cx - 9, PY, cx + 9, PY, cx, PY - 9 }, { fill = true })
  end
end

------------------------------------------------------------------ host

local DRAW = { home = draw_home, creator = draw_creator, pick = draw_pick, ship = draw_ship, port = draw_port, market = draw_market,
               dock = draw_dock, fly = draw_fly, status = draw_status, episode = draw_episode, event = draw_event, ledger = draw_ledger, flight = draw_flight, story = draw_story, crew = draw_crew, look = draw_look, cantina = draw_cantina, combat = draw_combat }
local TAP = { home = tap_home, creator = tap_creator, pick = tap_pick, ship = tap_ship, port = tap_port, market = tap_market,
              dock = tap_dock, fly = tap_fly, status = tap_status, episode = tap_episode,
              event = tap_event, ledger = tap_ledger, flight = tap_flight, story = tap_story, crew = tap_crew, look = tap_look, cantina = tap_cantina, combat = tap_combat }
local BACK = { crew = 'port', look = 'crew', cantina = 'port', creator = 'home', pick = 'creator', ship = 'pick', market = 'port', dock = 'port', fly = 'port', status = 'port',
               port = 'home', ledger = 'home' }

------------------------------------------------------------------ redraws and taps
-- The host can lose a redraw that is asked for while it is busy with another one, which leaves the old
-- screen up while the game has moved on; the next tap then hits a button nobody saw. So:
--  * only a tap that did something asks for a redraw, never finger down or a move
--  * the request is repeated from a timer until a frame was drawn after it, and once more after that
--  * a tap is not acted on while a frame is owed, nor just after a new screen was drawn (GUARD ms)
--  * the game is saved from a timer once the frame is out, not before it
local GUARD, OWED_MAX = 400, 3000
local V = { asked = 0, drawn = 0, asked_at = 0, drawn_at = 0, dirty = false, changed = false, ignored = 0 }
local function invalidate() pcall(function() ctx:invalidate() end) end
local function place()     -- what the player is looking at
  return table.concat({ S.screen or '', tostring(S.pop), kit.modal() and 'box' or '', S.story and S.story.page or 0, S.ep and (S.ep.stage or '') .. (S.ep.page or 0) or '',
    S.ev and S.ev.stage or '' }, '/')
end
local function flush()
  if V.dirty then V.dirty = false; if S.cap and S.screen ~= 'home' then pcall(save) end end
end
local function refresh(changed)
  V.asked = V.asked + 1
  V.asked_at = kit.now_ms() or 0
  V.changed = changed
  local n, tries, extra = V.asked, 0, 0
  invalidate()
  local function again()
    if n ~= V.asked then return end          -- a newer request has its own timer
    tries = tries + 1
    if V.drawn >= n then
      extra = extra + 1
      invalidate()                           -- a frame drawn while the panel was busy may not have shown
      if extra == 1 then pcall(flush) end
      if extra < 2 and changed then pcall(function() ctx:after(700, again) end) end
    elseif tries < 12 then
      invalidate()
      pcall(function() ctx:after(80, again) end)
    end
  end
  if not pcall(function() ctx:after(60, again) end) then flush() end
end
-- true when a tap now would land on a screen the player may not have seen yet
local function too_early()
  local t = kit.now_ms()
  if not t then return false end
  if V.drawn < V.asked then return t - V.asked_at < OWED_MAX and t >= V.asked_at end
  return V.changed and t >= V.drawn_at and t - V.drawn_at < GUARD
end

function on_draw(c, gg)
  if not gg then return end
  local owed = V.asked
  PG.init(c); PG.begin(); A.SP.begin()
  local ok, e = pcall(function()
    gg:clear(0)
    local f = DRAW[S.screen] or draw_home
    f(gg)
    C.chrome(gg, S.screen == 'home' and C.pick(home_seed()) or SH())
    if S.pop and S.started and GAME_SCREENS[S.screen] then draw_pop(gg) end
    if kit.modal() then kit.draw_modal(gg) end
    if ERR then gg:text(12, H - 26, kit.short('ERR ' .. ERR, 48), { font = kit.font('small') }) end
  end)
  if not ok then DRAWERR = tostring(e); pcall(function() gg:text(8, H - 60, kit.short('draw ERR ' .. tostring(e), 46)) end) end
  PG.sweep(); A.SP.sweep()
  if V.drawn < owed then V.drawn = owed; V.drawn_at = kit.now_ms() or 0 end
end

local function go_back()
  if S.pop then S.pop = nil; return true end
  if S.screen == 'story' then if S.story and S.story.page > 1 then S.story.page = S.story.page - 1 end return true end
  if S.screen == 'event' or S.screen == 'flight' or S.screen == 'combat' or S.screen == 'episode' then return true end
  local b = BACK[S.screen]
  if not b then return false end
  S.screen = b
  S.note = (b == 'port') and nil or S.note
  return true
end

local function bar_hit(x, y)
  if not (S.started and GAME_SCREENS[S.screen] and S.bar) or y < 4 or y > 62 then return nil end
  for k = 1, 5 do
    local r = S.bar[k]
    if r and x >= r[1] and x < r[1] + r[2] and y >= r[3] and y < r[3] + r[4] then return k end
  end
  return nil
end

local function tap(x, y)
  if kit.tap_modal(x, y) then return end
  local hit = bar_hit(x, y)
  if hit then S.pop = (S.pop ~= hit) and hit or nil; return end
  if S.pop then
    if y > PY and y < (S.pop_bottom or 0) then return end
    S.pop = nil
    return
  end
  local f = TAP[S.screen] or tap_home
  f(x, y)
end

function on_input(c, ev)
  if type(ev) ~= 'table' then return false end
  local acted, handled = false, true
  local before = place()
  local ok, e = pcall(function()
    if ev.type == 'pointer' then
      if ev.phase ~= 'up' then return end
      if too_early() then V.ignored = V.ignored + 1; if V.drawn < V.asked then invalidate() end return end
      flush()
      acted = true
      tap(ev.x or 0, ev.y or 0)
    elseif ev.type == 'key' and ev.key == 'back' then
      if ev.phase ~= 'up' and ev.phase ~= nil then return end
      if too_early() then return end
      flush()
      acted = true
      if kit.modal() then if kit.modal().cancel then kit.modal().cancel() end
      elseif not go_back() then handled = false; acted = false end
    end
  end)
  if not ok then ERR = tostring(e); acted = true elseif acted then ERR = nil end
  if S.alert and not kit.modal() then kit.show({ title = 'Ariati tow', lines = { S.alert }, rows = { { { 'OK', kit.close } } }, cancel = kit.close }); S.alert = nil; acted = true end
  if acted then V.dirty = true; refresh(place() ~= before) end
  return handled
end

function on_load(c)
  PG.init(c)
  local ok, e = pcall(function() build(1) end)
  if not ok then ERR = tostring(e) end
end

function on_leave() V.dirty = false; if S.cap and S.screen ~= 'home' then pcall(save) end end

if rawget(_G, '__TEST') then
  __TEST.api = { V = V, PG = PG, K = K, C = C, SH = SH, ST = ST, A = A, S = S, G = G, D = D, R = R, build = build, tap = tap, load = load, save = save, hex = hex, kit = kit }
end
