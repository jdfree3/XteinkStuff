-- Sudoku (gridsudoku). Puzzles are generated offline with unique solutions and a technique rating.
local PZ = {
  easy = '@EASY@',
  medium = '@MEDIUM@',
  hard = '@HARD@',
}
local LEVELS = { 'easy', 'medium', 'hard' }
local LABEL = { easy = 'Easy', medium = 'Medium', hard = 'Hard' }
local PER = 160

local TOP = 8
local GX, GY, CELL = 15, 64 + TOP, 50          -- grid 450 x 450
local PAD_Y, PAD_W, PAD_H, PAD_GAP = GY + 450 + 12, 46, 56, 4
local PAD_X = (480 - (9 * PAD_W + 8 * PAD_GAP)) // 2
local ACT_Y, ACT_H = PAD_Y + PAD_H + 10, 48
local FLAG_Y, FLAG_H = ACT_Y + ACT_H + 8, 48
local VERSION = '@VERSION@'

-- S.screen = 'menu' (main menu, shown on launch) or 'game' (the board)
-- MENU_CONF = difficulty waiting for a second tap to replace an unfinished puzzle

-- S.flag = { cell, cells (board before the flagged move), ulen (undo depth before it) } or nil
-- S.arm = true after the Flag button is pressed, until the next digit is placed
local S = { lv = 'easy', idx = 1, givens = nil, cells = nil, sel = nil, check = true,
            solved = 0, elapsed = 0, done = false, flag = nil, arm = false, screen = 'menu' }
local MENU_CONF = nil
local UNDO = {}
local HITS = {}
local G
local t_mark = nil
local msg = nil

------------------------------------------------------------------ helpers

local function now_s()
  local ok, t = pcall(function() return ctx.clock:now() end)
  if ok and type(t) == 'table' then return tonumber(t.epoch_sec) or 0 end
  return 0
end

local function puzzle_str(lv, idx)
  local a = (idx - 1) * 81 + 1
  return PZ[lv]:sub(a, a + 80)
end

local function ci(r, c) return r * 9 + c + 1 end

local function conflicts(cells)
  local bad = {}
  local function check(list)
    local seen = {}
    for _, i in ipairs(list) do
      local d = cells:sub(i, i)
      if d ~= '0' then
        if seen[d] then bad[i] = true; bad[seen[d]] = true else seen[d] = i end
      end
    end
  end
  for r = 0, 8 do
    local l = {}; for c = 0, 8 do l[#l + 1] = ci(r, c) end; check(l)
  end
  for c = 0, 8 do
    local l = {}; for r = 0, 8 do l[#l + 1] = ci(r, c) end; check(l)
  end
  for br = 0, 2 do for bc = 0, 2 do
    local l = {}
    for r = 0, 2 do for c = 0, 2 do l[#l + 1] = ci(br * 3 + r, bc * 3 + c) end end
    check(l)
  end end
  return bad
end

local function is_solved(cells)
  if cells:find('0', 1, true) then return false end
  return next(conflicts(cells)) == nil
end

local function counts(cells)
  local n = {}
  for d = 1, 9 do n[d] = 0 end
  for i = 1, 81 do
    local d = tonumber(cells:sub(i, i))
    if d and d > 0 then n[d] = n[d] + 1 end
  end
  return n
end

------------------------------------------------------------------ state

local function save_state()
  pcall(function()
    local t = {}
    t[#t + 1] = 'lv=' .. S.lv
    t[#t + 1] = 'idx=' .. S.idx
    t[#t + 1] = 'givens=' .. S.givens
    t[#t + 1] = 'cells=' .. S.cells
    t[#t + 1] = 'sel=' .. (S.sel or 0)
    t[#t + 1] = 'check=' .. tostring(S.check)
    t[#t + 1] = 'solved=' .. S.solved
    t[#t + 1] = 'elapsed=' .. S.elapsed
    t[#t + 1] = 'done=' .. tostring(S.done)
    if S.flag then
      t[#t + 1] = 'flag=' .. S.flag.cell .. ':' .. S.flag.ulen .. ':' .. S.flag.cells
    end
    t[#t + 1] = 'arm=' .. tostring(S.arm)
    local u = {}
    for k, m in ipairs(UNDO) do u[k] = m[1] .. ':' .. m[2] end
    t[#t + 1] = 'undo=' .. table.concat(u, ',')
    for _, lv in ipairs(LEVELS) do t[#t + 1] = 'next_' .. lv .. '=' .. (S['next_' .. lv] or 1) end
    ctx.storage:write('state.txt', table.concat(t, '\n'))
  end)
end

local function read_saved()
  local ok, s = pcall(function() return ctx.storage:read('state.txt') end)
  if not ok or type(s) ~= 'string' then return nil end
  local t = {}
  for k, v in s:gmatch('([%w_]+)=([^\n]*)') do t[k] = v end
  return t
end

local function start_puzzle(lv, idx)
  S.lv = lv
  S.idx = idx
  S.givens = puzzle_str(lv, idx)
  S.cells = S.givens
  S.sel = nil
  S.elapsed = 0
  S.done = false
  S.flag = nil
  S.arm = false
  UNDO = {}
  t_mark = now_s()
  msg = nil
end

local function new_puzzle(lv)
  lv = lv or S.lv
  local n = S['next_' .. lv] or 1
  if n > PER then n = 1 end
  S['next_' .. lv] = n + 1
  start_puzzle(lv, n)
end

local function tick()
  local t = now_s()
  if t_mark and t > t_mark and not S.done then
    local d = t - t_mark
    if d > 90 then d = 90 end              -- idle gaps are not play time
    S.elapsed = S.elapsed + d
  end
  t_mark = t
end

local function set_cell(i, d)
  if S.done then return end
  if S.givens:sub(i, i) ~= '0' then msg = 'Given digit'; return end
  local old = S.cells:sub(i, i)
  if old == d then return end
  local before = S.cells
  local ulen = #UNDO
  UNDO[#UNDO + 1] = { i, old }
  if #UNDO > 300 then
    table.remove(UNDO, 1)
    if S.flag then S.flag.ulen = S.flag.ulen - 1 end
    ulen = ulen - 1
  end
  S.cells = S.cells:sub(1, i - 1) .. d .. S.cells:sub(i + 1)
  msg = nil
  if S.arm and d ~= '0' and not S.flag then
    S.flag = { cell = i, cells = before, ulen = ulen }
    S.arm = false
  end
  if is_solved(S.cells) then
    S.done = true
    S.flag = nil
    S.arm = false
    S.solved = S.solved + 1
  end
end

local function undo()
  if S.done then return end
  local m = table.remove(UNDO)
  if not m then msg = 'Nothing to undo'; return end
  S.cells = S.cells:sub(1, m[1] - 1) .. m[2] .. S.cells:sub(m[1] + 1)
  S.sel = m[1]
  -- undoing the flagged move itself removes the flag
  if S.flag and #UNDO <= S.flag.ulen then S.flag = nil end
end

local function flag_button()
  if S.done or S.flag then return end
  S.arm = not S.arm
  msg = nil
end

-- keep the guess: drop the flag, change nothing else
local function flag_clear()
  S.flag = nil
  S.arm = false
  msg = nil
end

-- the guess failed: restore the board to before the flagged move, drop every undo entry
-- since then, select the flagged square
local function flag_rewind()
  local f = S.flag
  if not f or S.done then return end
  S.cells = f.cells
  while #UNDO > f.ulen do table.remove(UNDO) end
  S.sel = f.cell
  S.flag = nil
  S.arm = false
  msg = nil
end

------------------------------------------------------------------ drawing

local function font(n) return ctx.fonts and ctx.fonts[n] end
local function lh(n)
  local ok, h = pcall(function() return font(n).line_height end)
  return (ok and tonumber(h)) or (n == 'large' and 30 or n == 'small' and 20 or 24)
end
local function tw(s, f)
  local ok, w = pcall(function() return f:measure(s) end)
  if ok and type(w) == 'number' and w > 0 then return w end
  return 13 * #s
end
local function ctext(cx, cy, s, n)
  n = n or 'medium'
  local f = font(n)
  G:text(cx - tw(s, f) // 2, cy - lh(n) // 2, s, { font = f })
end
local function rtext(right, y, s, n)
  local f = font(n or 'medium')
  G:text(right - tw(s, f), y, s, { font = f })
end
local function bar(x, y, w, h) G:rect(x, y, w, h, { fill = true }) end
local function frame(x, y, w, h, t)
  bar(x, y, w, t); bar(x, y + h - t, w, t); bar(x, y, t, h); bar(x + w - t, y, t, h)
end
local function hit(x, y, w, h, fn) HITS[#HITS + 1] = { x, y, w, h, fn } end

local function fmt_time(s)
  s = math.floor(s)
  return string.format('%d:%02d', s // 60, s % 60)
end

local function draw_grid()
  -- grid lines: heavy box lines, medium cell lines
  for k = 0, 9 do
    local v = k * CELL
    if k % 3 == 0 then
      bar(GX + v - 2, GY - 2, 4, 9 * CELL + 4)
      bar(GX - 2, GY + v - 2, 9 * CELL + 4, 4)
    else
      bar(GX + v - 1, GY, 2, 9 * CELL)
      bar(GX - 1 + 0, GY + v - 1, 9 * CELL, 2)
    end
  end
  local bad = S.check and conflicts(S.cells) or {}
  local seld = S.sel and S.cells:sub(S.sel, S.sel) or '0'
  local sr, sc
  if S.sel then sr = (S.sel - 1) // 9; sc = (S.sel - 1) % 9 end
  for r = 0, 8 do
    for c = 0, 8 do
      local i = ci(r, c)
      local x, y = GX + c * CELL, GY + r * CELL
      local d = S.cells:sub(i, i)
      local given = S.givens:sub(i, i) ~= '0'
      -- peers of the selection: small tick in the cell's top left corner
      if S.sel and i ~= S.sel and (r == sr or c == sc or (r // 3 == sr // 3 and c // 3 == sc // 3)) then
        bar(x + 5, y + 5, 5, 2); bar(x + 5, y + 5, 2, 5)
      end
      if i == S.sel then
        frame(x + 3, y + 3, CELL - 6, CELL - 6, 3)
      elseif d ~= '0' and d == seld then
        frame(x + 6, y + 6, CELL - 12, CELL - 12, 2)
      end
      if S.flag and S.flag.cell == i then   -- pennant flag, bottom left
        bar(x + 7, y + CELL - 19, 2, 13)
        G:polygon({ x + 9, y + CELL - 19, x + 20, y + CELL - 14, x + 9, y + CELL - 9 }, { fill = true })
      end
      if d ~= '0' then
        ctext(x + CELL // 2, y + CELL // 2 - 1, d, 'large')
        if not given then bar(x + CELL // 2 - 6, y + CELL - 11, 12, 3) end   -- entered digit: bar below
        -- inside a flagged test: second bar under digits entered after the flag
        if S.flag and i ~= S.flag.cell and S.flag.cells:sub(i, i) ~= d then
          bar(x + CELL // 2 - 6, y + CELL - 6, 12, 2)
        end
        if bad[i] then
          for o = 0, 2 do
            G:line(x + CELL - 15 + o, y + 6, x + CELL - 6 + o, y + 15)
            G:line(x + CELL - 6 + o, y + 6, x + CELL - 15 + o, y + 15)
          end
        end
      end
    end
  end
  hit(GX, GY, 9 * CELL, 9 * CELL, function(x, y)
    S.sel = ci((y - GY) // CELL, (x - GX) // CELL)
    msg = nil
  end)
end

local function button(x, y, w, h, label, fn, n, inverted)
  if inverted then
    bar(x, y, w, h)
  else
    frame(x, y, w, h, 2)
  end
  ctext(x + w // 2, y + h // 2, label, n or 'medium')
  if fn then hit(x, y, w, h, fn) end
end

------------------------------------------------------------------ notebook menu
-- Everything on the menu is drawn like pen on notebook paper: wobbly strokes with small
-- deterministic jitter (same every frame), handwritten digits and title from stroke tables.

local function nz(a, b)
  local v = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
  return (v - math.floor(v)) - 0.5
end
local function rd(v) return math.floor(v + 0.5) end

local function wline(x1, y1, x2, y2, seed, lw, amp)
  amp = amp or 1.3
  local dx, dy = x2 - x1, y2 - y1
  local len = math.sqrt(dx * dx + dy * dy)
  if len < 1 then return end
  local ux, uy = dx / len, dy / len
  local ext = 2 + (nz(seed, 99) + 0.5) * 3
  local ax, ay = x1 - ux * ext, y1 - uy * ext
  local ddx, ddy = dx + 2 * ux * ext, dy + 2 * uy * ext
  local n = math.max(1, math.floor((len + 2 * ext) / 26))
  local pts = {}
  for i = 0, n do
    local t = i / n
    local off = 2 * amp * nz(seed, i)
    pts[#pts + 1] = rd(ax + ddx * t - uy * off)
    pts[#pts + 1] = rd(ay + ddy * t + ux * off)
  end
  G:polyline(pts, { line_width = lw or 2 })
end

-- a box drawn with four separate pen strokes that overshoot the corners, then a thin second pass
local function wbox(x, y, w, h, seed)
  local function j(k) return rd(nz(seed, k) * 4) end
  wline(x + j(1), y + j(2), x + w + j(3), y + j(4), seed + 1, 2)
  wline(x + w + j(5), y + j(6), x + w + j(7), y + h + j(8), seed + 2, 2)
  wline(x + w + j(9), y + h + j(10), x + j(11), y + h + j(12), seed + 3, 2)
  wline(x + j(13), y + h + j(14), x + j(15), y + j(16), seed + 4, 2)
  wline(x + 3 + j(17), y + 3 + j(18), x + w - 2 + j(19), y + 2 + j(20), seed + 5, 1)
  wline(x + w - 3 + j(21), y + h - 2 + j(22), x + 4 + j(23), y + h - 3 + j(24), seed + 6, 1)
end

local function wcircle(cx, cy, r, seed, lw)
  local pts = {}
  local n = 16
  for i = 0, n do
    local ang = -1.2 + i * (2 * math.pi + 0.7) / n
    local rr = r * (1 + 0.07 * nz(seed, i)) + (i / n) * 3
    pts[#pts + 1] = rd(cx + rr * math.cos(ang))
    pts[#pts + 1] = rd(cy + rr * math.sin(ang))
  end
  G:polyline(pts, { line_width = lw or 2 })
end

local function wstar(cx, cy, R, seed)
  local pts = {}
  local order = { 0, 2, 4, 1, 3, 0 }
  for i, k in ipairs(order) do
    local ang = -math.pi / 2 + k * 2 * math.pi / 5
    pts[#pts + 1] = rd(cx + R * math.cos(ang) + 1.2 * nz(seed, i))
    pts[#pts + 1] = rd(cy + R * math.sin(ang) + 1.2 * nz(seed, i + 9))
  end
  G:polyline(pts, { line_width = 2 })
end

-- stroke glyphs in a unit box (x right, y down); lower case sits in the lower part
local GLY = {
  ['1'] = { { .25, .22, .55, 0, .55, 1 } },
  ['2'] = { { .1, .2, .25, .03, .55, 0, .8, .12, .8, .35, .1, 1, .9, 1 } },
  ['3'] = { { .1, .1, .4, 0, .75, .1, .8, .3, .45, .48, .8, .65, .8, .88, .5, 1, .1, .9 } },
  ['4'] = { { .7, 1, .7, 0, .05, .68, .95, .68 } },
  ['5'] = { { .85, 0, .2, 0, .15, .45, .5, .38, .8, .55, .8, .85, .5, 1, .1, .9 } },
  ['6'] = { { .75, .05, .4, 0, .15, .3, .12, .7, .3, 1, .65, 1, .85, .75, .65, .5, .35, .52, .13, .7 } },
  ['7'] = { { .1, 0, .9, 0, .4, 1 } },
  ['8'] = { { .5, .5, .2, .35, .25, .08, .5, 0, .75, .08, .8, .35, .5, .5, .15, .7, .2, .95, .5, 1, .8, .95, .85, .7, .5, .5 } },
  ['9'] = { { .85, .3, .65, .05, .35, .05, .15, .3, .35, .52, .65, .5, .85, .3, .8, .7, .55, 1, .25, .95 } },
  S = { { .85, .12, .55, 0, .2, .1, .15, .3, .5, .48, .85, .68, .82, .9, .5, 1, .12, .9 } },
  u = { { .1, .38, .12, .8, .35, 1, .65, .95, .85, .7 }, { .85, .38, .88, 1 } },
  d = { { .8, .55, .55, .38, .25, .46, .15, .7, .3, .95, .6, 1, .8, .85 }, { .82, 0, .84, 1 } },
  o = { { .5, .38, .2, .47, .1, .7, .25, .95, .55, 1, .85, .85, .9, .62, .7, .42, .5, .38 } },
  k = { { .2, 0, .22, 1 }, { .8, .38, .22, .72 }, { .42, .64, .86, 1 } },
}

local function hglyph(ch, x, y, w, h, lw, seed)
  local strokes = GLY[ch]
  if not strokes then return end
  for si, st in ipairs(strokes) do
    local pts = {}
    for k = 1, #st, 2 do
      pts[#pts + 1] = rd(x + st[k] * w + 1.6 * nz(seed + si, k))
      pts[#pts + 1] = rd(y + st[k + 1] * h + 1.6 * nz(seed + si, k + 50))
    end
    G:polyline(pts, { line_width = lw })
  end
end

local function htext(str, x, y, w, h, gap, lw, seed)
  for i = 1, #str do
    hglyph(str:sub(i, i), x + (i - 1) * (w + gap), y, w, h, lw, seed + i * 3)
  end
end

local function wbutton(x, y, w, h, seed, label, n, fn)
  wbox(x, y, w, h, seed)
  ctext(x + w // 2, y + h // 2, label, n)
  hit(x, y, w, h, fn)
end

-- the mini grid and pencil doodle at the top
local function doodle(x0, y0)
  local cell = 42
  local sz = cell * 3
  wbox(x0, y0, sz, sz, 31)
  for k = 1, 2 do
    wline(x0 + k * cell, y0 + 2, x0 + k * cell + 1, y0 + sz - 2, 40 + k, 2)
    wline(x0 + 2, y0 + k * cell, x0 + sz - 2, y0 + k * cell + 1, 50 + k, 2)
  end
  local dig = { '5', '3', '', '6', '', '', '', '9', '8' }
  for k, d in ipairs(dig) do
    if d ~= '' then
      local r, c = (k - 1) // 3, (k - 1) % 3
      hglyph(d, x0 + c * cell + 12, y0 + r * cell + 8, 17, 26, 2, 60 + k * 5)
    end
  end
  wcircle(x0 + cell + cell // 2, y0 + cell + cell // 2, 17, 77, 2)
  -- pencil, tip down left, tilted up right
  local tx, ty = x0 + sz + 36, y0 + sz - 6
  local ex, ey = tx + 56, ty - 100
  local dl = math.sqrt((ex - tx) ^ 2 + (ey - ty) ^ 2)
  local ux, uy = (ex - tx) / dl, (ey - ty) / dl
  local px, py = -uy, ux
  local hw = 8
  local function pt(t, s) return rd(tx + ux * t + px * s * hw), rd(ty + uy * t + py * s * hw) end
  local ax, ay = pt(24, 1); local bx, by = pt(24, -1)
  local dx2, dy2 = pt(dl - 12, 1); local cx2, cy2 = pt(dl - 12, -1)
  local ex1, ey1 = pt(dl, 1); local ex2, ey2 = pt(dl, -1)
  G:polyline({ rd(tx), rd(ty), ax, ay, dx2, dy2, ex1, ey1, ex2, ey2, cx2, cy2, bx, by, rd(tx), rd(ty) }, { line_width = 2 })
  G:line(ax, ay, bx, by, { line_width = 2 })
  G:line(dx2, dy2, cx2, cy2, { line_width = 2 })
  local mx, my = pt(10, 0)
  G:line(rd(tx + ux * 3), rd(ty + uy * 3), rd(tx + ux * 10), rd(ty + uy * 10), { line_width = 3 })
  -- scribble the pencil is making
  G:polyline({ tx - 56, ty + 8, tx - 44, ty + 1, tx - 34, ty + 10, tx - 22, ty + 2, tx - 12, ty + 9, tx - 3, ty + 3 }, { line_width = 2 })
end

local function draw_menu()
  local bx, bw = 48, 400
  local cx = bx + bw // 2
  -- blocked rectangles: the paper rules stop at them
  local blocks = {
    { 120, 20, 290, 160 }, { 100, 178, 296, 80 }, { 150, 262, 196, 30 },
    { bx, 296, bw, 60 }, { 120, 374, 256, 30 },
    { bx, 412, bw, 58 }, { bx, 480, bw, 58 }, { bx, 548, bw, 58 },
    { 100, 610, 296, 24 }, { bx, 640, bw, 50 }, { 160, 708, 176, 30 }, { 360, 758, 120, 34 },
  }
  -- ruled paper
  for k = 0, 21 do
    local y = 30 + 36 * k
    local cuts = {}
    for _, b in ipairs(blocks) do
      if y >= b[2] - 2 and y <= b[2] + b[4] + 2 then cuts[#cuts + 1] = { b[1] - 6, b[1] + b[3] + 6 } end
    end
    table.sort(cuts, function(p, q) return p[1] < q[1] end)
    local cur = 0
    for _, c in ipairs(cuts) do
      if c[1] - cur > 12 then G:line(cur, y, c[1], y, { line_width = 1 }) end
      if c[2] > cur then cur = c[2] end
    end
    if 480 - cur > 12 then G:line(cur, y, 480, y, { line_width = 1 }) end
  end
  -- margin lines and punch holes
  G:line(33, 0, 34, 800, { line_width = 1 })
  G:line(37, 0, 38, 800, { line_width = 1 })
  for _, hy in ipairs({ 140, 400, 660 }) do G:circle(16, hy, 8, { line_width = 2 }) end

  doodle(138, 36)
  -- handwritten title with a double underline
  htext('Sudoku', 116, 184, 34, 52, 12, 3, 5)
  wline(112, 246, 388, 244, 11, 2)
  wline(126, 253, 372, 252, 12, 1)
  local info = LABEL[S.lv] .. '  #' .. S.idx .. '  ' .. fmt_time(S.elapsed)
  if S.done then info = info .. '  solved' end
  ctext(cx, 277, info, 'small')

  -- Resume with a hand drawn arrow
  wbutton(bx, 296, bw, 60, 21, S.done and 'Show solved board' or 'Resume', 'large', function()
    MENU_CONF = nil
    S.screen = 'game'
    t_mark = now_s()
  end)
  wline(bx + 22, 326, bx + 54, 326, 22, 3)
  G:polyline({ bx + 44, 316, bx + 55, 326, bx + 44, 337 }, { line_width = 3 })

  ctext(cx, 389, 'Start a new puzzle', 'small')
  G:polyline({ cx - 70, 400, cx - 52, 397, cx - 34, 401, cx - 16, 397, cx + 2, 401, cx + 20, 397, cx + 38, 401, cx + 56, 398, cx + 70, 400 }, { line_width = 1 })

  local fresh = S.done or #UNDO == 0
  for k, lv in ipairs(LEVELS) do
    local y = 412 + (k - 1) * 68
    local label = LABEL[lv]
    if MENU_CONF == lv then label = 'Tap again to replace' end
    wbutton(bx, y, bw, 58, 30 + k * 7, label, 'medium', function()
      if MENU_CONF == lv or fresh then
        MENU_CONF = nil
        new_puzzle(lv)
        S.screen = 'game'
      else
        MENU_CONF = lv
      end
    end)
    -- difficulty as hand drawn stars, 1 to 3
    for i = 1, k do
      wstar(bx + bw - 30 - (i - 1) * 28, y + 29, 10, 90 + k * 4 + i)
    end
  end
  if MENU_CONF then ctext(cx, 622, 'This puzzle is unfinished.', 'small') end

  -- conflict marks toggle with a hand drawn checkbox
  local ty = 640
  wbutton(bx, ty, bw, 50, 71, S.check and 'Conflict marks: on' or 'Conflict marks: off', 'medium', function()
    MENU_CONF = nil
    S.check = not S.check
  end)
  wbox(bx + 20, ty + 13, 24, 24, 73)
  if S.check then G:polyline({ bx + 24, ty + 25, bx + 31, ty + 34, bx + 52, ty + 4 }, { line_width = 3 }) end

  -- solved count with a star
  local st = 'Solved: ' .. S.solved
  local f = font('small')
  local total = tw(st, f) + 28
  local sx = cx - total // 2
  wstar(sx + 10, 723, 11, 120)
  G:text(sx + 28, 723 - lh('small') // 2, st, { font = f })
  rtext(480 - GX, 800 - 34, 'v' .. VERSION, 'small')
end

local function draw_all(c, gg)
  G = gg or rawget(_G, 'g')
  if not G then return end
  HITS = {}
  tick()
  G:clear(0)
  if S.screen == 'menu' then draw_menu(); return end
  -- header
  G:text(GX, TOP + 4, 'Sudoku', { font = font('large') })
  rtext(480 - GX, TOP + 8, LABEL[S.lv] .. '  #' .. S.idx .. '  ' .. fmt_time(S.elapsed))
  draw_grid()
  -- digit pad with remaining counts
  local n = counts(S.cells)
  for d = 1, 9 do
    local x = PAD_X + (d - 1) * (PAD_W + PAD_GAP)
    local left = 9 - n[d]
    frame(x, PAD_Y, PAD_W, PAD_H, 2)
    ctext(x + PAD_W // 2, PAD_Y + 22, tostring(d), 'large')
    if left > 0 then
      ctext(x + PAD_W // 2, PAD_Y + PAD_H - 14, tostring(left), 'small')
    else
      bar(x + 10, PAD_Y + PAD_H - 14, PAD_W - 20, 3)
    end
    hit(x, PAD_Y, PAD_W, PAD_H, function()
      if S.sel then set_cell(S.sel, tostring(d)) else msg = 'Tap a cell first' end
    end)
  end
  -- actions
  local aw = (480 - 2 * GX - 2 * 6) // 3
  local acts = {
    { 'Undo', undo },
    { 'Erase', function() if S.sel then set_cell(S.sel, '0') else msg = 'Tap a cell first' end end },
    { 'Menu', function() tick(); MENU_CONF = nil; S.screen = 'menu' end },
  }
  for k, a in ipairs(acts) do
    button(GX + (k - 1) * (aw + 6), ACT_Y, aw, ACT_H, a[1], a[2])
  end
  -- flag row: Flag, or while a flag is set: Clear flag and Rewind
  local fw = 480 - 2 * GX
  if S.flag then
    local hw = (fw - 6) // 2
    button(GX, FLAG_Y, hw, FLAG_H, 'Clear flag', flag_clear)
    button(GX + hw + 6, FLAG_Y, hw, FLAG_H, 'Rewind', flag_rewind)
  elseif S.arm then
    button(GX, FLAG_Y, fw, FLAG_H, 'Place a digit to flag it', flag_button)
    frame(GX + 5, FLAG_Y + 5, fw - 10, FLAG_H - 10, 2)
  else
    button(GX, FLAG_Y, fw, FLAG_H, 'Flag', flag_button)
  end
  -- footer
  local fy = FLAG_Y + FLAG_H + 22
  if S.done then
    ctext(240, fy, 'Solved in ' .. fmt_time(S.elapsed) .. '. Menu for a new one.', 'medium')
  elseif msg then
    ctext(240, fy, msg, 'medium')
  elseif S.flag then
    ctext(240, fy, 'Testing a guess. Rewind undoes it.', 'small')
  elseif S.arm then
    ctext(240, fy, 'Next digit you place sets the flag.', 'small')
  else
    ctext(240, fy, 'Solved: ' .. S.solved, 'small')
  end
end

local err_text = nil
function on_draw(c, gg)
  local ok, e = pcall(draw_all, c, gg)
  if ok then
    if err_text then   -- an input error: keep it on screen for a device photo
      pcall(function() G:text_box(10, 740, 460, 56, 'Error: ' .. err_text, { font = font('small') }) end)
    end
  else
    err_text = tostring(e)
    pcall(function()
      G = gg or rawget(_G, 'g')
      G:clear(0)
      G:text_box(10, 10, 460, 700, 'Error: ' .. err_text, { font = font('small') })
    end)
  end
end

------------------------------------------------------------------ input

local function tap(x, y)
  for k = #HITS, 1, -1 do
    local h = HITS[k]
    if x >= h[1] and x < h[1] + h[3] and y >= h[2] and y < h[2] + h[4] then
      h[5](x, y)
      return true
    end
  end
  return false
end

local last_key, last_key_ms = nil, nil
local function key_accepted(ev)
  local ph = ev.phase or ev.action or ev.state
  if ph == 'up' or ph == 'release' or ph == 'released' or ev.pressed == false or ev.down == false then return false end
  local t = tonumber(ev.time_ms)
  if t and last_key == ev.key and last_key_ms and t - last_key_ms >= 0 and t - last_key_ms < 250 then return false end
  last_key, last_key_ms = ev.key, t
  return true
end

local function move(dr, dc)
  if not S.sel then S.sel = ci(4, 4); return end
  local r, c = (S.sel - 1) // 9, (S.sel - 1) % 9
  r = (r + dr) % 9; c = (c + dc) % 9
  S.sel = ci(r, c)
end

local function input_all(_, ev)
  if type(ev) ~= 'table' then return false end
  if ev.type == 'key' and ev.key == 'back' then
    local st = ev.phase or ev.state
    if S.screen == 'game' then      -- back from the board opens the menu
      if st ~= nil and st ~= 'up' and st ~= 'release' and st ~= 'released' then
        tick(); MENU_CONF = nil; S.screen = 'menu'
        save_state()
        pcall(function() ctx:invalidate() end)
      end
      return true
    end
    return st ~= nil and st ~= 'up'
  end
  if ev.type == 'key' and S.screen == 'menu' then return true end
  if ev.type == 'key' then
    if not key_accepted(ev) then return true end
    local k = ev.key
    if k == 'up' then move(-1, 0) elseif k == 'down' then move(1, 0)
    elseif k == 'left' then move(0, -1) elseif k == 'right' then move(0, 1) end
  elseif ev.type == 'pointer' and ev.phase == 'up' and (ev.gesture == nil or ev.gesture == 'tap' or ev.gesture == 'double_tap') then
    tap(ev.x or 0, ev.y or 0)
  else
    return true
  end
  save_state()
  pcall(function() ctx:invalidate() end)
  return true
end

function on_input(c, ev)
  local ok, r = pcall(input_all, c, ev)
  if ok then return r end
  err_text = tostring(r)
  pcall(function() ctx:invalidate() end)
  return true
end

function on_load(c)
  c = c or ctx
  local t = read_saved()
  for _, lv in ipairs(LEVELS) do
    local n = t and math.tointeger(tonumber(t['next_' .. lv]))
    if not n then
      -- first run: start at a clock-dependent place so puzzles do not always begin at #1
      n = 1 + (now_s() + #lv * 7) % PER
    end
    S['next_' .. lv] = n
  end
  if t and t.givens and #t.givens == 81 and t.cells and #t.cells == 81 and PZ[t.lv or ''] then
    S.lv = t.lv
    S.idx = math.tointeger(tonumber(t.idx)) or 1
    S.givens = t.givens
    S.cells = t.cells
    S.sel = math.tointeger(tonumber(t.sel))
    if S.sel == 0 then S.sel = nil end
    S.check = t.check ~= 'false'
    S.solved = math.tointeger(tonumber(t.solved)) or 0
    S.elapsed = tonumber(t.elapsed) or 0
    S.done = t.done == 'true'
    UNDO = {}
    for i, d in (t.undo or ''):gmatch('(%d+):(%d)') do
      UNDO[#UNDO + 1] = { math.tointeger(tonumber(i)), d }
    end
    S.flag = nil
    local fc, fu, fb = (t.flag or ''):match('^(%d+):(%d+):(%d+)$')
    if fc and #fb == 81 and not S.done then
      S.flag = { cell = math.tointeger(tonumber(fc)), ulen = math.tointeger(tonumber(fu)), cells = fb }
      if S.flag.ulen > #UNDO then S.flag = nil end
    end
    S.arm = t.arm == 'true' and not S.flag and not S.done
    t_mark = now_s()
  else
    new_puzzle('easy')
  end
end

function on_leave()
  tick()
  save_state()
end

if rawget(_G, '__TEST') then
  __TEST.api = { S = S, UNDO = function() return UNDO end, set_cell = set_cell, undo = undo,
                 flag_button = flag_button, flag_clear = flag_clear, flag_rewind = flag_rewind,
                 new_puzzle = new_puzzle, save_state = save_state, err = function() return err_text end }
end
