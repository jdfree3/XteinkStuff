-- Sudoku (gridsudoku). Puzzles are generated offline with unique solutions and a technique rating.
local PZ = require('puzzles')
local cv = require('canvas')
local LEVELS = { 'easy', 'medium', 'hard' }
local LABEL = { easy = 'Easy', medium = 'Medium', hard = 'Hard' }
local PER = 160

local TOP, W, H = 8, 480, 792                  -- art is one 480 x 792 image drawn at y = TOP
local CELL, BX, BY = 51, 7, 92                  -- one raised board, 465 px square
local BOARD = 9 * CELL + 6
local PAD_Y, PAD_W, PAD_H, PAD_GAP, PAD_X = 576, 47, 80, 5, 8
local ACT_Y, ACT_H = 672, 56
local VERSION = '@VERSION@'

-- S.screen = 'menu' (shown on launch), 'game' (the board) or 'stats'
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
local tick, record_solve, count_stat, new_puzzle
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

------------------------------------------------------------------ stats

local ST = {}
local ST_KEYS = { 'easy_n', 'easy_time', 'easy_best', 'medium_n', 'medium_time', 'medium_best',
                  'hard_n', 'hard_time', 'hard_best', 'streak', 'max_streak', 'last_day', 'flags', 'rewinds' }

local function days_from_civil(y, m, d)
  if m <= 2 then y = y - 1 end
  local era = y // 400
  local yoe = y - era * 400
  local doy = (153 * ((m + 9) % 12) + 2) // 5 + d - 1
  return era * 146097 + yoe * 365 + yoe // 4 - yoe // 100 + doy - 719468
end

-- local calendar day number, 0 when the clock is not set
local function today()
  local ok, t = pcall(function() return ctx.clock:now() end)
  if not ok or type(t) ~= 'table' then return 0 end
  local y = math.tointeger(tonumber(t.year))
  local m, d = math.tointeger(tonumber(t.month)), math.tointeger(tonumber(t.day))
  if y and m and d and y >= 2024 then return days_from_civil(y, m, d) end
  return (math.tointeger(tonumber(t.local_sec) or tonumber(t.epoch_sec)) or 0) // 86400
end

local function load_stats()
  local ok, s = pcall(function() return ctx.storage:read('stats.txt') end)
  local t = {}
  if ok and type(s) == 'string' then
    for k, v in s:gmatch('([%w_]+)=([^\n]*)') do t[k] = v end
  end
  ST = { days = {} }
  for _, k in ipairs(ST_KEYS) do ST[k] = math.floor(tonumber(t[k]) or 0) end
  for d, n in (t.days or ''):gmatch('(%d+):(%d+)') do
    ST.days[math.tointeger(tonumber(d))] = math.tointeger(tonumber(n))
  end
end

local function save_stats()
  pcall(function()
    local out = {}
    for _, k in ipairs(ST_KEYS) do out[#out + 1] = k .. '=' .. ST[k] end
    local days = {}
    for d, n in pairs(ST.days) do
      if d > ST.last_day - 14 then days[#days + 1] = d .. ':' .. n end
    end
    out[#out + 1] = 'days=' .. table.concat(days, ',')
    ctx.storage:write('stats.txt', table.concat(out, '\n'))
  end)
end

function record_solve(lv, secs)
  secs = math.max(1, math.floor(secs))
  S.best_new = ST[lv .. '_best'] == 0 or secs < ST[lv .. '_best']
  ST[lv .. '_n'] = ST[lv .. '_n'] + 1
  ST[lv .. '_time'] = ST[lv .. '_time'] + secs
  if S.best_new then ST[lv .. '_best'] = secs end
  local d = today()
  if d > 0 then
    if ST.last_day == d - 1 then ST.streak = ST.streak + 1
    elseif ST.last_day ~= d then ST.streak = 1 end
    ST.last_day = d
    ST.days[d] = (ST.days[d] or 0) + 1
    if ST.streak > ST.max_streak then ST.max_streak = ST.streak end
  end
  save_stats()
end

function count_stat(k) ST[k] = (ST[k] or 0) + 1; save_stats() end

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
  S.best_new = false
  UNDO = {}
  t_mark = now_s()
  msg = nil
end

function new_puzzle(lv)
  lv = lv or S.lv
  local n = S['next_' .. lv] or 1
  if n > PER then n = 1 end
  S['next_' .. lv] = n + 1
  start_puzzle(lv, n)
end

function tick()
  local t = now_s()
  if t_mark and t > t_mark and not S.done and S.screen == 'game' then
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
    count_stat('flags')
  end
  if is_solved(S.cells) then
    tick()
    S.done = true
    S.flag = nil
    S.arm = false
    S.solved = S.solved + 1
    record_solve(S.lv, S.elapsed)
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
  count_stat('rewinds')
  S.cells = f.cells
  while #UNDO > f.ulen do table.remove(UNDO) end
  S.sel = f.cell
  S.flag = nil
  S.arm = false
  msg = nil
end

------------------------------------------------------------------ drawing
-- Same look as NYT Games: rounded blocks with dotted shadows and block lettering (canvas.lua draws
-- them as one image), native text on top.

local LH = { small = 20, medium = 24, large = 30 }
local function font(n) return ctx.fonts and ctx.fonts[n] end
local function tw(name, s)
  local ok, w = pcall(function() return font(name):measure(s) end)
  if ok and type(w) == 'number' and w > 0 then return w end
  return 13 * #s
end

local TEXTS = {}
local function text(x, y, s, name) TEXTS[#TEXTS + 1] = { x, y, s, name or 'medium' } end
local function ctext(cx, y, s, name) name = name or 'medium'; text(cx - tw(name, s) // 2, y, s, name) end
local function rtext(right, y, s, name) text(right - tw(name, s), y, s, name) end
local function hit(x, y, w, h, fn) HITS[#HITS + 1] = { x, y + TOP, w, h, fn } end

local function raised(x, y, w, h, r, th, d)
  cv.shadow(x, y, w, h, r, d or 5)
  cv.box(x, y, w, h, r, th or 2)
end
local function button(x, y, w, h, label, name, fn, th)
  name = name or 'medium'
  raised(x, y, w, h, 12, th or 2)
  ctext(x + w // 2, y + (h - LH[name]) // 2, label, name)
  if fn then hit(x, y, w, h, fn) end
end

local function fmt_time(s)
  s = math.floor(s)
  if s >= 3600 then return string.format('%d:%02d:%02d', s // 3600, s % 3600 // 60, s % 60) end
  return string.format('%d:%02d', s // 60, s % 60)
end

local function go_menu()
  tick()
  MENU_CONF = nil
  S.screen = 'menu'
end

local function topbar(label, sub)
  hit(0, 0, 130, 66, go_menu)
  raised(12, 8, 46, 46, 10, 2, 4)
  cv.line(39, 20, 29, 31, 3); cv.line(29, 31, 39, 42, 3)
  cv.word('title', W // 2, 31, label)
  if sub then ctext(W // 2, 60, sub, 'small') end
end

------------------------------------------------------------------ board

local function cell_xy(r, c) return BX + 3 + c * CELL, BY + 3 + r * CELL end

-- one quiet board: a single raised frame, hairline cells, heavier box lines
local function draw_board()
  cv.base(true)                             -- frame, grid and givens: cached background
  raised(BX, BY, BOARD, BOARD, 14, 3, 5)
  for k = 1, 8 do
    local o = 3 + k * CELL
    if k % 3 == 0 then
      cv.fill(BX + o - 1, BY + 2, 3, BOARD - 4, 0)
      cv.fill(BX + 2, BY + o - 1, BOARD - 4, 3, 0)
    else
      cv.fill(BX + o, BY + 3, 1, BOARD - 6, 0)
      cv.fill(BX + 3, BY + o, BOARD - 6, 1, 0)
    end
  end
  cv.base(false)
  local bad = S.check and conflicts(S.cells) or {}
  local seld = S.sel and S.cells:sub(S.sel, S.sel) or '0'
  for r = 0, 8 do
    for c = 0, 8 do
      local i = ci(r, c)
      local x, y = cell_xy(r, c)
      local d = S.cells:sub(i, i)
      local given = S.givens:sub(i, i) ~= '0'
      -- same row, column or box as the selection: a small dot in the top left corner
      if S.sel and i ~= S.sel then
        local sr, sc = (S.sel - 1) // 9, (S.sel - 1) % 9
        if r == sr or c == sc or (r // 3 == sr // 3 and c // 3 == sc // 3) then cv.disc(x + 8, y + 8, 2) end
      end
      if i == S.sel then
        cv.line(x + 5, y + 4, x + CELL - 5, y + 4, 4); cv.line(x + 5, y + CELL - 4, x + CELL - 5, y + CELL - 4, 4)
        cv.line(x + 4, y + 5, x + 4, y + CELL - 5, 4); cv.line(x + CELL - 4, y + 5, x + CELL - 4, y + CELL - 5, 4)
      elseif d ~= '0' and d == seld then
        cv.ring(x + CELL // 2 - 19, y + CELL // 2 - 19, 41, 41, 20, 3)               -- same digit: solid ring
      end
      if d ~= '0' then
        -- givens are bold, your digits are light
        cv.base(given)
        cv.word(given and 'digit' or 'pen', x + CELL // 2 + 1, y + CELL // 2 + 1, d)
        cv.base(false)
        if S.flag and S.flag.cells:sub(i, i) ~= d then                               -- trial digit: bar below
          cv.fill(x + CELL // 2 - 6, y + CELL - 9, 13, 2, 0)
        end
        if bad[i] then cv.disc(x + CELL - 9, y + 10, 4) end
      end
      if S.flag and S.flag.cell == i then
        cv.line(x + 8, y + CELL - 20, x + 8, y + CELL - 6, 2)
        for k = 0, 8 do cv.fill(x + 9, y + CELL - 20 + k, 9 - math.abs(4 - k) * 2 + 1, 1, 0) end
      end
      hit(x, y, CELL, CELL, function() S.sel = i; msg = nil end)
    end
  end
end

local function draw_solved_card()
  raised(24, PAD_Y, 432, 118, 18, 3, 8)
  cv.word('title', W // 2, PAD_Y + 30, 'Solved')
  ctext(W // 2, PAD_Y + 54, LABEL[S.lv] .. ' #' .. S.idx .. ' in ' .. fmt_time(S.elapsed))
  ctext(W // 2, PAD_Y + 86, S.best_new and 'New best time' or ('Puzzles solved: ' .. S.solved), 'small')
  button(24, 710, 208, 56, 'New puzzle', 'medium', function() new_puzzle(S.lv) end)
  button(248, 710, 208, 56, 'Menu', 'medium', go_menu)
end

local function draw_game()
  cv.base(true)
  topbar(LABEL[S.lv], '#' .. S.idx .. '   ' .. fmt_time(S.elapsed))
  draw_board()
  if S.done then draw_solved_card(); return end
  local n = counts(S.cells)
  cv.base(true)                             -- pad and buttons rarely change
  for d = 1, 9 do
    local x = PAD_X + (d - 1) * (PAD_W + PAD_GAP)
    cv.box(x, PAD_Y, PAD_W, PAD_H, 10, 2)
    cv.word('digit', x + PAD_W // 2, PAD_Y + 26, tostring(d))
    local left = 9 - n[d]                   -- how many of this digit are still to be placed
    if left > 0 then ctext(x + PAD_W // 2, PAD_Y + PAD_H - 30, tostring(left), 'small')
    else cv.fill(x + 12, PAD_Y + PAD_H - 20, PAD_W - 24, 4, 2) end
    hit(x, PAD_Y, PAD_W, PAD_H, function()
      if S.sel then set_cell(S.sel, tostring(d)) else msg = 'Tap a cell first' end
    end)
  end
  local acts = {
    { 'Undo', undo },
    { 'Erase', function() if S.sel then set_cell(S.sel, '0') else msg = 'Tap a cell first' end end },
  }
  if S.flag then
    acts[3] = { 'Clear', flag_clear }
    acts[4] = { 'Rewind', flag_rewind }
  else
    acts[3] = { 'Flag', flag_button, S.arm and 6 or 2 }
  end
  local gap = 10
  local bw = (456 - (#acts - 1) * gap) // #acts
  for k, a in ipairs(acts) do
    button(12 + (k - 1) * (bw + gap), ACT_Y, bw, ACT_H, a[1], 'medium', a[2], a[3])
  end
  if msg then ctext(W // 2, 750, msg, 'small')
  elseif S.arm then ctext(W // 2, 750, 'Next digit sets the flag', 'small') end
end

------------------------------------------------------------------ menu

local function mini_board(x, y)
  for r = 0, 8 do
    for c = 0, 8 do
      local ax, ay = x + c * 10 + (c // 3) * 4, y + r * 10 + (r // 3) * 4
      if S.cells:sub(ci(r, c), ci(r, c)) ~= '0' then cv.fill(ax, ay, 8, 8, 2)
      else cv.box(ax, ay, 8, 8, 2, 1) end
    end
  end
end

local function draw_menu()
  local i = 0
  for ch in ('SUDOKU'):gmatch('.') do
    local x = 23 + i * 74
    raised(x, 24, 64, 70, 12, (i % 2 == 0) and 5 or 2, 6)
    cv.word('big', x + 32, 59, ch)
    i = i + 1
  end

  raised(24, 124, 432, 132, 18, 3, 8)
  cv.word_left('title', 46, 160, S.done and 'Solved' or 'Resume')
  text(46, 186, LABEL[S.lv] .. ' #' .. S.idx, 'medium')
  text(46, 216, fmt_time(S.elapsed), 'small')
  mini_board(338, 141)
  hit(24, 124, 432, 132, function()
    MENU_CONF = nil
    S.screen = 'game'
    t_mark = now_s()
  end)

  ctext(W // 2, 278, 'Start a new puzzle', 'small')
  local fresh = S.done or #UNDO == 0
  for k, lv in ipairs(LEVELS) do
    local y = 306 + (k - 1) * 84
    raised(24, y, 432, 70, 16, MENU_CONF == lv and 6 or 2, 6)
    if MENU_CONF == lv then
      ctext(W // 2, y + 12, 'Tap again to replace', 'medium')
      ctext(W // 2, y + 42, 'This puzzle is unfinished', 'small')
    else
      cv.word_left('title', 46, y + 35, LABEL[lv])
      for b = 1, 3 do
        local ax = 342 + (b - 1) * 30
        if b <= k then cv.fill(ax, y + 24, 22, 22, 6) else cv.box(ax, y + 24, 22, 22, 6, 2) end
      end
    end
    hit(24, y, 432, 70, function()
      if MENU_CONF == lv or fresh then
        MENU_CONF = nil
        new_puzzle(lv)
        S.screen = 'game'
      else
        MENU_CONF = lv
      end
    end)
  end

  button(24, 576, 208, 60, 'Stats', 'medium', function() MENU_CONF = nil; S.screen = 'stats' end)
  button(248, 576, 208, 60, S.check and 'Conflicts: on' or 'Conflicts: off', 'small', function()
    MENU_CONF = nil
    S.check = not S.check
  end)
  ctext(W // 2, 670, 'Puzzles solved: ' .. S.solved, 'small')
  rtext(W - 8, H - TOP - 22, VERSION, 'small')
end

------------------------------------------------------------------ stats screen

local DOW = { 'Thu', 'Fri', 'Sat', 'Sun', 'Mon', 'Tue', 'Wed' }   -- day 0 (1970-01-01) was a Thursday

local function draw_stats()
  topbar('Stats')
  local d = today()
  local streak = (d > 0 and ST.last_day >= d - 1) and ST.streak or 0
  for k, t in ipairs({ { S.solved, 'Solved' }, { streak, 'Day streak' }, { ST.max_streak, 'Best streak' } }) do
    local x = 24 + (k - 1) * 148
    raised(x, 74, 136, 100, 16, 3, 6)
    cv.word('digit', x + 68, 112, tostring(t[1]))
    ctext(x + 68, 140, t[2], 'small')
  end

  cv.word_left('title', 24, 210, 'Times')
  rtext(236, 200, 'Solved', 'small'); rtext(338, 200, 'Best', 'small'); rtext(440, 200, 'Average', 'small')
  for k, lv in ipairs(LEVELS) do
    local y = 232 + (k - 1) * 58
    raised(24, y, 432, 46, 12, 2, 5)
    local n = ST[lv .. '_n']
    text(40, y + 11, LABEL[lv], 'medium')
    rtext(236, y + 11, tostring(n), 'medium')
    rtext(338, y + 11, n > 0 and fmt_time(ST[lv .. '_best']) or 'none', 'medium')
    rtext(440, y + 11, n > 0 and fmt_time(ST[lv .. '_time'] // n) or 'none', 'medium')
  end

  cv.word_left('title', 24, 434, 'Last 7 days')
  local mx = 1
  for k = 0, 6 do mx = math.max(mx, ST.days[d - k] or 0) end
  local base = 610
  for k = 0, 6 do
    local day = d - 6 + k
    local n = ST.days[day] or 0
    local x = 34 + k * 62
    if n > 0 then
      local h = math.max(10, n * 112 // mx)
      cv.shadow(x, base - h, 40, h, 8, 4)
      cv.box(x, base - h, 40, h, 8, 2)
      ctext(x + 20, base - h - 24, tostring(n), 'small')
    end
    cv.fill(x, base + 3, 40, 3, 1)
    if d > 0 then ctext(x + 20, base + 10, DOW[day % 7 + 1], 'small') end
  end

  local total = ST.easy_time + ST.medium_time + ST.hard_time
  text(24, 664, 'Time on solved puzzles: ' .. fmt_time(total), 'small')
  text(24, 692, 'Flags set: ' .. ST.flags .. '   Rewinds: ' .. ST.rewinds, 'small')
  text(24, 734, 'Times and streaks count from', 'small')
  text(24, 756, 'version 0.4.0 on.', 'small')
end

local function draw_all(c, gg)
  G = gg or rawget(_G, 'g')
  if not G then return end
  HITS = {}
  TEXTS = {}
  tick()
  G:clear(0)
  cv.begin()
  if S.screen == 'game' then draw_game()
  elseif S.screen == 'stats' then draw_stats()
  else draw_menu() end
  local shift = { image = function(_, img, x, y) G:image(img, x, y + TOP) end }
  for _, k in ipairs({ 'rect', 'line' }) do
    shift[k] = function(_, x, y, a, b, o)
      if k == 'rect' then G:rect(x, y + TOP, a, b, o) else G:line(x, y + TOP, a, b + TOP, o) end
    end
  end
  cv.paint(shift, function(x, y, str) G:text(x, y + TOP, str, { font = font('large') }) end)
  for _, t in ipairs(TEXTS) do G:text(t[1], t[2] + TOP, t[3], { font = font(t[4]) }) end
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
    if S.screen ~= 'menu' then      -- back from the board or stats opens the menu
      if st ~= nil and st ~= 'up' and st ~= 'release' and st ~= 'released' then
        tick(); MENU_CONF = nil; S.screen = 'menu'
        save_state()
        pcall(function() ctx:invalidate() end)
      end
      return true
    end
    return st ~= nil and st ~= 'up'
  end
  if ev.type == 'key' and S.screen ~= 'game' then return true end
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
  load_stats()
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
                 new_puzzle = new_puzzle, save_state = save_state, stats = function() return ST end,
                 art = function() return cv.ops() end, err = function() return err_text end }
end
