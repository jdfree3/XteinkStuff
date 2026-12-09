-- Chess (gridchess) for XTOS Licorice, API 2.x, on tools/gamekit.
-- Home, Lichess puzzles sorted by difficulty (with progress), a game against the reader, two players.
-- The rules and the engine (rules.lua, engine.lua) and the pieces (pieces.lua) are from the Chess
-- apps of the Licorice toolkit (MIT); the puzzles are from the Lichess database (CC0).
-- Dark squares are dithered: a 54 x 54 ordered-dither tile (a JPEG, decoded once) is drawn on each,
-- Pieces and markers are drawn straight on the tile, with no plate behind them.

local R = require('rules')
local E = require('engine')
local RUNS = require('pieces')

local W, H = kit.W, kit.H
local TOP = 8
local SQ = 54
local OFF = (SQ - 40) // 2          -- a piece is 40 x 40
local BX, BY = 30, 126 + TOP        -- room for the rank labels on the left, and air under the instruction
local BTN_Y, BTN_H = 706, 62
local SLICE_MS = 200

local TILE_B64 = '@TILE@'
local WHITE_B64 = '@WHITE@'

local BANKS = {
  { file = 'mate1.txt', label = 'Mate in 1', note = 'Checkmate in one move' },
  { file = 'mate2.txt', label = 'Mate in 2', note = 'Checkmate in two moves' },
  { file = 'easy.txt', label = 'Easy', note = 'Rated 800 to 1200' },
  { file = 'medium.txt', label = 'Medium', note = 'Rated 1200 to 1600' },
  { file = 'hard.txt', label = 'Hard', note = 'Rated 1600 to 2000' },
  { file = 'expert.txt', label = 'Expert', note = 'Rated 2000 to 2400' },
}
local PER = 400

local screen = 'home'          -- home, tiers, puzzle, list, play
local msg, ERR = nil, nil

------------------------------------------------------------------ images

local TILE, WHITE = nil, nil
local function load_images()
  if TILE ~= nil then return end
  TILE, WHITE = false, false
  pcall(function()
    if not (ctx.base64 and ctx.image) then return end
    local t = ctx.base64:decode(TILE_B64)
    local w = ctx.base64:decode(WHITE_B64)
    if t then TILE = ctx.image:decode(t) or false end
    if w then WHITE = ctx.image:decode(w) or false end
  end)
end

local function plate(gg, x, y, w, h)
  if WHITE then gg:image(WHITE, x, y, { w = w, h = h }) else gg:rect(x, y, w, h, { fill = true, color = 0 }) end
end

------------------------------------------------------------------ shared board drawing

-- f, r: 0..7 (a1 = 0, 0)
local function sq_xy(f, r, flip)
  if flip then f, r = 7 - f, 7 - r end
  return BX + f * SQ, BY + (7 - r) * SQ
end

local function draw_piece(gg, key, x, y)
  for _k, run in ipairs(RUNS[key] or {}) do
    gg:rect(x + (run[2] - 1) * 2, y + (run[1] - 1) * 2, (run[3] - run[2] + 1) * 2, run[4] * 2, { fill = true })
  end
end

local function corners(gg, x, y)
  local L, E2 = 14, SQ - 4
  for _j, c in ipairs({ { 0, 0, 0, 0 }, { SQ - L, 0, E2, 0 }, { 0, E2, 0, SQ - L }, { SQ - L, E2, E2, SQ - L } }) do
    gg:rect(x + c[1], y + c[2], L, 4, { fill = true })
    gg:rect(x + c[3], y + c[4], 4, L, { fill = true })
  end
end

-- piece_at(f, r) -> a key of RUNS ('K' outline white king, 'k' solid black king) or nil
local function draw_board_base(gg, flip, piece_at)
  load_images()
  for r = 0, 7 do
    for f = 0, 7 do
      local x, y = sq_xy(f, r, flip)
      local dark = (f + r) % 2 == 0
      if dark then
        if TILE then gg:image(TILE, x, y) else gg:rect(x + 3, y + 3, SQ - 6, SQ - 6, { line_width = 1 }) end
      end
      local key = piece_at(f, r)
      if key then
        if dark and WHITE and key:upper() == key then
          -- white piece on a dark square: fill its silhouette white, then draw the outline
          for _k, run in ipairs(RUNS[key:lower()] or {}) do
            gg:image(WHITE, x + OFF + (run[2] - 1) * 2, y + OFF + (run[1] - 1) * 2, { w = (run[3] - run[2] + 1) * 2, h = run[4] * 2 })
          end
        end
        draw_piece(gg, key, x + OFF, y + OFF)
      end
    end
  end
  gg:rect(BX - 2, BY - 2, 8 * SQ + 4, 8 * SQ + 4, { line_width = 2 })
  local small = kit.font('small')
  for k = 1, 8 do
    local file = flip and 9 - k or k
    local rank = flip and k or 9 - k
    gg:text(BX + (k - 1) * SQ + SQ // 2 - 4, BY + 8 * SQ + 4, ('abcdefgh'):sub(file, file), { font = small })
    gg:text(10, BY + (k - 1) * SQ + SQ // 2 - 10, tostring(rank), { font = small })
  end
end

local function frame_sq(gg, f, r, flip, kind)
  local x, y = sq_xy(f, r, flip)
  if kind == 'sel' then
    gg:rect(x + 1, y + 1, SQ - 2, SQ - 2, { line_width = 4 })
  elseif kind == 'hint' then
    gg:rect(x + 1, y + 1, SQ - 2, SQ - 2, { line_width = 2 }); gg:rect(x + 6, y + 6, SQ - 12, SQ - 12, { line_width = 2 })
  elseif kind == 'check' then
    gg:rect(x + 1, y + 1, SQ - 2, SQ - 2, { line_width = 3 }); gg:rect(x + 7, y + 7, SQ - 14, SQ - 14, { line_width = 2 })
  elseif kind == 'last' then
    corners(gg, x, y)
  end
end

local function marker(gg, f, r, flip, capture, dark)
  local x, y = sq_xy(f, r, flip)
  if capture then
    gg:circle(x + SQ // 2, y + SQ // 2, SQ // 2 - 3, { line_width = 3 })
  else
    gg:circle(x + SQ // 2, y + SQ // 2, 7, { fill = true })
  end
end

local function header(gg, title, sub)
  gg:text(12, TOP + 6, title, { font = kit.font('large') })
  if sub then gg:text(12, TOP + 46, kit.short(sub, 50), { font = kit.font('small') }) end
  if screen ~= 'home' then
    kit.button(gg, W - 12 - 96, TOP + 4, 96, 44, 'Menu', { font = 'small' })
  end
  gg:line(0, TOP + 78, W, TOP + 78)
end

local function in_rect(x, y, rx, ry, rw, rh) return x >= rx and x < rx + rw and y >= ry and y < ry + rh end

local function wrap_lines(gg, text, x, y, maxlines)
  for k, l in ipairs(kit.wrap(text, 'small', W - 24)) do
    if k > maxlines then break end
    gg:text(x, y + (k - 1) * 22, l, { font = kit.font('small') })
  end
end

------------------------------------------------------------------ puzzles: data

local PZ = {
  bank = 1,
  idx = {},            -- bank -> current puzzle number
  flags = {},          -- bank -> string of PER chars: '0' not solved, '1' solved, '2' solved first try
  count = {},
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

local function bank_count(k)
  if PZ.count[k] then return PZ.count[k] end
  local r = open_bank(BANKS[k].file)
  local n = 0
  if r then
    while true do
      local ok, l = pcall(function() return r:read_line() end)
      if not ok or l == nil then break end
      if l ~= '' then n = n + 1 end
    end
    pcall(function() r:close() end)
  end
  PZ.count[k] = n
  return n
end

local function read_puzzle(k, i)
  local r = open_bank(BANKS[k].file)
  if not r then return nil end
  local line
  for _j = 1, i do
    local ok, l = pcall(function() return r:read_line() end)
    if not ok or l == nil then line = nil; break end
    line = l
  end
  pcall(function() r:close() end)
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

local function tier_counts(k)
  local f = flags_of(k)
  local s, c = 0, 0
  for i = 1, #f do
    local ch = f:sub(i, i)
    if ch ~= '0' then s = s + 1 end
    if ch == '2' then c = c + 1 end
  end
  return s, c
end

local function set_flag(k, i, v)
  local f = flags_of(k)
  if v == '1' and f:sub(i, i) == '2' then return end      -- keep the better result
  PZ.flags[k] = f:sub(1, i - 1) .. v .. f:sub(i + 1)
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
  kit.write('puzzles.txt', 'bank=' .. PZ.bank .. '\nply=' .. PZ.ply .. '\nmistakes=' .. PZ.mistakes ..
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
    if BANKS[k] then PZ.idx[k] = tonumber(i); PZ.flags[k] = f end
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
  set_flag(k, i, (PZ.mistakes == 0 and not PZ.shown) and '2' or '1')
  local how = PZ.shown and 'with help' or (PZ.mistakes == 0 and 'first try' or (PZ.mistakes .. ' wrong move' .. (PZ.mistakes > 1 and 's' or '')))
  msg = 'Solved (' .. how .. '). ' .. (PZ.puzzle.themes ~= '' and theme_words(PZ.puzzle.themes) or '')
  local lines = { PZ.shown and 'The solution was shown.' or (PZ.mistakes == 0 and 'First try!' or ('Solved after ' .. PZ.mistakes .. ' wrong move' .. (PZ.mistakes > 1 and 's' or '') .. '.')) }
  if PZ.puzzle.themes ~= '' then lines[#lines + 1] = kit.short(theme_words(PZ.puzzle.themes), 60) end
  kit.show({ title = PZ.shown and 'Solution shown' or 'Solved!', lines = lines,
             rows = { { { 'Next puzzle', function() kit.close(); pz_start(PZ.bank, next_unsolved(PZ.bank, PZ.idx[PZ.bank] or 1)) end },
                        { 'Close', kit.close } } },
             cancel = kit.close })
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

local function draw_puzzle(gg)
  local P = PZ
  local n = bank_count(P.bank)
  local s = tier_counts(P.bank)
  header(gg, BANKS[P.bank].label, '#' .. (P.idx[P.bank] or 1) .. ' of ' .. n .. '   rating ' ..
    (P.puzzle and P.puzzle.rating or '?') .. '   solved ' .. s)
  if not P.puzzle then wrap_lines(gg, msg or 'No puzzle.', 12, 120, 3) end
  if P.puzzle then
    local side = P.me == 'w' and 'White' or 'Black'
    gg:text(12, TOP + 88, P.done and 'Solved!' or (side .. ' to move: find the best move.'), { font = kit.font('medium') })
    local flip = P.me == 'b'
    draw_board_base(gg, flip, function(f, r) return P.board[r * 8 + f + 1] end)
    if P.last then for _k, q in ipairs(P.last) do frame_sq(gg, (q - 1) % 8, (q - 1) // 8, flip, 'last') end end
    if P.sel then frame_sq(gg, (P.sel - 1) % 8, (P.sel - 1) // 8, flip, 'sel') end
    if P.hint then for _k, q in ipairs(P.hint) do frame_sq(gg, (q - 1) % 8, (q - 1) // 8, flip, 'hint') end end
  end
  if msg then wrap_lines(gg, msg, 12, BY + 8 * SQ + 30, 3) end
  local labels = { 'Hint', 'Show', 'Next', 'List' }
  local bw = math.floor((W - 24 - 3 * 8) / 4)
  for k, l in ipairs(labels) do kit.button(gg, 12 + (k - 1) * (bw + 8), BTN_Y, bw, BTN_H, l) end
end

local function tap_puzzle(x, y)
  local bw = math.floor((W - 24 - 3 * 8) / 4)
  for k = 1, 4 do
    if in_rect(x, y, 12 + (k - 1) * (bw + 8), BTN_Y, bw, BTN_H) then
      if k == 1 then pz_hint()
      elseif k == 2 then if not PZ.done and PZ.puzzle then PZ.shown = true; pz_play_mine() end
      elseif k == 3 then pz_start(PZ.bank, next_unsolved(PZ.bank, PZ.idx[PZ.bank] or 1))
      else PZ.lpage = ((PZ.idx[PZ.bank] or 1) - 1) // 40 + 1; screen = 'list' end
      return
    end
  end
  if PZ.done or not PZ.puzzle then return end
  if not in_rect(x, y, BX, BY, 8 * SQ, 8 * SQ) then PZ.sel = nil; return end
  local flip = PZ.me == 'b'
  local f, r = (x - BX) // SQ, 7 - (y - BY) // SQ
  if flip then f, r = 7 - f, 7 - r end
  local s = r * 8 + f + 1
  local p = PZ.board[s]
  if p and white(p) == (PZ.me == 'w') then
    PZ.sel = (PZ.sel == s) and nil or s
    msg = nil
  elseif PZ.sel then
    pz_try(PZ.sel, s)
  end
end

-- tiers
local function draw_tiers(gg)
  header(gg, 'Puzzles', 'Lichess puzzles, easiest first. Tap a level.')
  local y0 = TOP + 92
  local rh = 100
  for k, b in ipairs(BANKS) do
    local y = y0 + (k - 1) * (rh + 4)
    gg:rect(12, y, W - 24, rh, { line_width = 2 })
    local s, c = tier_counts(k)
    local n = bank_count(k)
    gg:text(26, y + 10, b.label, { font = kit.font('large') })
    gg:text(26, y + 46, b.note, { font = kit.font('small') })
    local right = s .. ' / ' .. n
    gg:text(W - 26 - kit.width(kit.font('medium'), right), y + 14, right, { font = kit.font('medium') })
    -- progress bar
    local bx, bw = 26, W - 52
    gg:rect(bx, y + 74, bw, 14, { line_width = 2 })
    if n > 0 and s > 0 then gg:rect(bx + 2, y + 76, math.max(2, (bw - 4) * s // n), 10, { fill = true }) end
    if c > 0 then gg:text(W - 26 - kit.width(kit.font('small'), c .. ' first try'), y + 46, c .. ' first try', { font = kit.font('small') }) end
  end
end

local function tap_tiers(x, y)
  local y0 = TOP + 92
  local rh = 100
  for k = 1, #BANKS do
    local yy = y0 + (k - 1) * (rh + 4)
    if in_rect(x, y, 12, yy, W - 24, rh) then
      local cur = PZ.idx[k]
      local i = cur and (flags_of(k):sub(cur, cur) == '0' and cur or next_unsolved(k, cur)) or 1
      pz_goto(k, i)
      return
    end
  end
end

-- list of puzzles of the bank: 5 x 8 tiles per page
local LCOLS, LROWS = 5, 8
local function list_geom()
  local tw, th = (W - 24 - 4 * 6) // LCOLS, 66
  return tw, th, 12, TOP + 92
end

local function draw_list(gg)
  local k = PZ.bank
  local n = bank_count(k)
  local pages = math.max(1, (n + 39) // 40)
  local s = tier_counts(k)
  header(gg, BANKS[k].label, 'Page ' .. PZ.lpage .. ' of ' .. pages .. '   solved ' .. s .. ' of ' .. n)
  local tw, th, x0, y0 = list_geom()
  local f = flags_of(k)
  local cur = PZ.idx[k] or 1
  for j = 0, 39 do
    local i = (PZ.lpage - 1) * 40 + j + 1
    if i > n then break end
    local cx, cy = x0 + (j % LCOLS) * (tw + 6), y0 + (j // LCOLS) * (th + 6)
    local fl = f:sub(i, i)
    gg:rect(cx, cy, tw, th, { line_width = i == cur and 4 or 2 })
    gg:text(cx + tw // 2 - kit.width(kit.font('medium'), tostring(i)) // 2, cy + 8, tostring(i), { font = kit.font('medium') })
    if fl ~= '0' then
      -- a tick; first try gets a second stroke under it
      local tx, ty = cx + tw // 2 - 10, cy + 40
      for o = 0, 1 do gg:line(tx, ty + 6 + o, tx + 6, ty + 12 + o); gg:line(tx + 6, ty + 12 + o, tx + 20, ty + o) end
      if fl == '2' then gg:rect(cx + 6, cy + th - 8, tw - 12, 3, { fill = true }) end
    end
  end
  local by = y0 + LROWS * (th + 6) + 6
  local bw = (W - 24 - 2 * 8) // 3
  kit.button(gg, 12, by, bw, 56, 'Prev')
  kit.button(gg, 12 + bw + 8, by, bw, 56, 'Puzzle')
  kit.button(gg, 12 + 2 * (bw + 8), by, bw, 56, 'Next')
  gg:text(12, by + 66, 'Tick: solved. Bar: first try.', { font = kit.font('small') })
end

local function tap_list(x, y)
  local k = PZ.bank
  local n = bank_count(k)
  local pages = math.max(1, (n + 39) // 40)
  local tw, th, x0, y0 = list_geom()
  local by = y0 + LROWS * (th + 6) + 6
  local bw = (W - 24 - 2 * 8) // 3
  if in_rect(x, y, 12, by, bw, 56) then PZ.lpage = math.max(1, PZ.lpage - 1); return end
  if in_rect(x, y, 12 + bw + 8, by, bw, 56) then screen = 'puzzle'; return end
  if in_rect(x, y, 12 + 2 * (bw + 8), by, bw, 56) then PZ.lpage = math.min(pages, PZ.lpage + 1); return end
  if x >= x0 and y >= y0 then
    local col, row = (x - x0) // (tw + 6), (y - y0) // (th + 6)
    if col < LCOLS and row < LROWS and (x - x0) % (tw + 6) < tw and (y - y0) % (th + 6) < th then
      local i = (PZ.lpage - 1) * 40 + row * LCOLS + col + 1
      if i <= n then pz_goto(k, i) end
    end
  end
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
  kit.write('game.txt', 'mode=' .. G.mode .. '\nlevel=' .. G.level .. '\nme=' .. G.me .. '\nmoves=' .. table.concat(t, ' '))
end

local function g_popup()
  local r, why = G.result.r, G.result.why
  local title
  if r == 0 then title = 'Draw'
  elseif G.mode == 'ai' then title = (r == G.me) and 'You won!' or 'You lost'
  else title = side_name(r) .. ' wins' end
  kit.show({ title = title, lines = { (why:sub(1, 1):upper() .. why:sub(2)) .. '.' },
             rows = { { { 'New game', function() kit.close(); new_game_menu() end }, { 'Close', kit.close } } },
             cancel = kit.close })
end

local function g_check_end()
  local r, why = R.outcome(G.pos, G.keys)
  G.result = r and { r = r, why = why } or nil
  if not G.result then return end
  if r == 0 then msg = 'Draw: ' .. why .. '.'
  elseif G.mode == 'ai' then msg = (r == G.me and 'Checkmate. You win!' or 'Checkmate. The reader wins.')
  else msg = 'Checkmate. ' .. side_name(r) .. ' wins.' end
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
  if G.result and not G.loading then g_popup() end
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
  G.started = true
  if G.mode == 'ai' then msg = 'You play ' .. side_name(G.me) .. ' against the reader (' .. E.LEVELS[G.level].name .. ').'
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
  local ok, best = coroutine.resume(th.co)
  if G.think ~= th then return end
  if not ok then G.think = nil; ERR = tostring(best); kit.refresh(); return end
  if coroutine.status(th.co) ~= 'dead' then
    pcall(function() ctx:after(1, g_step) end)
    return
  end
  G.think = nil
  if not best then kit.refresh(); return end
  if th.kind == 'move' then
    g_play(best)
    g_save()
  else
    G.hint = { R.move_from(best), R.move_to(best) }
    msg = 'Hint: ' .. R.san(G.pos, best) .. '.'
  end
  kit.refresh()
end

start_thinking = function(kind)
  local copy = R.from_fen(R.to_fen(G.pos))
  local lv = kind == 'hint' and 3 or G.level
  local limit = kind == 'hint' and 2000 or nil
  local co = coroutine.create(function()
    return E.think(copy, lv, { clock = function() return kit.now_ms() or 0 end, slice_ms = SLICE_MS, limit_ms = limit })
  end)
  G.think = { co = co, kind = kind }
  pcall(function() ctx:after(30, g_step) end)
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
  local check = R.in_check(G.pos) and ' (check)' or ''
  if G.mode == 'ai' then
    if G.think and G.think.kind == 'move' then return 'The reader is thinking...' end
    if G.pos.side == G.me then return 'Your move' .. check end
  end
  return side_name(G.pos.side) .. ' to move' .. check
end

local function draw_play(gg)
  local who = G.mode == 'ai' and ('You: ' .. side_name(G.me) .. '   reader: ' .. E.LEVELS[G.level].name) or 'Two players'
  header(gg, 'Chess', who .. '   move ' .. G.pos.full)
  gg:text(12, TOP + 88, g_status(), { font = kit.font('medium') })
  local flip = g_flip()
  local pos = G.pos
  draw_board_base(gg, flip, function(f, r)
    local p = pos.b[21 + r * 10 + f]
    if p == 0 then return nil end
    local key = LETTER[p > 0 and p or -p]
    return p > 0 and key:upper() or key
  end)
  if G.last then for _k, s in ipairs(G.last) do frame_sq(gg, R.file(s), R.rank(s), flip, 'last') end end
  if not G.result or G.result.why == 'checkmate' then
    if R.in_check(pos) then local s = pos.king[pos.side]; frame_sq(gg, R.file(s), R.rank(s), flip, 'check') end
  end
  if G.sel then
    frame_sq(gg, R.file(G.sel), R.rank(G.sel), flip, 'sel')
    local seen = {}
    for _k, m in ipairs(G.targets) do
      local t = R.move_to(m)
      if not seen[t] then
        seen[t] = true
        local f, r = R.file(t), R.rank(t)
        marker(gg, f, r, flip, pos.b[t] ~= 0, (f + r) % 2 == 0)
      end
    end
  end
  if G.hint then for _k, s in ipairs(G.hint) do frame_sq(gg, R.file(s), R.rank(s), flip, 'hint') end end
  local lines = {}
  if #G.history > 0 then lines[#lines + 1] = g_recent() end
  if msg then for _k, l in ipairs(kit.wrap(msg, 'small', W - 24)) do lines[#lines + 1] = l end end
  for k, l in ipairs(lines) do
    if k > 3 then break end
    gg:text(12, BY + 8 * SQ + 30 + (k - 1) * 22, kit.short(l, 52), { font = kit.font('small') })
  end
  local labels = { 'Undo', 'Hint', 'New game' }
  local bw = math.floor((W - 24 - 2 * 8) / 3)
  for k, l in ipairs(labels) do kit.button(gg, 12 + (k - 1) * (bw + 8), BTN_Y, bw, BTN_H, l) end
end

local function choose_side(lv)
  kit.show({ title = 'Play as', lines = { 'Against the reader, ' .. E.LEVELS[lv].name .. '.' },
             rows = { { { 'White', function() kit.close(); g_new('ai', lv, 1) end },
                        { 'Black', function() kit.close(); g_new('ai', lv, -1) end } },
                      { { 'Either', function() kit.close(); g_new('ai', lv, math.random(2) == 1 and 1 or -1) end } },
                      { { 'Cancel', kit.close } } },
             cancel = kit.close })
end

new_game_menu = function()
  local function lv(i) return { E.LEVELS[i].name, function() kit.close(); choose_side(i) end } end
  kit.show({ title = 'New game', lines = { 'Play against the reader, or two players on one reader.' },
             rows = { { lv(1), lv(2) }, { lv(3), lv(4) },
                      { { 'Two players', function() kit.close(); g_new('two', G.level, 1) end } },
                      { { 'Cancel', kit.close } } },
             cancel = kit.close })
end

local function choose_promotion(list)
  local function pick(promo, label)
    return { label, function()
      kit.close()
      for _k, m in ipairs(list) do
        if R.move_promo(m) == promo then g_play(m); g_after_move(); return end
      end
    end }
  end
  kit.show({ title = 'Promote to', rows = { { pick(5, 'Queen'), pick(4, 'Rook') }, { pick(3, 'Bishop'), pick(2, 'Knight') },
                                            { { 'Cancel', kit.close } } },
             cancel = kit.close })
end

local function g_my_turn()
  if G.result or G.think then return false end
  return G.mode == 'two' or G.pos.side == G.me
end

local function tap_play(x, y)
  local bw = math.floor((W - 24 - 2 * 8) / 3)
  for k = 1, 3 do
    if in_rect(x, y, 12 + (k - 1) * (bw + 8), BTN_Y, bw, BTN_H) then
      if k == 1 then g_undo()
      elseif k == 2 then if g_my_turn() then msg = 'Looking for a good move...'; G.hint = nil; start_thinking('hint') end
      else new_game_menu() end
      return
    end
  end
  if not g_my_turn() then return end
  if not in_rect(x, y, BX, BY, 8 * SQ, 8 * SQ) then G.sel, G.targets = nil, {}; return end
  local f, r = (x - BX) // SQ, 7 - (y - BY) // SQ
  if g_flip() then f, r = 7 - f, 7 - r end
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

------------------------------------------------------------------ home

local HOME_BTN = { y = TOP + 120, h = 108, gap = 14 }

local function game_summary()
  if not G.started or #G.history == 0 then return 'Start a game' end
  if G.result then return 'Game over, start a new one' end
  return G.mode == 'ai' and ('Continue: ' .. E.LEVELS[G.level].name .. ', move ' .. G.pos.full) or ('Continue: two players, move ' .. G.pos.full)
end

local function total_solved()
  local s = 0
  for k = 1, #BANKS do s = s + (tier_counts(k)) end
  return s
end

local function draw_home(gg)
  gg:text(W // 2 - kit.width(kit.font('large'), 'Chess') // 2, TOP + 20, 'Chess', { font = kit.font('large') })
  gg:rect(12, TOP + 70, W - 24, 4, { fill = true })
  gg:rect(12, TOP + 78, W - 24, 2, { fill = true })
  local items = {
    { 'Puzzles', total_solved() .. ' of ' .. (#BANKS * PER) .. ' solved' },
    { 'Play the computer', game_summary() },
    { 'Two players', 'On this reader' },
  }
  for k, it in ipairs(items) do
    local y = HOME_BTN.y + (k - 1) * (HOME_BTN.h + HOME_BTN.gap)
    gg:rect(12, y, W - 24, HOME_BTN.h, { line_width = 3 })
    gg:text(32, y + 20, it[1], { font = kit.font('large') })
    gg:text(32, y + 66, kit.short(it[2], 44), { font = kit.font('small') })
  end
  gg:text(12, H - 52, 'Puzzles: Lichess database (CC0).', { font = kit.font('small') })
end

local function tap_home(x, y)
  for k = 1, 3 do
    local by = HOME_BTN.y + (k - 1) * (HOME_BTN.h + HOME_BTN.gap)
    if in_rect(x, y, 12, by, W - 24, HOME_BTN.h) then
      msg = nil
      if k == 1 then screen = 'tiers'
      elseif k == 2 then
        if G.started and #G.history > 0 and G.mode == 'ai' and not G.result then screen = 'play'
        else new_game_menu() end
      else
        if G.started and #G.history > 0 and G.mode == 'two' and not G.result then screen = 'play'
        elseif G.started and #G.history > 0 and G.mode == 'ai' and not G.result then
          kit.show({ title = 'Start a two player game?', lines = { 'The game against the reader will be replaced.' },
                     rows = { { { 'Replace', function() kit.close(); g_new('two', G.level, 1) end }, { 'Cancel', kit.close } } },
                     cancel = kit.close })
        else g_new('two', G.level, 1) end
      end
      return
    end
  end
end

------------------------------------------------------------------ host callbacks

local function save_screen() kit.write('screen.txt', screen) end

function on_draw(c, gg)
  if not gg then return end
  local ok, e = pcall(function()
    gg:clear(0)
    if screen == 'home' then draw_home(gg)
    elseif screen == 'tiers' then draw_tiers(gg)
    elseif screen == 'puzzle' then draw_puzzle(gg)
    elseif screen == 'list' then draw_list(gg)
    else draw_play(gg) end
    if kit.modal() then kit.draw_modal(gg) end
    if ERR then gg:text(12, H - 30, kit.short('ERR ' .. ERR, 48), { font = kit.font('small') }) end
  end)
  if not ok then pcall(function() gg:text(8, H - 60, kit.short('draw ERR ' .. tostring(e), 46)) end) end
end

local function go_back()
  if screen == 'list' then screen = 'puzzle'
  elseif screen == 'puzzle' then screen = 'tiers'
  elseif screen == 'tiers' or screen == 'play' then screen = 'home'
  else return false end
  return true
end

local function tap(x, y)
  if kit.tap_modal(x, y) then return end
  if screen ~= 'home' and in_rect(x, y, W - 12 - 96, TOP + 4, 96, 44) then
    if screen == 'puzzle' or screen == 'list' then screen = 'tiers' else screen = 'home' end
    return
  end
  if screen == 'home' then tap_home(x, y)
  elseif screen == 'tiers' then tap_tiers(x, y)
  elseif screen == 'puzzle' then tap_puzzle(x, y)
  elseif screen == 'list' then tap_list(x, y)
  else tap_play(x, y) end
end

function on_input(c, ev)
  ERR = nil
  local handled = true
  local ok, e = pcall(function()
    if type(ev) ~= 'table' then return end
    if ev.type == 'pointer' and ev.phase == 'up' then
      tap(ev.x or 0, ev.y or 0)
      save_screen()
    elseif ev.type == 'key' and ev.key == 'back' then
      if ev.phase ~= 'up' and ev.phase ~= nil then return end
      if kit.modal() then
        if kit.modal().cancel then kit.modal().cancel() end
      elseif not go_back() then handled = false end
      save_screen()
    elseif ev.type == 'key' and kit.key_accepted(ev) then
      if kit.modal() then return end
      if screen == 'puzzle' then
        if ev.key == 'down' or ev.key == 'right' then pz_start(PZ.bank, next_unsolved(PZ.bank, PZ.idx[PZ.bank] or 1))
        elseif ev.key == 'up' or ev.key == 'left' then pz_start(PZ.bank, math.max(1, (PZ.idx[PZ.bank] or 1) - 1)) end
      end
    end
  end)
  if not ok then ERR = tostring(e) end
  pcall(pz_save)
  kit.refresh()
  return handled
end

function on_load(c)
  local ok, e = pcall(function()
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
    screen = (s == 'puzzle' or s == 'list' or s == 'tiers' or s == 'play') and s or 'home'
    if screen == 'play' and not (G.started and #G.history > 0) then screen = 'home' end
    if screen == 'list' then screen = 'puzzle' end
    if G.mode == 'ai' and not G.result and #G.history > 0 and G.pos.side ~= G.me then start_thinking('move') end
  end)
  if not ok then ERR = tostring(e) end
end

function on_leave() G.think = nil; pcall(pz_save); pcall(save_screen) end

if rawget(_G, '__TEST') then
  __TEST.api = { PZ = PZ, G = G, R = R, E = E, screen = function() return screen end, set_screen = function(s) screen = s end,
                 tap = tap, step = g_step, new = g_new, pz_start = pz_start, pz_try = pz_try, psq = psq,
                 flags_of = flags_of, next_unsolved = next_unsolved, tier_counts = tier_counts }
end
