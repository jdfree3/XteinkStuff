-- Topple Buddies for XTOS Licorice, API 2.0 (uses tools/gamekit).
--
-- Dominoes stand on a grid. Link them into one chain from the start domino (triangle) to the end
-- domino (square) through every domino once. A link runs up, down, left or right to the nearest
-- domino on that side. A ring pip means the chain goes straight through; a dot means it turns.
-- Push knocks the chain over: fallen dominoes turn black, so the result reads in one refresh.
--
-- Puzzles come from banks made offline (gen/make_bank.js, the same engine as the web version):
-- each line is n*n grid characters ('.', 'o', 'S', 'E', 'i' straight, 't' turn) and n*n solution
-- characters (u r d l: the way to the next domino, 'e' at the end). Every puzzle has one solution
-- that a logic solver reaches without guessing.

local W, H = kit.W, kit.H
local LEVELS = {
  { key = 'easy', file = '6x6-easy.txt', label = 'Easy', size = '6 by 6' },
  { key = 'medium', file = '7x7-medium.txt', label = 'Medium', size = '7 by 7' },
  { key = 'hard', file = '8x8-hard.txt', label = 'Hard', size = '8 by 8' },
}
local DR, DC = { -1, 0, 1, 0 }, { 0, 1, 0, -1 }
local DIRCH = { u = 1, r = 2, d = 3, l = 4 }
local MONTHS = { 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec' }
local BOARD_Y, BOARD_W = 78, 448
local BTN_Y, BTN_H = 720, 64

local banks = {}          -- file -> { file, count, stride }
local screen = 'menu'     -- 'menu', 'game', 'rules'
local P = nil             -- the puzzle
local links = {}          -- edge -> true
local undo_stack = {}
local sel, fallen, hi_v, hi_e = nil, nil, {}, {}
local msg = nil
local G = nil             -- the game: { lvl, idx, day, el, hints, done }
local at, best, count = {}, {}, {}
local daily_done = -1
local last_ms = nil
local anim = nil         -- the win sequence: { k = buddies fallen so far, step = 1 }
local ANIM_MS = 200      -- between buddies; e-ink partial refresh takes about a fifth to a quarter second
local ERR = nil

------------------------------------------------------------------ data

local function open_text(name)
  local Pk = ctx.package
  if not Pk then return nil end
  local ok, r = pcall(function() return Pk:open_text(name, { max_line_bytes = 512 }) end)
  if ok and r ~= nil and type(r) ~= 'string' then return r end
  return nil
end

local function load_banks()
  banks = {}
  local r = open_text('banks.tsv')
  if not r then return end
  while true do
    local ok, line = pcall(function() return r:read_line() end)
    if not ok or line == nil then break end
    local file, cnt, stride = line:match('^([^\t]+)\t(%d+)\t(%d+)')
    if file and tonumber(cnt) > 0 then banks[file] = { file = file, count = tonumber(cnt), stride = tonumber(stride) } end
  end
  pcall(function() r:close() end)
end

local function read_line(b, n)
  local r = open_text(b.file)
  if not r then return nil end
  local line
  pcall(function()
    if b.stride > 0 then r:seek((n - 1) * b.stride); line = r:read_line()
    else for _k = 1, n do line = r:read_line() end end
  end)
  pcall(function() r:close() end)
  return line
end

local function level_of(key)
  for _k, L in ipairs(LEVELS) do if L.key == key then return L end end
  return LEVELS[2]
end

-- a bank line -> { n, cells, at, kind, S, E, adj, edges, sol, path }
local function parse(line)
  if type(line) ~= 'string' then return nil end
  line = line:gsub('%s+$', '')
  local n = math.floor(math.sqrt(#line / 2) + 0.5)
  if n < 4 or 2 * n * n ~= #line then return nil end
  local p = { n = n, cells = {}, at = {}, kind = {}, adj = {}, edges = {}, sol = {} }
  for i = 0, n * n - 1 do
    local ch = line:sub(i + 1, i + 1)
    if ch ~= '.' then
      local v = #p.cells + 1
      p.cells[v] = i; p.at[i] = v
      p.kind[v] = (ch == 'S' and 'S') or (ch == 'E' and 'E') or (ch == 'i' and 1) or (ch == 't' and 2) or 0
      if ch == 'S' then p.S = v elseif ch == 'E' then p.E = v end
      p.adj[v] = { 0, 0, 0, 0 }
    end
  end
  for v, i in ipairs(p.cells) do
    for _k, d in ipairs({ 2, 3 }) do
      local r, c = i // n + DR[d], i % n + DC[d]
      while r >= 0 and r < n and c >= 0 and c < n do
        local w = p.at[r * n + c]
        if w then
          local e = #p.edges + 1
          p.edges[e] = { a = v, b = w, dir = d }
          p.adj[v][d] = e; p.adj[w][(d + 1) % 4 + 1] = e
          break
        end
        r, c = r + DR[d], c + DC[d]
      end
    end
  end
  for v, i in ipairs(p.cells) do
    local d = DIRCH[line:sub(n * n + i + 1, n * n + i + 1)]
    if d and p.adj[v][d] > 0 then p.sol[p.adj[v][d]] = true end
  end
  if not p.S or not p.E then return nil end
  -- the solution's order, start to end
  p.path = { p.S }
  local prev, cur = 0, p.S
  while #p.path < #p.cells do
    local nxt = nil
    for d = 1, 4 do
      local e = p.adj[cur][d]
      if e > 0 and p.sol[e] then
        local w = p.edges[e].a == cur and p.edges[e].b or p.edges[e].a
        if w ~= prev then nxt = w end
      end
    end
    if not nxt then break end
    prev, cur = cur, nxt
    p.path[#p.path + 1] = cur
  end
  return p
end

local function other(e, v) local x = P.edges[e]; return x.a == v and x.b or x.a end
local function edge_between(a, b)
  for d = 1, 4 do local e = P.adj[a][d]; if e > 0 and other(e, a) == b then return e end end
  return nil
end
local function need(v) return (v == P.S or v == P.E) and 1 or 2 end
local function links_at(v)
  local k = 0
  for d = 1, 4 do local e = P.adj[v][d]; if e > 0 and links[e] then k = k + 1 end end
  return k
end
local function options_at(v)
  local k = 0
  for d = 1, 4 do if P.adj[v][d] > 0 then k = k + 1 end end
  return k
end
local function link_count() local k = 0; for _e in pairs(links) do k = k + 1 end; return k end

------------------------------------------------------------------ logic (hints)
-- st: edge -> 0 unknown, 1 link, 2 cut

local function patterns(st, v)
  local out, mk = {}, P.kind[v]
  for m = 0, 15 do
    local ok, k = true, 0
    for d = 1, 4 do
      local e, on = P.adj[v][d], (m >> (d - 1)) & 1
      if on == 1 then
        k = k + 1
        if e == 0 or st[e] == 2 then ok = false end
      elseif e > 0 and st[e] == 1 then ok = false end
    end
    if ok and k == need(v) then
      local straight = (m == 5 or m == 10)
      if not ((mk == 1 and not straight) or (mk == 2 and straight)) then out[#out + 1] = m end
    end
  end
  return out
end

local function node_step(st, v)
  local pats = patterns(st, v)
  if #pats == 0 then return nil end
  local ch = {}
  for d = 1, 4 do
    local e = P.adj[v][d]
    if e > 0 and st[e] == 0 then
      local all, none = true, true
      for _k, m in ipairs(pats) do
        if (m >> (d - 1)) & 1 == 1 then none = false else all = false end
      end
      if all then ch[#ch + 1] = { e, 1 } elseif none then ch[#ch + 1] = { e, 2 } end
    end
  end
  return ch
end

-- a link that would close a loop, or join start to end too early: cut it. nil on contradiction.
local function edge_step(st)
  local N = #P.cells
  local par, size = {}, {}
  for v = 1, N do par[v] = v; size[v] = 1 end
  local function find(x)
    while par[x] ~= x do par[x] = par[par[x]]; x = par[x] end
    return x
  end
  for e, x in ipairs(P.edges) do
    if st[e] == 1 then
      local a, b = find(x.a), find(x.b)
      if a == b then return nil end
      par[a] = b; size[b] = size[b] + size[a]
    end
  end
  local fs, fe = find(P.S), find(P.E)
  if fs == fe and size[fs] < N then return nil end
  for e, x in ipairs(P.edges) do
    if st[e] == 0 then
      local a, b = find(x.a), find(x.b)
      if a == b then return e end
      if ((a == fs and b == fe) or (a == fe and b == fs)) and size[a] + size[b] < N then return e end
    end
  end
  return 0
end

-- the next link logic gives from st (mutated: cuts are filled in): e, v, why
local function next_link(st)
  for _guard = 1, 400 do
    local changed = false
    for v = 1, #P.cells do
      local ch = node_step(st, v)
      if not ch then return nil end
      for _k, c in ipairs(ch) do
        if c[2] == 1 then return c[1], v, (P.kind[v] == 1 or P.kind[v] == 2) and P.kind[v] or 'deg' end
        st[c[1]] = 2; changed = true
      end
    end
    local e = edge_step(st)
    while e and e > 0 do st[e] = 2; changed = true; e = edge_step(st) end
    if not e then return nil end
    if not changed then return nil end
  end
  return nil
end

------------------------------------------------------------------ time, dates, storage

local function day_now()
  local ok, t = pcall(function() return ctx.clock:now() end)
  if ok and type(t) == 'table' then
    local s = tonumber(t.local_sec) or tonumber(t.epoch_sec)
    if s then return s // 86400 end
  end
  return 0
end
local function date_label(z)
  z = z + 719468
  local era = z // 146097
  local doe = z - era * 146097
  local yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
  local doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
  local mp = (5 * doy + 2) // 153
  local d = doy - (153 * mp + 2) // 5 + 1
  local m = mp < 10 and mp + 3 or mp - 9
  return MONTHS[m] .. ' ' .. d
end
local function fmt(ms)
  local s = (ms or 0) // 1000
  return string.format('%d:%02d', s // 60, s % 60)
end
local function tick_time()
  local t = kit.now_ms()
  if t and last_ms and G and not G.done then
    local d = t - last_ms
    if d > 0 and d < 180000 then G.el = G.el + d end
  end
  last_ms = t
end

local function save()
  local t = {}
  if G and P then
    local s = {}
    for e = 1, #P.edges do s[e] = links[e] and '1' or '0' end
    t[#t + 1] = 'lvl=' .. G.lvl; t[#t + 1] = 'idx=' .. G.idx; t[#t + 1] = 'day=' .. (G.day or -1)
    t[#t + 1] = 'el=' .. G.el; t[#t + 1] = 'hints=' .. G.hints; t[#t + 1] = 'done=' .. (G.done and 1 or 0)
    t[#t + 1] = 'links=' .. table.concat(s)
  end
  for _k, L in ipairs(LEVELS) do
    t[#t + 1] = 'at_' .. L.key .. '=' .. (at[L.key] or 1)
    if best[L.key] then t[#t + 1] = 'best_' .. L.key .. '=' .. best[L.key] end
    t[#t + 1] = 'count_' .. L.key .. '=' .. (count[L.key] or 0)
  end
  t[#t + 1] = 'daily_done=' .. daily_done
  kit.write('topple.txt', table.concat(t, '\n'))
end

------------------------------------------------------------------ games

local function open_game(lvl, idx, day, keep)
  local L = level_of(lvl)
  local b = banks[L.file]
  if not b then ERR = 'no puzzles for ' .. L.label; return false end
  idx = (idx - 1) % b.count + 1
  local p = parse(read_line(b, idx))
  if not p then ERR = 'could not read puzzle ' .. idx; return false end
  P = p
  G = { lvl = L.key, idx = idx, day = day, el = 0, hints = 0, done = false }
  links, undo_stack, sel, fallen, hi_v, hi_e, msg = {}, {}, nil, nil, {}, {}, nil
  anim = nil
  if keep then
    G.el, G.hints, G.done = keep.el or 0, keep.hints or 0, keep.done or false
    local s = keep.links or ''
    if #s == #P.edges then for e = 1, #P.edges do if s:sub(e, e) == '1' then links[e] = true end end end
    if G.done then fallen = P.path end
  end
  pcall(function() ctx:invalidate('full') end)
  return true
end

local function start_level(key)
  if open_game(key, at[key] or 1, nil) then screen = 'game'; msg = 'Tap a buddy to see who it can reach.' end
  save()
end
local function start_daily()
  local day = day_now()
  local b = banks[level_of('medium').file]
  if not b then return end
  if open_game('medium', day % b.count + 1, day) then screen = 'game'; msg = 'Daily table for ' .. date_label(day) .. '.' end
  save()
end

local function is_solved()
  for e = 1, #P.edges do if (links[e] or false) ~= (P.sol[e] or false) then return false end end
  return true
end

-- the win sequence: buddies fall in chain order, one per frame
local function anim_step()
  if not anim then return end
  anim.k = anim.k + anim.step
  if anim.k >= #P.path then
    anim = nil
    pcall(function() ctx:invalidate('full') end)
    return
  end
  local ok = pcall(function() ctx:after(ANIM_MS, anim_step) end)
  if not ok then anim = nil end
  kit.refresh()
end
local function start_anim()
  anim = { k = 0, step = 1 }
  local ok = pcall(function() ctx:after(ANIM_MS, anim_step) end)
  if not ok then anim = nil end
end
local function skip_anim()
  if not anim then return false end
  anim = nil
  pcall(function() ctx:invalidate('full') end)
  return true
end

local function after_change()
  fallen = nil
  if is_solved() then
    G.done = true; sel = nil; hi_v, hi_e = {}, {}
    fallen = P.path
    start_anim()
    if G.day then daily_done = G.day
    else
      count[G.lvl] = (count[G.lvl] or 0) + 1
      at[G.lvl] = G.idx + 1
      if G.hints == 0 and (not best[G.lvl] or G.el < best[G.lvl]) then best[G.lvl] = G.el end
    end
  end
  kit.moved()
  save()
end

local function sel_text(v)
  local k, o, have, nd = P.kind[v], options_at(v), links_at(v), need(v)
  local s
  if k == 'S' then s = "I'm the start! I need 1 friend"
  elseif k == 'E' then s = "I'm the end! I need 1 friend"
  elseif k == 1 then s = 'I go straight through, so my 2 friends sit across from each other'
  elseif k == 2 then s = 'I turn a corner, so my 2 friends sit around a bend'
  else s = 'Hi! I need 2 friends' end
  s = s .. ', and I can reach ' .. o .. '.'
  if have >= nd then s = s .. ' I have all my friends now!'
  elseif have > 0 then s = s .. ' I have ' .. have .. ' so far.'
  else s = s .. ' Tap one to hold hands.' end
  return s
end

local function toggle(e)
  undo_stack[#undo_stack + 1] = { { e, links[e] or false } }
  links[e] = (not links[e]) or nil
  hi_v, hi_e = {}, {}
  after_change()
end

local function undo()
  if not G or G.done then return end
  local u = table.remove(undo_stack)
  if not u then msg = 'Nothing to undo.'; return end
  for _k, c in ipairs(u) do links[c[1]] = c[2] or nil end
  fallen, hi_v, hi_e = nil, {}, {}
  msg = 'Undone.'
  save()
end

-- clear every link (one undo step brings them all back); time and hints carry on
local function reset_board()
  if not G or G.done then return end
  local u = {}
  for e in pairs(links) do u[#u + 1] = { e, true } end
  sel, fallen, hi_v, hi_e = nil, nil, {}, {}
  if #u == 0 then msg = 'Nothing to reset yet.'; return end
  undo_stack[#undo_stack + 1] = u
  links = {}
  msg = 'Board cleared. Undo brings it all back.'
  kit.moved()
  save()
end

local function push()
  if not G or G.done then return end
  if fallen then fallen = nil; msg = 'Stood back up.'; return end
  sel, hi_v, hi_e = nil, {}, {}
  local order, prev, cur, fork = { P.S }, 0, P.S, false
  local seen = { [P.S] = true }
  while true do
    local nx = {}
    for d = 1, 4 do
      local e = P.adj[cur][d]
      if e > 0 and links[e] and other(e, cur) ~= prev then nx[#nx + 1] = other(e, cur) end
    end
    if #nx ~= 1 or seen[nx[1]] then fork = #nx > 1; break end
    prev, cur = cur, nx[1]
    seen[cur] = true
    order[#order + 1] = cur
  end
  fallen = order
  local left = #P.cells - #order
  if #order == 1 then msg = 'The start fell, but it has no friends yet.'
  elseif fork then msg = #order .. ' fell! Someone has three friends, so the chain split. ' .. left .. ' still standing.'
  elseif cur == P.E and left > 0 then msg = 'The chain reached the end, but ' .. left .. (left == 1 and ' buddy was' or ' buddies were') .. ' skipped.'
  else msg = #order .. ' fell! The chain stopped there. ' .. left .. ' still standing.' end
end

local function hint()
  if not G or G.done then return end
  fallen = nil
  local wrong = {}
  for e in pairs(links) do if not P.sol[e] then wrong[#wrong + 1] = e end end
  if #wrong > 0 then
    local u = {}
    for _k, e in ipairs(wrong) do u[#u + 1] = { e, true }; links[e] = nil end
    undo_stack[#undo_stack + 1] = u
    hi_v, hi_e = {}, {}
    for _k, e in ipairs(wrong) do hi_v[#hi_v + 1] = P.edges[e].a; hi_v[#hi_v + 1] = P.edges[e].b end
    G.hints = G.hints + 1
    msg = (#wrong == 1 and 'A link between the marked dominoes was' or #wrong .. ' links were') .. ' not part of the chain, so ' .. (#wrong == 1 and 'it was' or 'they were') .. ' removed.'
    save(); return
  end
  local st = {}
  for e = 1, #P.edges do st[e] = links[e] and 1 or 0 end
  local e, v, why = next_link(st)
  if e and P.sol[e] then
    if why == 1 then msg = 'The marked buddy has a ring, so the chain goes straight through it. That fixes the new link.'
    elseif why == 2 then msg = 'The marked buddy has a dot, so the chain turns there. That fixes the new link.'
    elseif v == P.S or v == P.E then msg = 'The marked buddy needs one link, and only one is still possible.'
    else msg = 'The marked buddy needs two links, and only two are still possible once loops and dead ends are ruled out.' end
  else
    -- no single step from here (hard tables need a "suppose" step): give the next link from the start
    e = nil
    for k = 1, #P.path - 1 do
      local x = edge_between(P.path[k], P.path[k + 1])
      if x and not links[x] then e, v = x, P.path[k]; break end
    end
    if not e then return end
    msg = 'No single step works here, so this is the next link from the start.'
  end
  undo_stack[#undo_stack + 1] = { { e, false } }
  links[e] = true
  G.hints = G.hints + 1
  sel, hi_v, hi_e = nil, { v }, { [e] = true }
  local m = msg
  after_change()
  if not G.done then msg = m end
end

local function next_table()
  if G and G.day then start_level('medium') else start_level(G and G.lvl or 'easy') end
end

------------------------------------------------------------------ storage load

local function load_saved()
  local s = kit.kv(kit.read('topple.txt'))
  for _k, L in ipairs(LEVELS) do
    at[L.key] = tonumber(s['at_' .. L.key]) or 1
    best[L.key] = tonumber(s['best_' .. L.key])
    count[L.key] = tonumber(s['count_' .. L.key]) or 0
  end
  daily_done = tonumber(s.daily_done) or -1
  if s.lvl and s.idx then
    local day = tonumber(s.day)
    if day and day < 0 then day = nil end
    open_game(s.lvl, tonumber(s.idx) or 1, day, { el = tonumber(s.el), hints = tonumber(s.hints), done = s.done == '1', links = s.links })
  end
end

------------------------------------------------------------------ drawing
-- Buddies: every domino has a face. Sad until it has all its links, happy once it does, excited
-- when tapped; fallen ones sleep. Shapes are scaled from a 64 px design cell (8 by 8 uses 56).

local DC_ = 64                      -- the cell the shapes are drawn for (64 = design size)
local function sc(x) return math.floor(x * DC_ / 64 + 0.5) end
local function cell() return BOARD_W // P.n end
local function origin() return (W - P.n * cell()) // 2, BOARD_Y end
local function center(v)
  local C = cell()
  local x0, y0 = origin()
  local i = P.cells[v]
  return x0 + (i % P.n) * C + C // 2, y0 + (i // P.n) * C + C // 2
end

local function text_right(gg, x, y, s, fname)
  local f = kit.font(fname)
  gg:text(x - kit.width(f, s), y, s, { font = f })
end
local function centered(gg, cx, y, s, fname)
  local f = kit.font(fname)
  gg:text(cx - kit.width(f, s) // 2, y, s, { font = f })
end

-- a rounded rectangle's outline points (rotated about px, py by ang degrees when given)
local function rr_points(x, y, w, h, r, px, py, ang)
  local pts = {}
  local corners = { { x + w - r, y + r, -90 }, { x + w - r, y + h - r, 0 }, { x + r, y + h - r, 90 }, { x + r, y + r, 180 } }
  local ca, sa = 1, 0
  if ang then ca, sa = math.cos(math.rad(ang)), math.sin(math.rad(ang)) end
  for _k, c in ipairs(corners) do
    for s = 0, 3 do
      local a = math.rad(c[3] + s * 30)
      local qx, qy = c[1] + r * math.cos(a), c[2] + r * math.sin(a)
      if ang then qx, qy = px + (qx - px) * ca - (qy - py) * sa, py + (qx - px) * sa + (qy - py) * ca end
      pts[#pts + 1] = math.floor(qx + 0.5); pts[#pts + 1] = math.floor(qy + 0.5)
    end
  end
  pts[#pts + 1] = pts[1]; pts[#pts + 1] = pts[2]
  return pts
end
-- fill: 'white', 'black' or nil; lw: outline width or nil for none
local function shape(gg, pts, fill, lw)
  if fill == 'white' then gg:polygon(pts, { fill = true, color = 0 })
  elseif fill == 'black' then gg:polygon(pts, { fill = true }) end
  if lw then gg:polyline(pts, { line_width = lw }) end
end
local function rrect(gg, x, y, w, h, r, lw, fill) shape(gg, rr_points(x, y, w, h, r), fill, lw) end
-- a quadratic curve as a short polyline
local function curve(gg, x1, y1, cx, cy, x2, y2, lw)
  local pts = {}
  for i = 0, 6 do
    local t = i / 6
    pts[#pts + 1] = math.floor((1 - t) ^ 2 * x1 + 2 * (1 - t) * t * cx + t ^ 2 * x2 + 0.5)
    pts[#pts + 1] = math.floor((1 - t) ^ 2 * y1 + 2 * (1 - t) * t * cy + t ^ 2 * y2 + 0.5)
  end
  gg:polyline(pts, { line_width = lw or 2 })
end

local function flag(gg, x, y, checkered)
  gg:line(x, y, x, y - sc(20), { line_width = 2 })
  if checkered then
    local fw, fh = sc(14), sc(10)
    gg:rect(x, y - sc(20), fw, fh, { fill = true, color = 0 })
    gg:rect(x, y - sc(20), fw, fh, { line_width = 2 })
    local q = fw // 3
    gg:rect(x, y - sc(20), q, fh // 2, { fill = true })
    gg:rect(x + 2 * q, y - sc(20), fw - 2 * q, fh // 2, { fill = true })
    gg:rect(x + q, y - sc(20) + fh // 2, q, fh - fh // 2, { fill = true })
  else
    gg:polygon({ x, y - sc(20), x + sc(14), y - sc(15), x, y - sc(10) }, { fill = true })
  end
end

local function marker(gg, k, x, y, dark)
  local r = sc(6)
  if k == 1 then
    gg:circle(x, y, r + 1, dark and { fill = true, color = 0 } or { fill = true })
    gg:circle(x, y, r - 2, dark and { fill = true } or { fill = true, color = 0 })
  elseif k == 2 then
    gg:circle(x, y, r, dark and { fill = true, color = 0 } or { fill = true })
  end
end

-- k: 'S', 'E', 1 (straight), 2 (turn) or 0; mood: 'happy', 'sad', 'excited'
local function buddy(gg, k, x, y, mood)
  local w, h = sc(32), sc(48)
  rrect(gg, x - w // 2, y - h // 2, w, h, sc(9), 3, 'white')
  local ex, ey = sc(6), y - sc(12)
  if mood == 'excited' then
    gg:circle(x - ex, ey, sc(3.4), { fill = true }); gg:circle(x + ex, ey, sc(3.4), { fill = true })
    gg:circle(x, y - sc(4), sc(3.4), { line_width = 2 })
    gg:line(x + sc(20), y - sc(26), x + sc(26), y - sc(32), { line_width = 2 })
    gg:line(x + sc(24), y - sc(18), x + sc(32), y - sc(18), { line_width = 2 })
    gg:line(x + sc(12), y - sc(30), x + sc(13), y - sc(38), { line_width = 2 })
  elseif mood == 'wee' then
    gg:circle(x - ex, ey, sc(3), { fill = true }); gg:circle(x + ex, ey, sc(3), { fill = true })
    gg:circle(x, y - sc(3), sc(4), { line_width = 2 })
  elseif mood == 'sad' then
    gg:line(x - sc(10), y - sc(16), x - sc(4), y - sc(19), { line_width = 2 })   -- inner ends raised: worried, not cross
    gg:line(x + sc(10), y - sc(16), x + sc(4), y - sc(19), { line_width = 2 })
    gg:circle(x - ex, ey, sc(2.4), { fill = true }); gg:circle(x + ex, ey, sc(2.4), { fill = true })
    curve(gg, x - sc(5), y - sc(3), x, y - sc(7.5), x + sc(5), y - sc(3), 2)
  else
    gg:circle(x - ex, ey, sc(2.6), { fill = true }); gg:circle(x + ex, ey, sc(2.6), { fill = true })
    curve(gg, x - sc(5), y - sc(6), x, y - sc(1.5), x + sc(5), y - sc(6), 2)
  end
  if k == 'S' then flag(gg, x + sc(9), y - h // 2 + 1, false)
  elseif k == 'E' then flag(gg, x + sc(9), y - h // 2 + 1, true)
  else marker(gg, k, x, y + sc(11), false) end
end

local function sleepy(gg, k, x, y, hor)
  local w, h = sc(32), sc(48)
  if hor then w, h = h, w end
  rrect(gg, x - w // 2, y - h // 2, w, h, sc(9), nil, 'black')
  local fx, fy = x, y - sc(12)
  if hor then fx, fy = x - sc(10), y end
  for _k, d in ipairs({ -1, 1 }) do
    local cx = fx + d * sc(6)
    gg:rect(cx - sc(3), fy - 1, sc(6), 3, { fill = true, color = 0 })
  end
  if hor then marker(gg, k, x + sc(12), y, true) else marker(gg, k, x, y + sc(11), true) end
end

local function draw_board(gg)
  DC_ = cell()
  local pos = {}
  local tipping = nil
  if fallen then
    for k, v in ipairs(fallen) do if not anim or k <= anim.k then pos[v] = k end end
    if anim then tipping = fallen[anim.k + 1] end
  end
  for e, x in ipairs(P.edges) do
    local ax, ay = center(x.a)
    local bx, by = center(x.b)
    if links[e] then
      if hi_e[e] then
        if x.dir == 2 then gg:line(ax, ay - 4, bx, by - 4, { line_width = 2 }); gg:line(ax, ay + 4, bx, by + 4, { line_width = 2 })
        else gg:line(ax - 4, ay, bx - 4, by, { line_width = 2 }); gg:line(ax + 4, ay, bx + 4, by, { line_width = 2 }) end
      else gg:line(ax, ay, bx, by, { line_width = sc(8) }) end
    elseif not fallen and not (G and G.done) then
      local near = sel and (x.a == sel or x.b == sel)
      gg:line(ax, ay, bx, by, { line_width = near and 2 or 1 })
    end
  end
  for _k, v in ipairs(hi_v) do
    local x, y = center(v)
    rrect(gg, x - sc(23), y - sc(31), sc(46), sc(62), sc(12), 3, nil)
  end
  for v = 1, #P.cells do
    local x, y = center(v)
    local k = pos[v]
    if k then
      local nx = fallen[k + 1]
      local tx, ty = 0, 1
      if nx then local qx, qy = center(nx); tx, ty = qx - x, qy - y
      elseif k > 1 then local qx, qy = center(fallen[k - 1]); tx, ty = x - qx, y - qy end
      local s = sc(14)
      if math.abs(tx) > math.abs(ty) then sleepy(gg, P.kind[v], x + (tx > 0 and s or -s), y, true)
      else sleepy(gg, P.kind[v], x, y + (ty > 0 and s or -s), false) end
    else
      local mood = (v == sel) and 'excited' or (links_at(v) >= need(v) and 'happy' or 'sad')
      if v == tipping then
        mood = 'wee'
        -- motion lines on the side it falls away from
        local i = anim.k + 1
        local nx = fallen[i + 1] or v
        local qx, qy = center(nx)
        local dx, dy = qx - x, qy - y
        if nx == v and i > 1 then local px, py = center(fallen[i - 1]); dx, dy = x - px, y - py end
        local ux, uy = (dx > 0 and 1 or dx < 0 and -1 or 0), (dy > 0 and 1 or dy < 0 and -1 or 0)
        if math.abs(dx) >= math.abs(dy) then uy = 0 else ux = 0 end
        for _k, o in ipairs({ -sc(10), 0, sc(10) }) do
          local bx, by = x - ux * sc(22) + uy * o, y - uy * sc(30) + ux * o
          gg:line(bx, by, bx - ux * sc(9), by - uy * sc(9), { line_width = 2 })
        end
      end
      buddy(gg, P.kind[v], x, y, mood)
    end
  end
  if G and G.done and not anim then
    -- a few sleepy z's, away from the top row and the right edge so they stay on the board
    local ok = {}
    for _k, v in ipairs(P.path) do
      local i = P.cells[v]
      if i // P.n >= 1 and i % P.n <= P.n - 2 then ok[#ok + 1] = v end
    end
    if #ok >= 3 then
      for _k, v in ipairs({ ok[3], ok[#ok // 2], ok[#ok - 2] }) do
        local x, y = center(v)
        gg:text(x + sc(16), y - sc(50), 'z', { font = kit.font('small') })
        gg:text(x + sc(28), y - sc(62), 'z', { font = kit.font('small') })
      end
    end
  end
end

-- button icons, drawn from a 48 px grid into a 26 px box
local ICONS = {
  Push = { { 12, 30, 12, 16, 13, 13, 15, 12, 17, 13, 18, 16, 18, 26 }, { 18, 24, 18, 12, 19, 9, 21, 8, 23, 9, 24, 12, 24, 24 },
           { 24, 24, 24, 15, 25, 12, 27, 11, 29, 12, 30, 15, 30, 28, 29, 34, 26, 38, 21, 39, 17, 38, 13, 36, 8, 31, 4, 26, 4, 23, 6, 22, 9, 23, 12, 27 } },
  Undo = { { 16, 14, 8, 22, 16, 30 }, { 8, 22, 26, 22, 31, 23, 34, 26, 36, 31, 34, 36, 31, 39, 26, 40, 20, 40 } },
  Hint = { { 18, 30, 15, 26, 13, 21, 14, 14, 18, 9, 24, 7, 30, 9, 34, 14, 35, 21, 33, 26, 30, 30, 30, 33, 18, 33, 18, 30 }, { 19, 38, 29, 38 }, { 21, 43, 27, 43 } },
  Menu = { { 8, 22, 24, 9, 40, 22 }, { 12, 19, 12, 39, 36, 39, 36, 19 }, { 20, 39, 20, 28, 28, 28, 28, 39 } },
  ['Next table'] = { { 8, 24, 38, 24 }, { 29, 15, 38, 24, 29, 33 } },
  Stand = { { 24, 40, 24, 10 }, { 15, 19, 24, 10, 33, 19 } },
  Reset = { { 33, 14, 37, 20, 38, 26, 36, 33, 31, 37, 24, 39, 17, 37, 12, 33, 10, 26, 11, 20, 15, 14 }, { 24, 15, 33, 14, 34, 24 } },
  Back = { { 38, 24, 10, 24 }, { 19, 15, 10, 24, 19, 33 } },
}
local function icon(gg, name, x, y)
  for _k, line in ipairs(ICONS[name] or {}) do
    local pts = {}
    for i = 1, #line, 2 do
      pts[#pts + 1] = x + line[i] * 26 // 48
      pts[#pts + 1] = y + line[i + 1] * 26 // 48
    end
    gg:polyline(pts, { line_width = 2 })
  end
end
local function pill(gg, x, y, w, h, lw)
  rrect(gg, x, y, w, h, math.min(h // 2, 32), lw, 'white')
end
local function icon_button(gg, x, y, w, h, label, strong)
  pill(gg, x, y, w, h, strong and 4 or 2)
  local hasicon = ICONS[label] ~= nil
  if hasicon then icon(gg, label, x + w // 2 - 13, y + 7) end
  centered(gg, x + w // 2, hasicon and (y + 36) or (y + (h - 24) // 2), label, hasicon and 'small' or 'medium')
end

local function level_label()
  if G.day then return 'Daily ' .. date_label(G.day) end
  return level_of(G.lvl).label .. ' No. ' .. G.idx
end

local function buttons()
  if G and G.done then return { 'Next table', 'Menu' } end
  return { fallen and 'Stand' or 'Push', 'Undo', 'Reset', 'Hint', 'Menu' }
end
local function button_rect(k, n)
  local bw = (W - 32 - (n - 1) * 10) // n
  return 16 + (k - 1) * (bw + 10), BTN_Y, bw, BTN_H
end

-- a speech bubble with a tail pointing up at tail_x (or no tail)
local function bubble(gg, y, s, tail_x)
  local lines = kit.wrap(s, 'medium', W - 32 - 40)
  while #lines > 4 do table.remove(lines) end
  local h = 24 + #lines * 30
  rrect(gg, 16, y, W - 32, h, 22, 3, 'white')
  if tail_x then
    tail_x = math.max(48, math.min(W - 48, tail_x))
    gg:polygon({ tail_x - 12, y + 3, tail_x, y - 15, tail_x + 12, y + 3 }, { fill = true, color = 0 })
    gg:polyline({ tail_x - 12, y + 1, tail_x, y - 15, tail_x + 12, y + 1 }, { line_width = 3 })
  end
  for i, l in ipairs(lines) do gg:text(34, y + 12 + (i - 1) * 30, l, { font = kit.font('medium') }) end
end

local function draw_game(gg)
  local f = kit.font('small')
  gg:text(16, 16, 'Topple  ' .. level_label(), { font = f })
  text_right(gg, W - 16, 16, G.done and 'Solved' or (link_count() .. ' of ' .. (#P.cells - 1) .. ' links'), 'small')
  draw_board(gg)
  local y = BOARD_Y + P.n * cell() + 22
  if G.done and anim then
    local t = fallen and fallen[anim.k + 1]
    bubble(gg, y, anim.k == 0 and 'All linked up! Here we go...' or 'Wheee! ' .. anim.k .. ' down, ' .. (#P.path - anim.k) .. ' to go.', t and (center(t)) or nil)
  elseif G.done then
    gg:text(20, y, 'Everyone fell!', { font = kit.font('large') })
    local s = 'Nap time. ' .. fmt(G.el) .. (G.hints == 0 and ', no hints.' or (', ' .. G.hints .. (G.hints == 1 and ' hint.' or ' hints.')))
    gg:text(20, y + 40, s, { font = kit.font('medium') })
    if not G.day and best[G.lvl] then gg:text(20, y + 72, 'Best ' .. level_of(G.lvl).label:lower() .. ' ' .. fmt(best[G.lvl]), { font = f }) end
  else
    local tail = nil
    if sel then tail = center(sel) elseif hi_v[1] then tail = center(hi_v[1]) end
    bubble(gg, y, msg or 'Tap a buddy to see who it can reach.', tail)
  end
  local bs = buttons()
  for k, b in ipairs(bs) do
    local x, by, bw, bh = button_rect(k, #bs)
    icon_button(gg, x, by, bw, bh, b, k == 1)
  end
end

-- the menu picture: four buddies, the first two toppling with a "wheee!"
local function draw_mascots(gg, y0)
  gg:line(24, y0 + 160, W - 24, y0 + 160, { line_width = 3 })
  for _k, m in ipairs({ { 136, 44, true }, { 216, 22, true }, { 316, 0, false }, { 386, 0, false } }) do
    local px, py, ang = m[1], y0 + 158, m[2]
    local ca, sa = math.cos(math.rad(ang)), math.sin(math.rad(ang))
    local function P2(lx, ly)   -- local point (from the buddy's top left) -> screen
      local qx, qy = px - 26 + lx, py - 122 + ly
      return math.floor(px + (qx - px) * ca - (qy - py) * sa + 0.5), math.floor(py + (qx - px) * sa + (qy - py) * ca + 0.5)
    end
    shape(gg, rr_points(px - 26, py - 122, 52, 120, 14, px, py, ang), 'white', 3)
    local e1x, e1y = P2(17, 32); local e2x, e2y = P2(35, 32)
    gg:circle(e1x, e1y, 4, { fill = true }); gg:circle(e2x, e2y, 4, { fill = true })
    if m[3] then local mx, my = P2(26, 47); gg:circle(mx, my, 6, { line_width = 3 })
    else
      local ax, ay = P2(17, 43); local cx, cy = P2(26, 51); local bx, by = P2(35, 43)
      curve(gg, ax, ay, cx, cy, bx, by, 3)
    end
    local l1x, l1y = P2(10, 70); local l2x, l2y = P2(42, 70)
    gg:line(l1x, l1y, l2x, l2y, { line_width = 2 })
    local dx, dy = P2(26, 94); gg:circle(dx, dy, 7, { fill = true })
  end
  curve(gg, 76, y0 + 70, 66, y0 + 56, 80, y0 + 44, 3)
  curve(gg, 56, y0 + 86, 42, y0 + 82, 44, y0 + 66, 3)
  curve(gg, 92, y0 + 52, 96, y0 + 38, 110, y0 + 38, 3)
  gg:text(52, y0 + 12, 'wheee!', { font = kit.font('medium') })
end

local function menu_rows()
  local rows = {}
  if G and not G.done then
    rows[#rows + 1] = { 'Continue', (G.day and 'Daily' or level_of(G.lvl).label) .. ', ' .. link_count() .. ' of ' .. (#P.cells - 1), function() screen = 'game'; msg = nil end, true }
  end
  local day = day_now()
  rows[#rows + 1] = { 'Daily table', date_label(day) .. (daily_done == day and ', solved' or ''), start_daily }
  for _k, L in ipairs(LEVELS) do
    local c = count[L.key] or 0
    rows[#rows + 1] = { L.label, L.size .. (c > 0 and (', ' .. c .. ' solved') or ''), function() start_level(L.key) end }
  end
  rows[#rows + 1] = { 'How to play', '', function() screen = 'rules' end }
  return rows
end
local MENU_Y, ROW_H, ROW_GAP = 288, 62, 10

local function draw_menu(gg)
  gg:text(20, 24, 'Topple Buddies', { font = kit.font('large') })
  gg:text(20, 62, 'Link every buddy, then give the first a push.', { font = kit.font('small') })
  draw_mascots(gg, 96)
  for k, r in ipairs(menu_rows()) do
    local y = MENU_Y + (k - 1) * (ROW_H + ROW_GAP)
    pill(gg, 16, y, W - 32, ROW_H, r[4] and 4 or 2)
    gg:text(38, y + (ROW_H - 24) // 2, r[1], { font = kit.font('medium') })
    if r[2] ~= '' then text_right(gg, W - 38, y + (ROW_H - 20) // 2, r[2], 'small') end
  end
  local b = {}
  for _k, L in ipairs(LEVELS) do if best[L.key] then b[#b + 1] = L.key .. ' ' .. fmt(best[L.key]) end end
  gg:text(20, H - 42, kit.short(#b > 0 and ('Best: ' .. table.concat(b, ', ')) or 'Best times appear here.', 44), { font = kit.font('small') })
end

local RULES = {
  'Link every buddy into one chain, from start to end, through each buddy once.',
  'Links reach the nearest buddy up, down, left or right.',
  'Then push. If the chain is right, everyone falls.',
}
local LEGEND = { { 'S', 'happy', 'Start: the chain begins here.' }, { 'E', 'happy', 'End: the chain finishes here.' },
                 { 1, 'happy', 'Ring: the chain goes straight through.' }, { 2, 'happy', 'Dot: the chain turns a corner.' },
                 { 0, 'sad', 'Sad until it has all its links.' } }

local function draw_rules(gg)
  gg:text(20, 24, 'How to play', { font = kit.font('large') })
  local y = 70
  for _k, p in ipairs(RULES) do
    for _j, l in ipairs(kit.wrap(p, 'medium', W - 40)) do gg:text(20, y, l, { font = kit.font('medium') }); y = y + 30 end
    y = y + 8
  end
  DC_ = 64
  y = y + 22
  for _k, it in ipairs(LEGEND) do
    buddy(gg, it[1], 46, y + 30, it[2])
    gg:text(84, y + 20, it[3], { font = kit.font('small') })
    y = y + 70
  end
  icon_button(gg, 16, BTN_Y, W - 32, BTN_H, 'Back', true)
end

function on_draw(c, gg)
  if not gg then return end
  local ok, e = pcall(function()
    gg:clear(0)
    if screen == 'game' and P and G then draw_game(gg)
    elseif screen == 'rules' then draw_rules(gg)
    else draw_menu(gg) end
    if ERR then gg:text(12, H - 24, kit.short('ERR ' .. ERR, 46), { font = kit.font('small') }) end
  end)
  if not ok then pcall(function() gg:text(8, H - 60, kit.short('draw ERR ' .. tostring(e), 46)) end) end
end

------------------------------------------------------------------ input

local function in_rect(x, y, rx, ry, rw, rh) return x >= rx and x < rx + rw and y >= ry and y < ry + rh end

local function domino_at(x, y)
  local C = cell()
  for v = 1, #P.cells do
    local cx, cy = center(v)
    if math.abs(x - cx) <= C // 2 and math.abs(y - cy) <= C // 2 then return v end
  end
  return nil
end

local function tap_game(x, y)
  local bs = buttons()
  for k, b in ipairs(bs) do
    local bx, by, bw, bh = button_rect(k, #bs)
    if in_rect(x, y, bx, by, bw, bh) then
      if b == 'Push' or b == 'Stand' then push()
      elseif b == 'Undo' then undo()
      elseif b == 'Reset' then reset_board()
      elseif b == 'Hint' then hint()
      elseif b == 'Next table' then next_table()
      elseif b == 'Menu' then screen = 'menu'; save() end
      return
    end
  end
  if G.done then return end
  local v = domino_at(x, y)
  if fallen then fallen = nil end
  if not v then sel = nil; msg = nil; return end
  hi_v, hi_e = {}, {}
  if sel == v then sel = nil; msg = nil; return end
  local e = sel and edge_between(sel, v)
  if e then
    toggle(e)
    if G.done then return end
    sel = v
    msg = sel_text(v)
  else
    if sel then msg = "We can't hold hands: a link only reaches the nearest buddy in a straight line."; sel = v
    else sel = v; msg = sel_text(v) end
  end
end

local function tap_menu(x, y)
  for k, r in ipairs(menu_rows()) do
    if in_rect(x, y, 16, MENU_Y + (k - 1) * (ROW_H + ROW_GAP), W - 32, ROW_H) then r[3](); return end
  end
end

function on_input(c, ev)
  ERR = nil
  local handled = true
  local ok, e = pcall(function()
    if type(ev) ~= 'table' then return end
    tick_time()
    if anim and ((ev.type == 'pointer' and ev.phase == 'up') or (ev.type == 'key' and kit.key_accepted(ev))) then skip_anim(); return end
    if ev.type == 'pointer' and ev.phase == 'up' then
      local x, y = ev.x or 0, ev.y or 0
      if screen == 'game' and P then tap_game(x, y)
      elseif screen == 'rules' then if y >= BTN_Y then screen = 'menu' end
      else tap_menu(x, y) end
    elseif ev.type == 'key' and ev.key == 'back' then
      if ev.phase ~= 'up' and ev.phase ~= nil then return end
      if screen ~= 'menu' then screen = 'menu'; save() else handled = false end
    elseif ev.type == 'key' and kit.key_accepted(ev) and screen == 'game' and G then
      if ev.key == 'down' or ev.key == 'right' then if G.done then next_table() else push() end
      elseif ev.key == 'up' or ev.key == 'left' then undo()
      elseif ev.key == 'ok' then hint() end
    end
  end)
  if not ok then ERR = tostring(e) end
  kit.refresh()
  return handled
end

function on_load(c)
  local ok, e = pcall(function()
    load_banks()
    if not next(banks) then ERR = 'no puzzles in the package'; return end
    load_saved()
  end)
  if not ok then ERR = tostring(e) end
end
function on_leave() pcall(function() tick_time(); save() end) end

if rawget(_G, '__TEST') then
  __TEST.api = { P = function() return P end, G = function() return G end, links = function() return links end,
                 screen = function() return screen end, msg = function() return msg end, center = center,
                 fallen = function() return fallen end, anim = function() return anim end, hint = hint, push = push, start_level = start_level,
                 start_daily = start_daily, reset_board = reset_board, edge_between = edge_between, button_rect = button_rect, sel = function() return sel end }
end
