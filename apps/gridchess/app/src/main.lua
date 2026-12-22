-- Chess (gridchess) for XTOS Licorice, API 2.x, on tools/gamekit.
-- Home, Lichess puzzles sorted by difficulty (with progress), a game against the reader, two players.
-- The rules and the engine (rules.lua, engine.lua) and the pieces (pieces.lua) are from the Chess
-- apps of the Licorice toolkit (MIT); the puzzles are from the Lichess database (CC0).
-- Letter Blocks look shared with NYT Games and Sudoku: canvas.lua paints one picture, native text on top.

local R = require('rules')
local E = require('engine')
local cv = require('canvas')

local W, H = 480, 792
local TOP = 8                       -- the picture starts 8 px down; everything below is in picture pixels
local SQ, BX, BY = 57, 9, 88        -- one raised board, 462 px square
local PIC = 60                      -- a board piece picture
local BTN_Y, BTN_H = 700, 58
local SLICE_MS = 200
local VERSION = '@VERSION@'

local BANKS = {
  { file = 'mate1.txt', label = 'Mate in 1', note = 'Checkmate in one move' },
  { file = 'mate2.txt', label = 'Mate in 2', note = 'Checkmate in two moves' },
  { file = 'easy.txt', label = 'Easy', note = 'Rated 800 to 1200' },
  { file = 'medium.txt', label = 'Medium', note = 'Rated 1200 to 1600' },
  { file = 'hard.txt', label = 'Hard', note = 'Rated 1600 to 2000' },
  { file = 'expert.txt', label = 'Expert', note = 'Rated 2000 to 2400' },
}
local PER = 400

local COUNTS = { @COUNTS@ }            -- puzzles per level, filled in by prebuild.py

local screen = 'home'          -- home, tiers, puzzle, list, play, stats, settings

-- piece sets: board ink and mask, home card ink and mask. Classic is the original art.
local SETS = { { id = 'classic', name = 'Classic', i = 'pi', m = 'pm', h = 'hi', n = 'hm', off = 0 } }
for _k, s in ipairs({ { 's6', 'Arch' }, { 's7', 'Bell' }, { 's11', 'Blend' }, { 's13', 'Arcade' }, { 's16', 'Clean' },
                      { 's17', 'Slim' }, { 's18', 'Stout' }, { 's19', 'Plinth' }, { 's20', 'Dome' }, { 's21', 'Swoop' }, { 's22', 'Dome 3D', true } }) do
  local id = s[1]
  SETS[#SETS + 1] = { id = id, name = s[2], i = id .. 'i', m = id .. 'm', h = id .. 'h', n = id .. 'n', off = 8,
    d = s[3] and id .. 'd', e = s[3] and id .. 'e' }      -- shaded sets have their own dark mode art: board, home
end
-- dark: the reader inverts the whole screen, so the app draws pieces and squares the other way round
local OPT = { set = 1, dark = false }
local msg, ERR = nil, nil

------------------------------------------------------------------ asking for a redraw

-- The device sometimes drops a redraw asked for during a tap: the app moves on and the screen shows it only
-- after the next tap. So every request is repeated from a timer until one was asked for after a finished frame.
local ASKED, DRAWN = 0, 0              -- number of the last request, and the last one a frame was drawn for
local function invalidate() pcall(function() ctx:invalidate() end) end
local function refresh()
  ASKED = ASKED + 1
  local n, tries = ASKED, 0
  invalidate()
  local function again()
    if n ~= ASKED then return end      -- a newer request has its own timer
    tries = tries + 1
    local seen = DRAWN >= n
    invalidate()
    if not seen and tries < 8 then pcall(function() ctx:after(80, again) end) end
  end
  pcall(function() ctx:after(60, again) end)
end

------------------------------------------------------------------ drawing

local LH = { small = 20, medium = 24, large = 30 }
local TEXTS, HITS = {}, {}
local function tw(name, s) return kit.width(kit.font(name), s) end
local function text(x, y, s, name) TEXTS[#TEXTS + 1] = { x, y, s, name or 'medium' } end
local function ctext(cx, y, s, name) name = name or 'medium'; text(cx - tw(name, s) // 2, y, s, name) end
local function rtext(right, y, s, name) text(right - tw(name, s), y, s, name) end
local function fit(s, name, w)
  while #s > 1 and tw(name, s) > w do s = kit.drop_last(s) end
  return s
end
local function hit(x, y, w, h, fn) HITS[#HITS + 1] = { x, y + TOP, w, h, fn } end

local function raised(x, y, w, h, r, th, d)
  cv.shadow(x, y, w, h, r, d or 5)
  cv.box(x, y, w, h, r, th or 2)
end
local function button(x, y, w, h, label, name, fn, th)
  name = name or 'medium'
  raised(x, y, w, h, 12, th or 2)
  ctext(x + w // 2, y + (h - LH[name]) // 2, fit(label, name, w - 10), name)
  if fn then hit(x, y, w, h, fn) end
end
local go_back
local function topbar(label, sub)
  hit(0, 0, 130, 66, function() go_back() end)
  raised(12, 8, 46, 46, 10, 2, 4)
  cv.line(39, 20, 29, 31, 3); cv.line(29, 31, 39, 42, 3)
  cv.word('title', W // 2, 31, label)
  if sub then ctext(W // 2, 58, sub, 'small') end
end

-- a piece: its silhouette is cleared to white first, so it stands out on a dotted square
local SWAP, LOW = {}, {}
for ch in ('KQRBNP'):gmatch('.') do
  local l = ch:lower()
  SWAP[ch], SWAP[l], LOW[ch], LOW[l] = l, ch, l, l
end
-- picture set and key for a piece; own is the set's dark mode art, if it has one
local function art_of(set, own, key)
  if not OPT.dark then return set, key end
  if own then return own, key end
  return set, SWAP[key]
end
local function draw_piece(key, x, y, set)
  set = set or SETS[OPT.set]
  local ink, ch = art_of(set.i, set.d, key)
  cv.stamp(ink, x, y, ch, set.m, LOW[key])
end

------------------------------------------------------------------ boxes over the screen

local ui = { m = nil }
function ui.show(m) ui.m = m end
function ui.close() ui.m = nil end
function ui.modal() return ui.m end
-- replaces what was drawn under it: texts it covers are dropped and only its own buttons can be tapped
local function draw_modal()
  local m = ui.m
  local x, w, rh, gap = 24, 432, 58, 12
  local lines = {}
  for _k, s in ipairs(m.lines or {}) do
    for _j, l in ipairs(kit.wrap(s, 'small', w - 48)) do lines[#lines + 1] = l end
  end
  local h = 66 + #lines * 24 + 12 + #m.rows * (rh + gap) + 14
  local y = (H - h) // 2
  local keep = {}
  for _k, t in ipairs(TEXTS) do
    if t[2] + LH[t[4]] <= y or t[2] >= y + h + 8 then keep[#keep + 1] = t end
  end
  TEXTS, HITS = keep, {}
  if m.cancel then
    hit(0, -TOP, W, y + TOP, m.cancel)
    hit(0, y + h, W, H - y - h, m.cancel)
  end
  raised(x, y, w, h, 18, 4, 8)
  cv.word('title', W // 2, y + 38, m.title or '')
  for k, l in ipairs(lines) do ctext(W // 2, y + 64 + (k - 1) * 24, l, 'small') end
  local by = y + 66 + #lines * 24 + 12
  for _k, row in ipairs(m.rows) do
    local bw = (w - 40 - (#row - 1) * gap) // #row
    for k, b in ipairs(row) do button(x + 20 + (k - 1) * (bw + gap), by, bw, rh, b[1], 'medium', b[2]) end
    by = by + rh + gap
  end
end

------------------------------------------------------------------ the board

-- f, r: 0..7 (a1 = 0, 0)
local function sq_xy(f, r, flip)
  if flip then f, r = 7 - f, 7 - r end
  return BX + 3 + f * SQ, BY + 3 + (7 - r) * SQ
end

-- piece_at(f, r) -> 'K' white king, 'k' black king ... or nil; on_sq(f, r) is called for a tap.
-- Board and pieces are cached layers: markers drawn after them are cheap to change.
local function draw_board(flip, piece_at, on_sq)
  cv.base(true)
  local B = 8 * SQ + 6
  raised(BX, BY, B, B, 14, 3, 5)
  local shade, step = 0, 2
  if OPT.dark then shade, step = 1, 1 end
  for r = 0, 7 do
    for f = 0, 7 do
      local x, y = sq_xy(f, r, flip)
      if (f + r) % 2 == shade then
        cv.dots(x, y, SQ, SQ, ((f == 0 or f == 7) and (r == 0 or r == 7)) and 11 or 0, step)
        if (f == 0 or f == 7) and (r == 0 or r == 7) then      -- only the corner at the frame stays rounded
          cv.dots(x > 240 and x or x + 12, y, SQ - 12, SQ, 0, step)
          cv.dots(x, y > 300 and y or y + 12, SQ, SQ - 12, 0, step)
        end
      end
    end
  end
  for k = 0, 7 do
    local x, y = sq_xy(flip and 7 or 0, k, flip)
    cv.fill(x + 1, y + 1, 12, 14, 3, true)
    cv.word('tiny', x + 7, y + 8, tostring(k + 1))
    x, y = sq_xy(k, flip and 7 or 0, flip)
    cv.fill(x + SQ - 13, y + SQ - 15, 12, 14, 3, true)
    cv.word('tiny', x + SQ - 7, y + SQ - 8, ('abcdefgh'):sub(k + 1, k + 1))
  end
  cv.layer(2)
  local set, swap, stamp = SETS[OPT.set], OPT.dark and SWAP, cv.stamp
  local ink, mask, off = set.i, set.m, (SQ - PIC) // 2
  if swap and set.d then ink, swap = set.d, nil end
  local x0, y0 = BX + 3, BY + 3
  for r = 0, 7 do
    for f = 0, 7 do
      local x, y = x0 + (flip and 7 - f or f) * SQ, y0 + (flip and r or 7 - r) * SQ
      local key = piece_at(f, r)
      if key then stamp(ink, x + off, y + off, swap and swap[key] or key, mask, LOW[key]) end
      if on_sq then hit(x, y, SQ, SQ, function() on_sq(f, r) end) end
    end
  end
  cv.base(false)
end

local function frame_sq(f, r, flip, kind)
  local x, y = sq_xy(f, r, flip)
  if kind == 'sel' then cv.ring(x + 1, y + 1, SQ - 2, SQ - 2, 9, 4)
  elseif kind == 'hint' then cv.ring(x + 1, y + 1, SQ - 2, SQ - 2, 9, 2); cv.ring(x + 5, y + 5, SQ - 10, SQ - 10, 6, 2)
  elseif kind == 'check' then cv.ring(x, y, SQ, SQ, SQ // 2, 3)
  else
    local a, b, c, d, L = x + 1, y + 1, x + SQ - 1, y + SQ - 1, 13
    cv.fill(a, b, L, 3, 0); cv.fill(a, b, 3, L, 0); cv.fill(c - L, b, L, 3, 0); cv.fill(c - 3, b, 3, L, 0)
    cv.fill(a, d - 3, L, 3, 0); cv.fill(a, d - L, 3, L, 0); cv.fill(c - L, d - 3, L, 3, 0); cv.fill(c - 3, d - L, 3, L, 0)
  end
end

local function marker(f, r, flip, capture)
  local x, y = sq_xy(f, r, flip)
  if capture then cv.ring(x + 1, y + 1, SQ - 2, SQ - 2, SQ // 2, 3)
  else cv.disc(x + SQ // 2, y + SQ // 2, 10, true); cv.disc(x + SQ // 2, y + SQ // 2, 7) end
end

-- the card under the board: whose move, and what happened
local function status(key, title, sub)
  raised(9, 572, 462, 104, 16, 3, 6)
  draw_piece(key, 20, 594)
  cv.word_left('head', 94, 596, title)
  for k, l in ipairs(kit.wrap(sub or '', 'small', 360)) do
    if k > 2 then break end
    text(94, 614 + (k - 1) * 24, fit(l, 'small', 364), 'small')
  end
end

local function button_row(list)
  local n, gap = #list, 10
  local bw = (462 - (n - 1) * gap) // n
  for k, b in ipairs(list) do button(9 + (k - 1) * (bw + gap), BTN_Y, bw, BTN_H, b[1], 'medium', b[2]) end
end

------------------------------------------------------------------ storage and stats

-- write a file only when its content changed since the last write, and from a timer: writing inside a tap
-- holds up the redraw. on_leave writes what is still waiting.
local WROTE, WAITING, flushing = {}, {}, false
local function flush()
  flushing = false
  for name, s in pairs(WAITING) do kit.write(name, s) end
  WAITING = {}
end
local function save(name, s)
  if WROTE[name] == s then return end
  WROTE[name], WAITING[name] = s, s
  if not flushing then
    flushing = pcall(function() ctx:after(250, flush) end)
    if not flushing then flush() end
  end
end

local ST = { days = {} }
local ST_KEYS = { 'streak', 'max_streak', 'last_day' }
for k = 1, #E.LEVELS do for _j, v in ipairs({ 'w', 'l', 'd' }) do ST_KEYS[#ST_KEYS + 1] = v .. k end end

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
  local y, m, d = math.tointeger(tonumber(t.year)), math.tointeger(tonumber(t.month)), math.tointeger(tonumber(t.day))
  if y and m and d and y >= 2024 then return days_from_civil(y, m, d) end
  return 0
end
local function load_stats()
  local t = kit.kv(kit.read('stats.txt'))
  ST = { days = {} }
  for _k, k in ipairs(ST_KEYS) do ST[k] = math.floor(tonumber(t[k]) or 0) end
  for d, n in (t.days or ''):gmatch('(%d+):(%d+)') do ST.days[math.tointeger(tonumber(d))] = math.tointeger(tonumber(n)) end
end
local function save_stats()
  local out, days = {}, {}
  for _k, k in ipairs(ST_KEYS) do out[#out + 1] = k .. '=' .. ST[k] end
  for d, n in pairs(ST.days) do if d > ST.last_day - 14 then days[#days + 1] = d end end
  table.sort(days)
  for i = 1, #days do days[i] = days[i] .. ':' .. ST.days[days[i]] end
  out[#out + 1] = 'days=' .. table.concat(days, ',')
  save('stats.txt', table.concat(out, '\n'))
end
local function stat_solve()
  local d = today()
  if d == 0 then return end
  if ST.last_day == d - 1 then ST.streak = ST.streak + 1
  elseif ST.last_day ~= d then ST.streak = 1 end
  ST.last_day = d
  ST.days[d] = (ST.days[d] or 0) + 1
  if ST.streak > ST.max_streak then ST.max_streak = ST.streak end
  save_stats()
end
local function stat_game(level, r)
  local k = (r > 0 and 'w' or r < 0 and 'l' or 'd') .. level
  ST[k] = ST[k] + 1
  save_stats()
end

------------------------------------------------------------------ settings

local function load_opts()
  local t = kit.kv(kit.read('settings.txt'))
  OPT.set, OPT.dark = 1, t.dark == 'true'
  for k, s in ipairs(SETS) do if s.id == t.set then OPT.set = k end end
end
local function save_opts() save('settings.txt', 'set=' .. SETS[OPT.set].id .. '\ndark=' .. tostring(OPT.dark)) end

local function draw_settings()
  topbar('Settings')
  button(24, 68, 432, 56, OPT.dark and 'Dark mode: On' or 'Dark mode: Off', 'medium',
         function() OPT.dark = not OPT.dark; save_opts() end, OPT.dark and 5 or 2)
  ctext(W // 2, 136, 'Turn on when the reader is in dark mode.', 'small')
  cv.word_left('head', 24, 176, 'Pieces')
  for k, s in ipairs(SETS) do
    local x, y = 12 + ((k - 1) % 3) * 156, 198 + ((k - 1) // 3) * 144
    local on = k == OPT.set
    raised(x, y, 144, 130, 14, on and 5 or 1, 4)
    draw_piece('K', x + 10, y + 20, s)
    draw_piece('n', x + 74, y + 20, s)
    ctext(x + 72, y + 98, s.name, on and 'medium' or 'small')
    hit(x, y, 144, 130, function() OPT.set = k; save_opts() end)
  end
end

------------------------------------------------------------------ puzzles: data

local PZ = {
  bank = 1,
  idx = {},            -- bank -> current puzzle number
  flags = {},          -- bank -> string of PER chars: '0' not solved, '1' solved, '2' solved first try
  puzzle = nil,
  board = {}, turn = 'w', ply = 1, me = 'w',
  sel = nil, last = nil, hint = nil,
  mistakes = 0, shown = false, done = false,
  lpage = 1,
}

local function open_bank(file)
  local P = ctx.package
  if not P then return nil end
  local ok, r = pcall(function() return P:open_text(file, { max_bytes = 2000000, max_line_bytes = 512 }) end)
  if not ok or r == nil or type(r) == 'string' then return nil end
  return r
end

local function bank_count(k) return COUNTS[k] or 0 end

local AHEAD = { k = 0 }                -- lines i to i + 24 of the level read last, so Next rarely opens the file
local function read_puzzle(k, i)
  local line = AHEAD.k == k and AHEAD[i]
  if not line then
    local r = open_bank(BANKS[k].file)
    if not r then return nil end
    AHEAD = { k = k }
    for j = 1, i + 24 do
      local ok, l = pcall(function() return r:read_line() end)
      if not ok or l == nil then break end
      if j >= i then AHEAD[j] = l end
    end
    pcall(function() r:close() end)
    line = AHEAD[i]
  end
  if not line then return nil end
  local rating, fen, moves, themes = line:match('^(%d+)|([^|]+)|([^|]+)|?(.*)$')
  if not rating then return nil end
  local p = { rating = tonumber(rating), fen = fen, moves = {}, themes = themes or '' }
  for m in moves:gmatch('%S+') do p.moves[#p.moves + 1] = m end
  return p
end

local function flags_of(k)
  local f = PZ.flags[k]
  if not f or #f ~= PER then f = string.rep('0', PER); PZ.flags[k] = f end
  return f
end

local TC = {}                          -- level -> { solved, first try }, until a flag changes
local function tier_counts(k)
  local c = TC[k]
  if not c then
    local f = flags_of(k)
    local _a, zero = f:gsub('0', '')
    local _b, two = f:gsub('2', '')
    c = { #f - zero, two }
    TC[k] = c
  end
  return c[1], c[2]
end

local function set_flag(k, i, v)
  local f = flags_of(k)
  if v == '1' and f:sub(i, i) == '2' then return end      -- keep the better result
  PZ.flags[k] = f:sub(1, i - 1) .. v .. f:sub(i + 1)
  TC[k] = nil
end

local function next_unsolved(k, from)
  local f = flags_of(k)
  local n = bank_count(k)
  if n == 0 then return 1 end
  for d = 1, n do
    local i = ((from - 1 + d) % n) + 1
    if f:sub(i, i) == '0' then return i end
  end
  return (from % n) + 1
end

------------------------------------------------------------------ puzzles: board

local function psq(name) return (name:byte(2) - 49) * 8 + (name:byte(1) - 96) end
local function white(p) return p and p:upper() == p end

local function pz_set_fen(fen)
  PZ.board = {}
  local rows, side = fen:match('^(%S+) (%a)')
  local r, f = 8, 1
  for ch in rows:gmatch('.') do
    if ch == '/' then r, f = r - 1, 1
    elseif ch:match('%d') then f = f + tonumber(ch)
    else PZ.board[(r - 1) * 8 + f] = ch; f = f + 1 end
  end
  PZ.turn = side
end

local function pz_apply(uci)
  local b = PZ.board
  local from, to = psq(uci:sub(1, 2)), psq(uci:sub(3, 4))
  local p = b[from]
  if not p then return end
  local df = (to - 1) % 8 - (from - 1) % 8
  if p:lower() == 'k' and math.abs(df) == 2 then
    local rf, rt = (df > 0) and (from + 3) or (from - 4), (df > 0) and (from + 1) or (from - 1)
    b[rt], b[rf] = b[rf], nil
  end
  if p:lower() == 'p' and df ~= 0 and not b[to] then b[to + (white(p) and -8 or 8)] = nil end
  b[to], b[from] = p, nil
  local promo = uci:sub(5, 5)
  if promo ~= '' then b[to] = white(p) and promo:upper() or promo:lower() end
  PZ.turn = PZ.turn == 'w' and 'b' or 'w'
  PZ.last = { from, to }
end

local function pz_save()
  local parts = {}
  for k = 1, #BANKS do parts[#parts + 1] = k .. ':' .. (PZ.idx[k] or 1) .. ':' .. flags_of(k) end
  save('puzzles.txt', 'bank=' .. PZ.bank .. '\nply=' .. PZ.ply .. '\nmistakes=' .. PZ.mistakes ..
    '\nshown=' .. tostring(PZ.shown) .. '\ndone=' .. tostring(PZ.done) .. '\nbanks=' .. table.concat(parts, ';'))
end

local function pz_start(k, i, keep_ply)
  PZ.bank = k
  local n = bank_count(k)
  if n == 0 then PZ.puzzle = nil; msg = 'No puzzles found in the package.'; return end
  i = ((i - 1) % n) + 1
  PZ.idx[k] = i
  PZ.puzzle = read_puzzle(k, i)
  if not PZ.puzzle then msg = 'Could not read puzzle ' .. i .. '.'; return end
  pz_set_fen(PZ.puzzle.fen)
  PZ.me = PZ.turn == 'w' and 'b' or 'w'
  pz_apply(PZ.puzzle.moves[1])
  PZ.ply, PZ.sel, PZ.hint, PZ.mistakes, PZ.shown, PZ.done = 2, nil, nil, 0, false, false
  msg = nil
  if keep_ply and keep_ply > 2 then
    while PZ.ply < keep_ply and PZ.puzzle.moves[PZ.ply] do pz_apply(PZ.puzzle.moves[PZ.ply]); PZ.ply = PZ.ply + 1 end
  end
  pz_save()
end

local function pz_load()
  local t = kit.kv(kit.read('puzzles.txt'))
  for ks, i, f in (t.banks or ''):gmatch('(%d+):(%d+):([012]+)') do
    local k = tonumber(ks)
    if BANKS[k] then PZ.idx[k] = tonumber(i); PZ.flags[k] = f; TC[k] = nil end
  end
  local b = tonumber(t.bank) or 3
  if not BANKS[b] then b = 3 end
  PZ.bank = b
  PZ.keep = { ply = tonumber(t.ply), mistakes = tonumber(t.mistakes) or 0, shown = t.shown == 'true', done = t.done == 'true' }
end

local function theme_words(s)
  local out = {}
  for th in s:gmatch('%S+') do
    out[#out + 1] = (th:gsub('(%l)(%u)', '%1 %2'):gsub('(%a)(%d)', '%1 %2'):lower())
  end
  return table.concat(out, ', ')
end

local function pz_finish()
  PZ.done = true
  local k, i = PZ.bank, PZ.idx[PZ.bank] or 1
  if not PZ.shown and flags_of(k):sub(i, i) == '0' then stat_solve() end      -- new solves only, not shown ones
  set_flag(k, i, (PZ.mistakes == 0 and not PZ.shown) and '2' or '1')
  local how = PZ.shown and 'with help' or (PZ.mistakes == 0 and 'first try' or (PZ.mistakes .. ' wrong move' .. (PZ.mistakes > 1 and 's' or '')))
  msg = how:sub(1, 1):upper() .. how:sub(2) .. '. ' .. (PZ.puzzle.themes ~= '' and theme_words(PZ.puzzle.themes) or '')
  local lines = { PZ.shown and 'The solution was shown.' or (PZ.mistakes == 0 and 'First try!' or ('Solved after ' .. PZ.mistakes .. ' wrong move' .. (PZ.mistakes > 1 and 's' or '') .. '.')) }
  if PZ.puzzle.themes ~= '' then lines[#lines + 1] = kit.short(theme_words(PZ.puzzle.themes), 60) end
  ui.show({ title = PZ.shown and 'Solution shown' or 'Solved!', lines = lines,
             rows = { { { 'Next puzzle', function() ui.close(); pz_start(PZ.bank, next_unsolved(PZ.bank, PZ.idx[PZ.bank] or 1)) end },
                        { 'Close', ui.close } } },
             cancel = ui.close })
  kit.moved()
end

local function pz_play_mine()
  pz_apply(PZ.puzzle.moves[PZ.ply])
  PZ.ply = PZ.ply + 1
  if PZ.puzzle.moves[PZ.ply] then pz_apply(PZ.puzzle.moves[PZ.ply]); PZ.ply = PZ.ply + 1 end
  PZ.sel, PZ.hint = nil, nil
  if PZ.ply > #PZ.puzzle.moves then pz_finish() else msg = 'Good. Your move again.' end
  pz_save()
end

local function pz_try(from, to)
  local want = PZ.puzzle.moves[PZ.ply]
  if want and from == psq(want:sub(1, 2)) and to == psq(want:sub(3, 4)) then
    pz_play_mine()
  else
    PZ.mistakes = PZ.mistakes + 1
    PZ.sel = nil
    msg = 'Not the move. Try again.'
    pz_save()
  end
end

local function pz_hint()
  if PZ.done or not PZ.puzzle then return end
  local want = PZ.puzzle.moves[PZ.ply]
  if not PZ.hint then PZ.hint = { psq(want:sub(1, 2)) }; msg = 'Hint: move the framed piece.'
  else PZ.hint = { psq(want:sub(1, 2)), psq(want:sub(3, 4)) }; msg = 'Hint: from the framed square to the other.' end
end

------------------------------------------------------------------ puzzles: screens

local function pz_goto(k, i)
  pz_start(k, i)
  screen = 'puzzle'
end

local function pz_next() pz_start(PZ.bank, next_unsolved(PZ.bank, PZ.idx[PZ.bank] or 1)) end

local function pz_tap(f, r)
  if PZ.done or not PZ.puzzle then return end
  local s = r * 8 + f + 1
  local p = PZ.board[s]
  if p and white(p) == (PZ.me == 'w') then
    PZ.sel = (PZ.sel ~= s) and s or nil
    msg = nil
  elseif PZ.sel then
    pz_try(PZ.sel, s)
  end
end

local function draw_puzzle()
  local P = PZ
  cv.base(true)
  topbar(BANKS[P.bank].label, '#' .. (P.idx[P.bank] or 1) .. (P.puzzle and '   rating ' .. P.puzzle.rating or ''))
  cv.base(false)
  if P.puzzle then
    local flip = P.me == 'b'
    draw_board(flip, function(f, r) return P.board[r * 8 + f + 1] end, pz_tap)
    local function mark(q, kind) frame_sq((q - 1) % 8, (q - 1) // 8, flip, kind) end
    if P.last then for _k, q in ipairs(P.last) do mark(q, 'last') end end
    if P.sel then mark(P.sel, 'sel') end
    if P.hint then for _k, q in ipairs(P.hint) do mark(q, 'hint') end end
    status(P.me == 'w' and 'K' or 'k', P.done and (P.shown and 'Solution shown' or 'Solved!') or (P.me == 'w' and 'White' or 'Black') .. ' to move',
      msg or 'Find the best move.')
  else
    ctext(W // 2, 300, msg or 'No puzzle.', 'small')
  end
  cv.base(true)
  button_row({
    { 'Hint', pz_hint },
    { 'Show', function() if not PZ.done and PZ.puzzle then PZ.shown = true; pz_play_mine() end end },
    { 'Next', pz_next },
    { 'List', function() PZ.lpage = ((PZ.idx[PZ.bank] or 1) - 1) // 40 + 1; screen = 'list' end },
  })
  cv.base(false)
end

-- tiers
local function draw_tiers()
  topbar('Puzzles')
  for k, b in ipairs(BANKS) do
    local y = 74 + (k - 1) * 118
    local s = tier_counts(k)
    local n = bank_count(k)
    raised(24, y, 432, 102, 16, 2, 6)
    cv.word_left('head', 44, y + 27, b.label)
    text(44, y + 45, b.note, 'small')
    rtext(436, y + 17, s .. ' of ' .. n, 'small')
    cv.box(44, y + 75, 392, 14, 7, 2)
    if n > 0 and s > 0 then cv.fill(47, y + 78, math.max(8, 386 * s // n), 8, 4) end
    hit(24, y, 432, 102, function()
      local cur = PZ.idx[k]
      pz_goto(k, cur and (flags_of(k):sub(cur, cur) == '0' and cur or next_unsolved(k, cur)) or 1)
    end)
  end
end

-- list of puzzles of the level: 5 x 8 tiles per page
local function draw_list()
  local k = PZ.bank
  local n = bank_count(k)
  local pages = math.max(1, (n + 39) // 40)
  local s = tier_counts(k)
  topbar(BANKS[k].label, s .. ' of ' .. n .. ' solved')
  local f = flags_of(k)
  local cur = PZ.idx[k] or 1
  for j = 0, 39 do
    local i = (PZ.lpage - 1) * 40 + j + 1
    if i > n then break end
    local x, y = 24 + (j % 5) * 88, 92 + (j // 5) * 72
    local fl = f:sub(i, i)
    local solved = fl ~= '0'
    if solved then cv.shadow(x, y, 78, 60, 10, 4) end
    cv.box(x, y, 78, 60, 10, i == cur and 5 or (solved and 2 or 1))
    cv.word('num', x + 39, y + (solved and 20 or 30), tostring(i))
    if solved then
      cv.line(x + 30, y + 41, x + 36, y + 47, 3); cv.line(x + 36, y + 47, x + 48, y + 35, 3)
      if fl == '2' then cv.fill(x + 16, y + 52, 46, 3, 1) end
    end
    hit(x, y, 78, 60, function() pz_goto(k, i) end)
  end
  if PZ.lpage > 1 then button(24, 684, 136, 56, 'Back 40', 'small', function() PZ.lpage = PZ.lpage - 1 end) end
  if PZ.lpage < pages then button(320, 684, 136, 56, 'Next 40', 'small', function() PZ.lpage = PZ.lpage + 1 end) end
  ctext(W // 2, 702, PZ.lpage .. ' of ' .. pages, 'small')
  ctext(W // 2, 756, 'Check: solved. Bar: first try.', 'small')
end

------------------------------------------------------------------ the game against the reader

local G = {
  pos = R.from_fen(R.START), history = {}, keys = {}, mode = 'ai', level = 2, me = 1,
  sel = nil, targets = {}, hint = nil, last = nil, result = nil, think = nil, started = false,
}
local start_thinking
local new_game_menu

local LETTER = { 'p', 'n', 'b', 'r', 'q', 'k' }
local function side_name(s) return s > 0 and 'White' or 'Black' end

local function g_save()
  local t = {}
  for i, h in ipairs(G.history) do t[i] = R.uci(h.m) end
  save('game.txt', 'mode=' .. G.mode .. '\nlevel=' .. G.level .. '\nme=' .. G.me .. '\ncounted=' .. tostring(G.counted or false) .. '\nmoves=' .. table.concat(t, ' '))
end

local function g_popup()
  local r, why = G.result.r, G.result.why
  local title
  if r == 0 then title = 'Draw'
  elseif G.mode == 'ai' then title = (r == G.me) and 'You won!' or 'You lost'
  else title = side_name(r) .. ' wins' end
  ui.show({ title = title, lines = { (why:sub(1, 1):upper() .. why:sub(2)) .. '.' },
             rows = { { { 'New game', function() ui.close(); new_game_menu() end }, { 'Close', ui.close } } },
             cancel = ui.close })
end

local function g_check_end()
  local r, why = R.outcome(G.pos, G.keys)
  G.result = r and { r = r, why = why } or nil
  if not G.result then return end
  if r == 0 then msg = why:sub(1, 1):upper() .. why:sub(2) .. '.'
  elseif G.mode == 'ai' then msg = (r == G.me and 'You win!' or 'The computer wins.')
  else msg = side_name(r) .. ' wins.' end
end

local function g_play(m)
  local san = R.san(G.pos, m)
  local u = R.make(G.pos, m)
  G.history[#G.history + 1] = { m = m, u = u, san = san }
  G.keys[#G.keys + 1] = R.key(G.pos)
  G.last = { R.move_from(m), R.move_to(m) }
  G.sel, G.targets, G.hint = nil, {}, nil
  msg = nil
  g_check_end()
  if G.result and not G.loading then
    if G.mode == 'ai' and not G.counted then      -- a game counts once, also when it is undone and replayed
      G.counted = true
      stat_game(G.level, G.result.r * G.me)
    end
    g_popup()
  end
  kit.moved()
end

local function g_after_move()
  g_save()
  if G.mode == 'ai' and not G.result and G.pos.side ~= G.me then start_thinking('move') end
end

local function g_new(mode, lv, side)
  G.think = nil
  G.mode, G.level, G.me = mode, lv or G.level, side or 1
  G.pos = R.from_fen(R.START)
  G.history, G.keys = {}, { R.key(G.pos) }
  G.sel, G.targets, G.hint, G.last, G.result = nil, {}, nil, nil, nil
  G.started, G.counted = true, false
  if G.mode == 'ai' then msg = 'You play ' .. side_name(G.me) .. ' against the computer (' .. E.LEVELS[G.level].name .. ').'
  else msg = 'Two players: White starts.' end
  screen = 'play'
  g_after_move()
end

local function g_undo()
  G.think = nil
  if #G.history == 0 then return end
  repeat
    local h = table.remove(G.history)
    R.unmake(G.pos, h.m, h.u)
    table.remove(G.keys)
  until #G.history == 0 or G.mode ~= 'ai' or G.pos.side == G.me
  local h = G.history[#G.history]
  G.last = h and { R.move_from(h.m), R.move_to(h.m) } or nil
  G.sel, G.targets, G.hint, G.result = nil, {}, nil, nil
  msg = 'Move taken back.'
  g_check_end()
  g_save()
  if G.mode == 'ai' and G.pos.side ~= G.me then start_thinking('move') end
end

local function g_load()
  local t = kit.kv(kit.read('game.txt'))
  if not t.mode then return end
  local lv = tonumber(t.level)
  if not E.LEVELS[lv or 0] then lv = 2 end
  G.think = nil
  G.mode = t.mode == 'two' and 'two' or 'ai'
  G.level = lv
  G.me = tonumber(t.me) == -1 and -1 or 1
  G.pos = R.from_fen(R.START)
  G.history, G.keys = {}, { R.key(G.pos) }
  G.counted = t.counted == 'true'
  G.loading = true
  for s in (t.moves or ''):gmatch('%S+') do
    local mv = R.from_uci(G.pos, s)
    if not mv then break end
    g_play(mv)
  end
  G.loading = false
  G.sel, G.targets, G.hint = nil, {}, nil
  g_check_end()
  msg = nil
  G.started = #G.history > 0 or true
end

local function g_step(c)
  local th = G.think
  if not th then return end
  if DRAWN < ASKED and (th.wait or 0) < 12 then      -- show the player's move before thinking
    th.wait = (th.wait or 0) + 1
    pcall(function() ctx:after(50, g_step) end)
    return
  end
  local ok, best = coroutine.resume(th.co)
  if G.think ~= th then return end
  if not ok then G.think = nil; ERR = tostring(best); refresh(); return end
  if coroutine.status(th.co) ~= 'dead' then
    pcall(function() ctx:after(15, g_step) end)
    return
  end
  G.think = nil
  if not best then refresh(); return end
  if th.kind == 'move' then
    g_play(best)
    g_save()
  else
    G.hint = { R.move_from(best), R.move_to(best) }
    msg = 'Hint: ' .. R.san(G.pos, best)
  end
  refresh()
end

start_thinking = function(kind)
  local copy = R.from_fen(R.to_fen(G.pos))
  local lv = kind == 'hint' and 3 or G.level
  local limit = kind == 'hint' and 2000 or nil
  local co = coroutine.create(function()
    return E.think(copy, lv, { clock = function() return kit.now_ms() or 0 end, slice_ms = SLICE_MS, limit_ms = limit })
  end)
  G.think = { co = co, kind = kind }
  pcall(function() ctx:after(150, g_step) end)
end

local function g_flip() return G.mode == 'ai' and G.me < 0 end

local function g_recent()
  local out = {}
  local first = math.max(1, #G.history - 3)
  for i = first, #G.history do
    local n = (i + 1) // 2
    if i % 2 == 1 then out[#out + 1] = n .. '. ' .. G.history[i].san
    elseif i == first then out[#out + 1] = n .. '... ' .. G.history[i].san
    else out[#out] = out[#out] .. ' ' .. G.history[i].san end
  end
  return table.concat(out, '   ')
end

local function g_status()
  if G.result then return G.result.r == 0 and 'Draw' or 'Checkmate' end
  local check = R.in_check(G.pos) and ', check' or ''
  if G.mode == 'ai' then
    if G.think and G.think.kind == 'move' then return 'Thinking' end
    if G.pos.side == G.me then return 'Your move' .. check end
  end
  return side_name(G.pos.side) .. ' to move' .. check
end

local function choose_side(lv)
  ui.show({ title = 'Play as', lines = { 'Against the computer, ' .. E.LEVELS[lv].name .. '.' },
             rows = { { { 'White', function() ui.close(); g_new('ai', lv, 1) end },
                        { 'Black', function() ui.close(); g_new('ai', lv, -1) end } },
                      { { 'Either', function() ui.close(); g_new('ai', lv, math.random(2) == 1 and 1 or -1) end } },
                      { { 'Cancel', ui.close } } },
             cancel = ui.close })
end

new_game_menu = function()
  local function lv(i) return { E.LEVELS[i].name, function() ui.close(); choose_side(i) end } end
  ui.show({ title = 'New game', lines = { 'Play the computer, or two players on one reader.' },
             rows = { { lv(1), lv(2) }, { lv(3), lv(4) },
                      { { 'Two players', function() ui.close(); g_new('two', G.level, 1) end } },
                      { { 'Cancel', ui.close } } },
             cancel = ui.close })
end

local function choose_promotion(list)
  local function pick(promo, label)
    return { label, function()
      ui.close()
      for _k, m in ipairs(list) do
        if R.move_promo(m) == promo then g_play(m); g_after_move(); return end
      end
    end }
  end
  ui.show({ title = 'Promote to', rows = { { pick(5, 'Queen'), pick(4, 'Rook') }, { pick(3, 'Bishop'), pick(2, 'Knight') },
                                            { { 'Cancel', ui.close } } },
             cancel = ui.close })
end

local function g_my_turn()
  if G.result or G.think then return false end
  return G.mode == 'two' or G.pos.side == G.me
end

local function g_tap(f, r)
  if not g_my_turn() then return end
  local s = 21 + r * 10 + f
  local pos = G.pos
  local p = pos.b[s]
  if p ~= 0 and (p > 0) == (pos.side > 0) then
    if G.sel == s then G.sel, G.targets = nil, {}
    else
      G.sel, G.targets = s, {}
      for _k, m in ipairs(R.legal(pos)) do if R.move_from(m) == s then G.targets[#G.targets + 1] = m end end
      msg = #G.targets == 0 and 'That piece cannot move.' or nil
    end
  elseif G.sel then
    local list = {}
    for _k, m in ipairs(G.targets) do if R.move_to(m) == s then list[#list + 1] = m end end
    if #list == 0 then G.sel, G.targets = nil, {}; return end
    if #list > 1 then choose_promotion(list); return end
    g_play(list[1])
    g_after_move()
  end
end

local function draw_play()
  cv.base(true)
  if G.mode == 'ai' then topbar('Computer', E.LEVELS[G.level].name .. '   move ' .. G.pos.full)
  else topbar('Two players', 'Move ' .. G.pos.full) end
  cv.base(false)
  local flip = g_flip()
  local pos = G.pos
  draw_board(flip, function(f, r)
    local p = pos.b[21 + r * 10 + f]
    if p == 0 then return nil end
    local key = LETTER[p > 0 and p or -p]
    return p > 0 and key:upper() or key
  end, g_tap)
  local function mark(s, kind) frame_sq(R.file(s), R.rank(s), flip, kind) end
  if G.last then for _k, s in ipairs(G.last) do mark(s, 'last') end end
  if (not G.result or G.result.why == 'checkmate') and R.in_check(pos) then mark(pos.king[pos.side], 'check') end
  if G.sel then
    mark(G.sel, 'sel')
    local seen = {}
    for _k, m in ipairs(G.targets) do
      local t = R.move_to(m)
      if not seen[t] then
        seen[t] = true
        marker(R.file(t), R.rank(t), flip, pos.b[t] ~= 0)
      end
    end
  end
  if G.hint then for _k, s in ipairs(G.hint) do mark(s, 'hint') end end
  local sub = msg
  if #G.history > 0 then
    local rec = g_recent()
    sub = msg and (msg .. '\n' .. rec) or rec
  end
  status(pos.side > 0 and 'K' or 'k', g_status(), sub or 'Tap a piece, then its square.')
  cv.base(true)
  button_row({
    { 'Undo', g_undo },
    { 'Hint', function() if g_my_turn() then msg = 'Looking for a good move...'; G.hint = nil; start_thinking('hint') end end },
    { 'New game', function() new_game_menu() end },
  })
  cv.base(false)
end

------------------------------------------------------------------ stats screen

local DOW = { 'Thu', 'Fri', 'Sat', 'Sun', 'Mon', 'Tue', 'Wed' }   -- day 0 (1970-01-01) was a Thursday

local function draw_stats()
  topbar('Stats')
  local solved = 0
  for k = 1, #BANKS do solved = solved + (tier_counts(k)) end
  local d = today()
  local streak = (d > 0 and ST.last_day >= d - 1) and ST.streak or 0
  for k, t in ipairs({ { solved, 'Solved' }, { streak, 'Day streak' }, { ST.max_streak, 'Best streak' } }) do
    local x = 24 + (k - 1) * 148
    raised(x, 66, 136, 82, 16, 3, 6)
    cv.word('title', x + 68, 94, tostring(t[1]))
    ctext(x + 68, 116, t[2], 'small')
  end
  cv.word_left('head', 24, 180, 'Puzzles')
  rtext(330, 171, 'Solved', 'small'); rtext(446, 171, 'First try', 'small')
  raised(24, 198, 432, 178, 14, 2, 5)
  for k, b in ipairs(BANKS) do
    local y = 206 + (k - 1) * 28
    local s, c = tier_counts(k)
    text(40, y, b.label, 'small')
    rtext(330, y, tostring(s), 'small')
    rtext(440, y, s > 0 and (c * 100 // s) .. '%' or '0%', 'small')
  end
  cv.word_left('head', 24, 408, 'Computer')
  rtext(280, 399, 'Won', 'small'); rtext(360, 399, 'Lost', 'small'); rtext(446, 399, 'Drawn', 'small')
  raised(24, 426, 432, 122, 14, 2, 5)
  for k, l in ipairs(E.LEVELS) do
    local y = 434 + (k - 1) * 28
    text(40, y, l.name, 'small')
    rtext(280, y, tostring(ST['w' .. k]), 'small'); rtext(360, y, tostring(ST['l' .. k]), 'small'); rtext(440, y, tostring(ST['d' .. k]), 'small')
  end
  cv.word_left('head', 24, 580, 'Last 7 days')
  local mx = 1
  for k = 0, 6 do mx = math.max(mx, ST.days[d - k] or 0) end
  for k = 0, 6 do
    local day = d - 6 + k
    local n = ST.days[day] or 0
    local x = 34 + k * 62
    if n > 0 then
      local h = math.max(10, n * 90 // mx)
      cv.shadow(x, 720 - h, 40, h, 8, 4)
      cv.box(x, 720 - h, 40, h, 8, 2)
      ctext(x + 20, 720 - h - 23, tostring(n), 'small')
    end
    cv.fill(x, 723, 40, 3, 1)
    if d > 0 then ctext(x + 20, 728, DOW[day % 7 + 1], 'small') end
  end
  text(24, 762, 'Streaks and games count from 0.3.0.', 'small')
end

------------------------------------------------------------------ home

local function game_summary()
  if not G.started or #G.history == 0 or G.mode ~= 'ai' then return 'Start a game' end
  if G.result then return 'Game over, start a new one' end
  return E.LEVELS[G.level].name .. ', move ' .. G.pos.full
end

local function total_solved()
  local s, n = 0, 0
  for k = 1, #BANKS do s = s + (tier_counts(k)); n = n + bank_count(k) end
  return s .. ' of ' .. n .. ' solved'
end

local function open_ai()
  if G.started and #G.history > 0 and G.mode == 'ai' and not G.result then screen = 'play' else new_game_menu() end
end
local function open_two()
  if G.started and #G.history > 0 and G.mode == 'two' and not G.result then screen = 'play'
  elseif G.started and #G.history > 0 and G.mode == 'ai' and not G.result then
    ui.show({ title = 'Two players', lines = { 'The game against the computer will be replaced.' },
              rows = { { { 'Replace', function() ui.close(); g_new('two', G.level, 1) end }, { 'Cancel', ui.close } } },
              cancel = ui.close })
  else g_new('two', G.level, 1) end
end

local function draw_home()
  local i = 0
  for ch in ('CHESS'):gmatch('.') do
    local x = 60 + i * 74
    raised(x, 24, 64, 70, 12, (i % 2 == 0) and 5 or 2, 6)
    cv.word('big', x + 32, 59, ch)
    i = i + 1
  end
  local two = (G.mode == 'two' and #G.history > 0 and not G.result) and 'Move ' .. G.pos.full or 'On this reader'
  for k, it in ipairs({ { 'Puzzles', total_solved(), function() screen = 'tiers' end },
                        { 'Computer', game_summary(), open_ai }, { 'Two players', two, open_two } }) do
    local y = 122 + (k - 1) * 156
    raised(24, y, 432, 136, 18, 3, 8)
    cv.word_left('title', 48, y + 48, it[1])
    text(48, y + 78, fit(it[2], 'medium', k == 3 and 236 or 280), 'medium')
    local set = SETS[OPT.set]
    local o = set.off
    local function pic(x, yy, key)
      local h, ch = art_of(set.h, set.e, key)
      cv.pic(h, x + o, yy + o, ch)
    end
    if k == 1 then pic(336, y + 14, 'n')
    elseif k == 2 then pic(336, y + 14, 'k')
    else
      pic(350, y + 10, 'p'); cv.wipe(set.n, 300 + o, y + 20 + o, 'p')
      pic(300, y + 20, 'P')
    end
    hit(24, y, 432, 136, function() msg = nil; it[3]() end)
  end
  button(24, 594, 208, 62, 'Stats', 'medium', function() screen = 'stats' end)
  button(248, 594, 208, 62, 'Settings', 'medium', function() screen = 'settings' end)
  text(24, 750, 'Puzzles from Lichess', 'small')
  rtext(W - 8, 762, VERSION, 'small')
end

------------------------------------------------------------------ host callbacks

local function save_screen() save('screen.txt', screen) end

function on_draw(c, gg)
  if not gg then return end
  local ok, e = pcall(function()
    gg:clear(0)
    TEXTS, HITS = {}, {}
    cv.begin()
    if screen == 'home' then draw_home()
    elseif screen == 'tiers' then draw_tiers()
    elseif screen == 'puzzle' then draw_puzzle()
    elseif screen == 'list' then draw_list()
    elseif screen == 'stats' then draw_stats()
    elseif screen == 'settings' then draw_settings()
    else draw_play() end
    if ui.modal() then draw_modal() end
    local shift = { image = function(_, img, x, y) gg:image(img, x, y + TOP) end,
      rect = function(_, x, y, w, h, o) gg:rect(x, y + TOP, w, h, o) end,
      line = function(_, x1, y1, x2, y2, o) gg:line(x1, y1 + TOP, x2, y2 + TOP, o) end }
    local large = kit.font('large')
    cv.paint(shift, function(x, y, str, set)
      if set == 'pi' or set == 'hi' or set:match('^s%d') then x, y = x + 20, y + 14 end        -- no picture: letters for pieces
      gg:text(x, y + TOP, str, { font = (set == 'tiny' or set == 'num') and kit.font('small') or large })
    end)
    for _k, t in ipairs(TEXTS) do gg:text(t[1], t[2] + TOP, t[3], { font = kit.font(t[4]) }) end
    DRAWN = ASKED
    if ERR then gg:text(12, 772, kit.short('ERR ' .. ERR, 48), { font = kit.font('small') }) end
  end)
  if not ok then pcall(function() gg:text(8, 740, kit.short('draw ERR ' .. tostring(e), 46)) end) end
end

go_back = function()
  if screen == 'list' then screen = 'puzzle'
  elseif screen == 'puzzle' then screen = 'tiers'
  elseif screen == 'tiers' or screen == 'play' or screen == 'stats' or screen == 'settings' then screen = 'home'
  else return false end
  return true
end

local function tap(x, y)
  for k = #HITS, 1, -1 do
    local h = HITS[k]
    if x >= h[1] and x < h[1] + h[3] and y >= h[2] and y < h[2] + h[4] then h[5](); return true end
  end
  if screen == 'play' and G.sel then G.sel, G.targets = nil, {}; return true end
  if screen == 'puzzle' and PZ.sel then PZ.sel = nil; return true end
  return false
end

-- Every pointer event is answered as ours, but only a finished tap or a key that did something redraws.
function on_input(c, ev)
  if type(ev) ~= 'table' then return false end
  local acted, handled = false, true
  local ok, e = pcall(function()
    if ev.type == 'pointer' then
      if ev.phase == 'up' and not tostring(ev.gesture or ''):find('swipe') then acted = tap(ev.x or 0, ev.y or 0) end
    elseif ev.type == 'key' and ev.key == 'back' then
      if ev.phase == 'up' or ev.phase == nil then handled = ui.modal() ~= nil or screen ~= 'home'; return end
      if not kit.key_accepted(ev) then return end
      acted = true
      if ui.modal() then (ui.modal().cancel or ui.close)()
      elseif not go_back() then acted, handled = false, false end
    elseif ev.type == 'key' and kit.key_accepted(ev) and not ui.modal() and screen == 'puzzle' then
      if ev.key == 'down' or ev.key == 'right' then pz_next(); acted = true
      elseif ev.key == 'up' or ev.key == 'left' then pz_start(PZ.bank, math.max(1, (PZ.idx[PZ.bank] or 1) - 1)); acted = true end
    end
  end)
  if not ok then ERR = tostring(e); acted = true elseif acted then ERR = nil end
  if acted then
    pcall(pz_save)
    pcall(save_screen)
    refresh()
  end
  return handled
end

function on_load(c)
  local ok, e = pcall(function()
    load_opts()
    load_stats()
    pz_load()
    local k = PZ.bank
    local keep = PZ.keep or {}
    pz_start(k, PZ.idx[k] or 1, keep.ply)
    if PZ.puzzle then
      PZ.mistakes, PZ.shown = keep.mistakes or 0, keep.shown or false
      PZ.done = keep.done and PZ.ply > #PZ.puzzle.moves or false
    end
    g_load()
    local s = kit.read('screen.txt')
    screen = (s == 'puzzle' or s == 'list' or s == 'tiers' or s == 'play' or s == 'stats' or s == 'settings') and s or 'home'
    if screen == 'play' and not (G.started and #G.history > 0) then screen = 'home' end
    if screen == 'list' then screen = 'puzzle' end
    if G.mode == 'ai' and not G.result and #G.history > 0 and G.pos.side ~= G.me then start_thinking('move') end
  end)
  if not ok then ERR = tostring(e) end
end

function on_leave() G.think = nil; pcall(pz_save); pcall(save_screen); pcall(flush) end

if rawget(_G, '__TEST') then
  __TEST.api = { PZ = PZ, G = G, R = R, E = E, screen = function() return screen end, set_screen = function(s) screen = s end,
                 tap = tap, step = g_step, play = g_play, new = g_new, pz_start = pz_start, pz_try = pz_try, psq = psq,
                 stats = function() return ST end, ui = ui, err = function() return ERR end, set_today = function(f) today = f end,
                 pz_tap = pz_tap, g_tap = g_tap, flags_of = flags_of, next_unsolved = next_unsolved, tier_counts = tier_counts }
end
