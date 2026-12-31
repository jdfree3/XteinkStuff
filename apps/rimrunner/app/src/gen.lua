-- Seeded generation for Rim Runner. Integer arithmetic stays below 2^31 so a 32 bit Lua gives
-- the same results as a 64 bit one (Wichmann Hill style generator on three small moduli).
local D = require('data')
local G = {}

function G.rng(seed)
  seed = math.floor(seed) % 1073741789
  local x = seed % 30268 + 1
  local y = (seed // 30268) % 30306 + 1
  local z = (seed % 30322 + seed // 977) % 30322 + 1
  local r = {}
  function r.next()
    x = 171 * x % 30269; y = 172 * y % 30307; z = 170 * z % 30323
    return x * 30307 + y + z * 29
  end
  for _i = 1, 6 do r.next() end
  function r.int(n) return r.next() % n end
  function r.range(a, b) return a + r.int(b - a + 1) end
  function r.pick(t) return t[r.int(#t) + 1] end
  function r.chance(p) return r.int(100) < p end
  function r.shuffle(t)
    for i = #t, 2, -1 do
      local j = r.int(i) + 1
      t[i], t[j] = t[j], t[i]
    end
    return t
  end
  return r
end

-- a sub stream of the run seed
function G.stream(seed, k) return G.rng((seed * 31 + k * 7919) % 1073741789) end

local function stat_total(st) local t = 0 for i = 1, 6 do t = t + st[i] end return t end
G.stat_total = stat_total

local function backstory(r, origin)
  local o = D.ORIGINS[origin]
  return r.pick(o.homes) .. ' ' .. r.pick(D.GOALS)
end
G.backstory = backstory

-- how many hairs, beards, coats and extras there are. Set 1 is what runs started before 0.20.0 had: their
-- crew is made again from the seed, so they keep it. Every set takes the same number of random draws.
local LOOKS = { { 6, 6, 6, 6 }, { 16, 11, 11, 16 } }
G.LOOKS = #LOOKS
G.looks = #LOOKS
-- set: which row to pick from, when it is not the run's own
function G.look(r, set)
  local n = LOOKS[set or G.looks] or LOOKS[#LOOKS]
  return { face = r.range(1, 6), hair = r.range(1, n[1]), beard = r.chance(45) and r.range(2, n[2]) or 1,
           coat = r.range(1, n[3]), prop = r.chance(55) and r.range(2, n[4]) or 1, eyes = r.range(1, 3), mouth = r.range(1, 3) }
end

function G.name(r)
  return r.pick(D.FIRST), r.pick(D.LAST)
end

-- Captain defaults for a seed
function G.captain(seed, rolls)
  local r = G.stream(seed, 1)
  for _i = 1, (rolls or 0) * 3 do r.next() end
  local f, l = G.name(r)
  local c = { first = f, last = l, bg = 1, look = G.look(r), extra = { 0, 0, 0, 0, 0, 0 }, pts = 4 }
  c.look.beard = c.look.beard
  return c
end

function G.captain_stats(c)
  local st = { 3, 3, 3, 3, 3, 3 }
  for _k, i in ipairs(D.CAP_BG[c.bg].bonus) do st[i] = st[i] + 1 end
  for i = 1, 6 do st[i] = st[i] + c.extra[i] end
  return st
end

function G.captain_story(seed, c)
  local r = G.stream(seed, 5 + c.bg)
  return backstory(r, D.CAP_BG[c.bg].origin)
end

-- six candidates, at least four different roles, balanced by a point budget
local function make_cand(r, role_i, id, used)
  local role = D.ROLES[role_i]
  local f, l
  repeat f, l = G.name(r) until not used[f]
  used[f] = true
  local st = {}
  for s = 1, 6 do st[s] = r.range(2, 4) end
  st[role.pri] = r.range(5, 7)
  st[role.sec] = r.range(4, 6)
  local q = r.pick(D.QUIRKS)
  local origin = r.range(1, #D.ORIGINS)
  local wage = role.wage + (stat_total(st) - 22)
  return { id = id, first = f, last = l, role = role_i, stats = st, quirk = q, origin = origin,
           story = backstory(r, origin), wage = wage, look = G.look(r) }
end

function G.candidates(seed)
  local r = G.stream(seed, 2)
  local order = r.shuffle({ 1, 2, 3, 4, 5, 6 })
  local roles = { order[1], order[2], order[3], order[4] }
  for _i = 1, 2 do roles[#roles + 1] = r.range(1, 6) end
  r.shuffle(roles)
  local used, out = {}, {}
  for i = 1, 6 do out[i] = make_cand(r, roles[i], i, used) end
  return out
end

-- a recruit met through an episode: the k-th extra person of the run, with a given role
function G.recruit(seed, k, role_i, cands, capname)
  local used = {}
  if capname then used[capname] = true end
  for _k, c in ipairs(cands) do used[c.first] = true end
  return make_cand(G.stream(seed, 300 + k), role_i, #cands + 1, used)
end

function G.ship(seed)
  local r = G.stream(seed, 3)
  return { name = r.pick(D.SHIPS), shape = r.range(1, 3), mark = r.range(1, 4), pattern = r.range(1, 3),
           cargo = r.range(8, 12), fuel = r.range(80, 110), hull = r.range(8, 12), serial = r.range(100, 999) }
end

-- the three hulls offered at the start, one of each class, named from the seed
local CLASSES = {
  { cls = 'Hauler', shape = 1, cargo = 12, fuel = 84, hull = 9, says = 'A deep hold for the price of a thin hull.' },
  { cls = 'Runner', shape = 3, cargo = 9, fuel = 104, hull = 9, says = 'Long tanks for long lanes and a short hold.' },
  { cls = 'Bulwark', shape = 2, cargo = 9, fuel = 84, hull = 12, says = 'Heavy plating that shrugs off raider fire.' },
}
function G.ships(seed)
  local r = G.stream(seed, 4)
  local out, used = {}, {}
  for i, k in ipairs(CLASSES) do
    local name
    repeat name = r.pick(D.SHIPS) until not used[name]
    used[name] = true
    out[i] = { name = name, cls = k.cls, says = k.says, shape = k.shape, mark = r.range(1, 4), pattern = r.range(1, 3),
               cargo = k.cargo, fuel = k.fuel + r.range(0, 6), hull = k.hull, serial = r.range(100, 999) }
  end
  return out
end

------------------------------------------------------------------ map

local MW, MH = 436, 380
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function ccw(ax, ay, bx, by, cx, cy) return (cy - ay) * (bx - ax) > (by - ay) * (cx - ax) end
local function cross(a, b, c, d)
  if a == c or a == d or b == c or b == d then return false end
  return ccw(a.x, a.y, c.x, c.y, d.x, d.y) ~= ccw(b.x, b.y, c.x, c.y, d.x, d.y)
     and ccw(a.x, a.y, b.x, b.y, c.x, c.y) ~= ccw(a.x, a.y, b.x, b.y, d.x, d.y)
end

local function bfs(sys, from)
  local dst = { [from] = 0 }
  local q, qi = { from }, 1
  while qi <= #q do
    local u = q[qi]; qi = qi + 1
    for _k, v in ipairs(sys[u].adj) do
      if not dst[v] then dst[v] = dst[u] + 1; q[#q + 1] = v end
    end
  end
  return dst
end
G.bfs = bfs

local function try_map(seed, attempt)
  local r = G.stream(seed + attempt * 977, 4)
  local n = r.range(12, 16)
  local sys, tries = {}, 0
  while #sys < n and tries < 4000 do
    tries = tries + 1
    local p = { x = 24 + r.int(MW - 48), y = 36 + r.int(MH - 70) }
    local ok = true
    for _k, q in ipairs(sys) do if dist(p, q) < 66 then ok = false; break end end
    if ok then sys[#sys + 1] = p end
  end
  if #sys < 12 then return nil end
  -- home: nearest the bottom left corner
  local home, best = 1, 1e9
  for i, p in ipairs(sys) do
    local d = p.x + (MH - p.y)
    if d < best then best, home = d, i end
  end
  for _i, p in ipairs(sys) do p.adj = {} end
  local edges = {}
  local function link(a, b)
    for _k, v in ipairs(sys[a].adj) do if v == b then return false end end
    sys[a].adj[#sys[a].adj + 1] = b; sys[b].adj[#sys[b].adj + 1] = a
    edges[#edges + 1] = { a = a, b = b, d = dist(sys[a], sys[b]) }
    return true
  end
  -- Prim spanning tree
  local inT = { [home] = true }
  local cnt = 1
  while cnt < #sys do
    local ba, bb, bd = nil, nil, 1e9
    for a in pairs(inT) do
      for b = 1, #sys do
        if not inT[b] then
          local d = dist(sys[a], sys[b])
          if d < bd then bd, ba, bb = d, a, b end
        end
      end
    end
    if bd > 215 then return nil end
    link(ba, bb); inT[bb] = true; cnt = cnt + 1
  end
  -- extra links so the map has loops
  local cand = {}
  for a = 1, #sys do
    for b = a + 1, #sys do
      local d = dist(sys[a], sys[b])
      if d < 135 then cand[#cand + 1] = { a = a, b = b, d = d + r.int(40) } end
    end
  end
  table.sort(cand, function(p, q) return p.d < q.d end)
  local extra, want = 0, r.range(3, 5)
  for _k, e in ipairs(cand) do
    if extra >= want then break end
    local dup = false
    for _j, v in ipairs(sys[e.a].adj) do if v == e.b then dup = true end end
    if not dup then
      local clear = true
      for _j, ed in ipairs(edges) do if cross(sys[e.a], sys[e.b], sys[ed.a], sys[ed.b]) then clear = false; break end end
      if clear and link(e.a, e.b) then extra = extra + 1 end
    end
  end
  -- home needs at least three neighbours
  while #sys[home].adj < 3 do
    local bi, bd = nil, 1e9
    for b = 1, #sys do
      if b ~= home then
        local dup = false
        for _j, v in ipairs(sys[home].adj) do if v == b then dup = true end end
        local d = dist(sys[home], sys[b])
        if not dup and d < bd then bd, bi = d, b end
      end
    end
    if not bi or bd > 175 then return nil end
    link(home, bi)
  end
  -- kinds
  local order = {}
  for i = 1, #sys do order[i] = i end
  r.shuffle(order)
  local kinds = {}
  for i = 1, #sys do kinds[i] = 'rock' end
  kinds[home] = 'hub'
  local hubs, towns = 1, 0
  for _k, i in ipairs(order) do
    if i ~= home then
      if hubs < 2 and dist(sys[i], sys[home]) > 150 then kinds[i] = 'hub'; hubs = hubs + 1
      elseif towns < 6 then kinds[i] = 'town'; towns = towns + 1 end
    end
  end
  if hubs < 2 then for _k, i in ipairs(order) do if kinds[i] ~= 'hub' and hubs < 2 then kinds[i] = 'hub'; hubs = hubs + 1 end end end
  -- names, faction, goods
  local usedn = {}
  for i, p in ipairs(sys) do
    local nm
    repeat local a, _sp, b = r.pick(D.SYS_A), r.chance(50), r.pick(D.SYS_B); nm = a .. (b:sub(1, 1):match('%u') and ' ' or '') .. b until not usedn[nm]
    usedn[nm] = true
    p.name, p.kind, p.faction = nm, kinds[i], r.range(1, 3)
    p.makes = r.range(1, #D.GOODS)
    repeat p.needs = r.range(1, #D.GOODS) until p.needs ~= p.makes
  end
  sys[home].name = sys[home].name
  -- route types and risk
  local hd = bfs(sys, home)
  for _i, e in ipairs(edges) do
    local near = math.min(hd[e.a], hd[e.b])
    e.jumps = math.max(1, math.min(3, math.ceil(e.d / 75)))
    if kinds[e.a] == 'hub' or kinds[e.b] == 'hub' or r.chance(35) then e.type = 'patrol' else e.type = 'plain' end
    if near >= 2 and r.chance(30) and e.type ~= 'patrol' then e.type = 'raider' end
    local risk = e.type == 'patrol' and r.range(1, 2) or (e.type == 'raider' and r.range(4, 5) or r.range(2, 3))
    if near < 1 then risk = math.min(risk, 2) end
    e.risk = risk
    e.storm = false
  end
  local storms, tries2 = 0, 0
  while storms < 2 and tries2 < 40 do
    tries2 = tries2 + 1
    local e = edges[r.range(1, #edges)]
    if not e.storm and math.min(hd[e.a], hd[e.b]) >= 2 then e.storm = true; storms = storms + 1 end
  end
  -- known at the start: home and its four nearest by route
  local ordered = {}
  for i = 1, #sys do if i ~= home then ordered[#ordered + 1] = i end end
  table.sort(ordered, function(a, b)
    if hd[a] ~= hd[b] then return hd[a] < hd[b] end
    return dist(sys[a], sys[home]) < dist(sys[b], sys[home])
  end)
  local known = { [home] = true }
  for k = 1, math.min(4, #ordered) do known[ordered[k]] = true end
  return { sys = sys, edges = edges, home = home, known = known, seed = seed, attempt = attempt }
end

-- a trade pair: a producer and a buyer of the same good within two jumps of each other, near home
local function has_trade(m)
  local hd = bfs(m.sys, m.home)
  for a = 1, #m.sys do
    if hd[a] <= 2 then
      local ad = bfs(m.sys, a)
      for b = 1, #m.sys do
        if b ~= a and ad[b] and ad[b] <= 2 and m.sys[a].makes == m.sys[b].needs then return true end
      end
    end
  end
  return false
end

function G.validate(m)
  if not m then return false, 'nil' end
  local hd = bfs(m.sys, m.home)
  for i = 1, #m.sys do if not hd[i] then return false, 'unreachable' end end
  if #m.sys[m.home].adj < 3 then return false, 'home degree' end
  if not has_trade(m) then return false, 'no trade pair' end
  return true
end

-- map expansion: a new system near an anchor, linked to it. kind 1 old gate, 2 hidden settlement, 3 cache.
-- k counts additions in the run, so the same save always rebuilds the same map.
function G.add_system(m, seed, k, anchor, kind)
  local r = G.stream(seed, 7000 + k * 13 + anchor)
  local a = m.sys[anchor]
  if not a then return nil end
  local p
  for _t = 1, 80 do
    local ang = r.int(628) / 100
    local rad = 70 + r.int(60)
    local q = { x = math.floor(a.x + math.cos(ang) * rad), y = math.floor(a.y + math.sin(ang) * rad) }
    if q.x >= 24 and q.x <= MW - 24 and q.y >= 36 and q.y <= MH - 34 then
      local ok = true
      for _k, o in ipairs(m.sys) do if dist(q, o) < 62 then ok = false; break end end
      if ok then for _k, ed in ipairs(m.edges) do if ed.a ~= anchor and ed.b ~= anchor and cross(a, q, m.sys[ed.a], m.sys[ed.b]) then ok = false; break end end end
      if ok then p = q; break end
    end
  end
  if not p then return nil end
  local usedn = {}
  for _k, o in ipairs(m.sys) do usedn[o.name] = true end
  local nm
  repeat local x, _sp, y = r.pick(D.SYS_A), r.chance(50), r.pick(D.SYS_B); nm = x .. (y:sub(1, 1):match('%u') and ' ' or '') .. y until not usedn[nm]
  p.name, p.kind, p.faction = nm, kind == 2 and 'town' or 'rock', r.range(1, 3)
  p.makes = r.range(1, #D.GOODS)
  repeat p.needs = r.range(1, #D.GOODS) until p.needs ~= p.makes
  p.adj = { anchor }
  p.extra = kind
  m.sys[#m.sys + 1] = p
  local i = #m.sys
  a.adj[#a.adj + 1] = i
  local d = dist(a, p)
  local e = { a = anchor, b = i, d = d, jumps = math.max(1, math.min(3, math.ceil(d / 75))), storm = false }
  e.type = kind == 3 and 'raider' or 'plain'
  e.risk = kind == 3 and r.range(3, 4) or r.range(2, 3)
  m.edges[#m.edges + 1] = e
  return i
end

function G.map(seed)
  for attempt = 0, 40 do
    local m = try_map(seed, attempt)
    if m and G.validate(m) then return m end
  end
  return nil
end

return G
