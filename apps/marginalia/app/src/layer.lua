-- The paper layer: all text (IM Fell English SC glyphs) and 1 bit sprites of a screen are ORed into
-- one 480 x 800 1 bit image, which is drawn first with a single image call. Vector lines are drawn on
-- top of it. Since 0.5.0 every picture of the game is pure black and white and goes in here too, so the
-- game keeps one decoded image and one data file open. Rebuilt only when its contents change.
--
--   L.begin()                         start a frame
--   L.text(x, y, s, size, opts)       y is the top of the line box; opts: bold, align ('center' |
--                                     'right'), w (box width for align)
--   L.sprite(name, x, y)              a generated sprite (data/sprites.txt, read when first drawn)
--   L.clear(x, y, w, h)               white out a box (for things drawn over others)
--   L.hatch(x, y, w, h, step)         45 degree hatching
--   L.fill, L.invert, L.wipe, L.gray  areas of ink (see area)
--   sizes: 16 to 32 small capitals, 'r18' 'r20' 'r22' lower case, 'i18' 'i20' italic (0.10.0)
--   L.scene(n, fn), L.under(s)      a finished top of the page, laid under everything else (0.15.0)
--   L.flush(gg)                       build if changed, draw at 0, 0
--   L.width(s, size, bold), L.wrap(s, size, maxw, bold), L.lh(size), L.sprite_size(name)
local B = require('b64')
local FD = require('fontdata')
-- the sprites live in the package data section (0.3.4), not in the code: name -> { w, h, first
-- record, records }; see tools/pack_sprites.py
local SD = require('spriteindex')

local L = {}
local SW, SH = 480, 800
-- 15 words of 32 bits per row. The device's Lua has 32 bit integers (0.5.0 and 0.9.0 used 48 bit words
-- and could not draw a page on it); shifts work on the bits whatever the sign. On a 64 bit Lua the
-- words are cut to 32 bits before they are packed (trim).
local NW <const> = 15
local WIDE = string.packsize('j') > 4
local BAND = 32
local NB = SH // BAND                    -- 25 bands of 32 rows
local BLANK = string.rep('\0', SW // 8 * BAND)
local PACK_BAND = '>' .. string.rep('I4', NW * BAND)
local ZERO = {}
for i = 1, BAND * NW do ZERO[i] = 0 end
local function trim(W) for i = 1, BAND * NW do W[i] = W[i] & 0xFFFFFFFF end end

------------------------------------------------------------------ fonts
local fonts = {}
local function font(size)
  local f = fonts[size]
  if f then return f end
  local d = FD[size]
  if not d then error('no font size ' .. tostring(size)) end
  f = { lh = d.lh, base = d.base, g = {}, m = {} }
  for rec in (d.data .. '|'):gmatch('([^|]*)|') do
    local c, adv, xo, yo, w, h, b64 = rec:match('^(%-?%d+),(%-?%d+),(%-?%d+),(%-?%d+),(%-?%d+),(%-?%d+),(.*)$')
    if c then
      -- one string per glyph: advance, x offset, y offset, width, height, then the 1 bit rows
      f.g[tonumber(c)] = string.pack('bbbBB', tonumber(adv), tonumber(xo), tonumber(yo), tonumber(w), tonumber(h))
        .. (b64 ~= '' and B.decode(b64) or '')
    end
  end
  fonts[size] = f
  return f
end
L.font = font
function L.lh(size) return font(size).lh end

local function glyph(f, c) return f.g[c] or f.g[63] end

function L.width(s, size, bold)
  local f, w = font(size), 0
  local set = f.runs
  if bold then set = f.runs_b end
  if set and set[s] then return set[s].w end
  for _, c in utf8.codes(s) do w = w + string.unpack('b', glyph(f, c)) + (bold and 1 or 0) end
  return w
end

-- where the ink of a line lies: its first and last column and row, from the place given to L.text (0.9.2)
local function ink_of(r)
  if not r.ia then
    local a, b = 999, -999
    for i = 1, #r, 2 do
      local x, g = r[i], r[i + 1]
      if x < a then a = x end
      if x + g.w - 1 > b then b = x + g.w - 1 end
    end
    r.ia, r.ib = a, b
  end
  return r.ia, r.ib
end
function L.ink(s, size, bold, tight)
  local r = L.run(s, size, bold, tight)
  local a, b = ink_of(r)
  return a, b, r.y, r.y + r.h - 1
end

-- word wrap on spaces; returns a list of lines
function L.wrap(s, size, maxw, bold)
  local out = {}
  for para in (tostring(s) .. '\n'):gmatch('([^\n]*)\n') do
    local line = ''
    for word in para:gmatch('[^ ]+') do
      local cand = line == '' and word or (line .. ' ' .. word)
      if line ~= '' and L.width(cand, size, bold) > maxw then out[#out + 1] = line; line = word else line = cand end
    end
    out[#out + 1] = line
  end
  return out
end

------------------------------------------------------------------ sprites
local function now() local ok, t = pcall(function() return ctx.clock:millis() end); return ok and tonumber(t) or 0 end
local M = '!$%&*,-:;<>?@[]^_`{}~'
local function marker(n)
  local a, b, c = n // 400, n // 20 % 20, n % 20
  return M:sub(a + 1, a + 1) .. M:sub(b + 1, b + 1) .. M:sub(c + 1, c + 1)
end
-- one reader for data/sprites.txt, reused (seek to the record); reopened once when a read fails.
-- L.fails counts reads that failed in a row since the last good one (shown on the device test page)
local reader = nil
L.reads, L.read_ms, L.read_fail = 0, 0, 0
local function read_sprite(d)
  local pay = SD._pay
  local first, off = d[3] // pay, d[3] % pay             -- the record its letters start in, and where in it
  for attempt = 1, 2 do
    if not reader then
      local ok, r = pcall(function() return ctx.package:open_text(SD._file, { max_line_bytes = 512 }) end)
      if not ok or r == nil or type(r) == 'string' then L.read_fail = L.read_fail + 1 return nil end
      reader = r
    end
    local parts, good = {}, pcall(function() reader:seek(first * SD._stride) end)
    if good then
      for i = 0, (off + d[4] - 1) // pay do
        local ok, l = pcall(function() return reader:read_line() end)
        if not ok or type(l) ~= 'string' or l:sub(2, 4) ~= marker(first + i) then good = false break end
        parts[i + 1] = l:sub(i == 0 and 5 + off or 5, 4 + pay)
      end
    end
    if good then return table.concat(parts):sub(1, d[4]) end
    pcall(function() reader:close() end); reader = nil
  end
  L.read_fail = L.read_fail + 1
  return nil
end
function L.close() if reader then pcall(function() reader:close() end); reader = nil end end

-- decoded sprites are kept up to CACHE_MAX bytes (least recently read go first); the big ones (the
-- cover, full card frames, large foes, hero portraits) are kept apart, the last BIG_KEEP of them
local sprites, order, held = {}, {}, 0
local CACHE_MAX = 128 * 1024
local bigs, BIG_KEEP = {}, 3
local function remember(name, s, piece)           -- piece: a finished piece (L.stamp) always stays with the small ones
  local n = #s.bits
  if n > 6000 and not piece then
    table.insert(bigs, 1, { name = name, s = s })
    bigs[BIG_KEEP + 1] = nil
    return
  end
  sprites[name] = s
  order[#order + 1] = name
  held = held + n
  while held > CACHE_MAX and #order > 1 do
    local old = table.remove(order, 1)
    local o = sprites[old]
    if o and old ~= name then held = held - #o.bits; sprites[old] = nil end
  end
end
local function sprite(name)
  local s = sprites[name]
  if s then return s end
  for i = 1, #bigs do
    local b = bigs[i]
    if b.name == name then
      if i > 1 then table.remove(bigs, i); table.insert(bigs, 1, b) end
      return b.s
    end
  end
  local d = SD[name]
  if not d then return nil end          -- a missing sprite draws nothing rather than stopping the game
  local t0 = now()
  local packed = read_sprite(d)
  L.reads = L.reads + 1
  L.read_ms = L.read_ms + now() - t0
  if not packed then return nil end
  local bw = (d[1] + 7) // 8
  local bits = B.unzero(B.decode(packed))
  packed = nil
  if d[5] == 1 then bits = B.unrow(bits, bw, d[2]) end
  s = { w = d[1], h = d[2], bw = bw, bits = bits }
  remember(name, s)
  return s
end
function L.sprite_size(name) local d = SD[name]; if d then return d[1], d[2] end end
function L.has_sprite(name) return SD[name] ~= nil end
function L.forget_sprite(name)
  local s = sprites[name]
  if not s then return end
  sprites[name] = nil
  held = held - #s.bits
  for i = #order, 1, -1 do if order[i] == name then table.remove(order, i) break end end
end

------------------------------------------------------------------ the queue
local Q, K, kn = {}, {}, 0
function L.begin() Q = {}; K = {}; kn = 0 end
local function key(s) kn = kn + 1; K[kn] = s end
local function q(it) it.k = kn; Q[#Q + 1] = it end

-- a line of text as a run: x offset and glyph, one after the other; runs are kept for the strings drawn
-- lately (0.5.0), up to about RUN_MAX letters
local RUN_MAX = 4000
local run_chars, run_fonts = 0, {}
local function run_of(f, s, bold, tight)          -- tight: one pixel less between the letters (0.9.2)
  local set = f.runs
  if bold then set = f.runs_b elseif tight then set = f.runs_t end
  if set then
    local r = set[s]
    if r then return r end
  else
    set = {}
    if bold then f.runs_b = set elseif tight then f.runs_t = set else f.runs = set end
    run_fonts[f] = true
  end
  local r, n, pen = {}, 0, 0
  local lo, hi = 999, -999
  for _, c in utf8.codes(s) do
    local g = f.m[c]
    if not g then
      local bits = glyph(f, c)
      local adv, xo, yo, gw, gh = string.unpack('bbbBB', bits)
      g = { adv = adv, xo = xo, y = f.base + yo, w = gw, h = gh, bw = (gw + 7) // 8, bits = bits }
      f.m[c] = g
    end
    if g.w > 0 then
      r[n + 1], r[n + 2] = pen + g.xo, g
      n = n + 2
      if bold then r[n + 1], r[n + 2] = pen + g.xo + 1, g; n = n + 2 end
      if g.y < lo then lo = g.y end
      if g.y + g.h > hi then hi = g.y + g.h end
    end
    pen = pen + g.adv + (bold and 1 or tight and c ~= 32 and -1 or 0)
  end
  r.w, r.y, r.h = pen, lo, hi - lo
  run_chars = run_chars + #s
  if run_chars > RUN_MAX then
    for k in pairs(run_fonts) do k.runs, k.runs_b, k.runs_t = nil, nil, nil end
    run_chars, run_fonts = #s, { [f] = true }
    set = {}
    if bold then f.runs_b = set elseif tight then f.runs_t = set else f.runs = set end
  end
  set[s] = r
  return r
end

function L.run(s, size, bold, tight) return run_of(font(size), tostring(s), bold, tight) end

function L.text(x, y, s, size, opts)
  s = tostring(s)
  if s == '' then return end
  local bold = opts and opts.bold
  local tight = opts and opts.tight
  local r = run_of(font(size), s, bold, tight)
  if opts and opts.align then
    if opts.align == 'center' then x = x + ((opts.w or 0) - r.w) // 2
    elseif opts.align == 'right' then x = x + (opts.w or 0) - r.w end
  end
  x, y = math.floor(x), math.floor(y)
  key('t' .. x .. ',' .. y .. ',' .. size .. (bold and 'b' or tight and 't' or 'n') .. s)
  if r.h > 0 then q({ x = x, y = y + r.y, h = r.h, top = y, run = r }) end
  return r.w
end

-- true when the sprite can be drawn now (loads it), without drawing it
function L.ready(name) return sprite(name) ~= nil end

-- draws it; false when there is no such picture or it cannot be read now (the next frame tries again)
L.missed = 0
function L.try_sprite(name, x, y)
  local s = sprite(name)
  if not s then L.missed = L.missed + 1 return false end
  x, y = math.floor(x), math.floor(y)
  key('s' .. name .. ',' .. x .. ',' .. y)
  q({ x = x, y = y, h = s.h, bw = s.bw, bits = s.bits })
  return true
end

L.sprite = L.try_sprite

function L.clear(x, y, w, h)
  key('c' .. x .. ',' .. y .. ',' .. w .. ',' .. h)
  q({ kind = 'clear', x = math.floor(x), y = math.floor(y), w = math.floor(w), h = math.floor(h) })
end

function L.hatch(x, y, w, h, step)
  if w <= 0 or h <= 0 then return end
  key('h' .. x .. ',' .. y .. ',' .. w .. ',' .. h .. ',' .. (step or 4))
  q({ kind = 'hatch', x = math.floor(x), y = math.floor(y), w = math.floor(w), h = math.floor(h), step = step or 4 })
end

-- areas of ink (0.10.0). op: 1 black, 2 turned over (black to white and white to black), 3 clear, 4 gray (every second dot goes).
-- shape: nil a box; 'slab' laid down with a broad brush, edges a little uneven (seed picks how); 'tag' a price tag with its
-- point to the left; 'disc' round
local function area(op, x, y, w, h, shape, seed)
  if w <= 0 or h <= 0 then return end
  x, y, w, h = math.floor(x), math.floor(y), math.floor(w), math.floor(h)
  key('a' .. op .. ',' .. x .. ',' .. y .. ',' .. w .. ',' .. h .. (shape and ',' .. shape .. (seed or 0) or ''))
  q({ kind = 'area', op = op, x = x, y = y, w = w, h = h, shape = shape, seed = seed or 0 })
end
function L.fill(x, y, w, h, shape, seed) area(1, x, y, w, h, shape, seed) end
function L.invert(x, y, w, h, shape, seed) area(2, x, y, w, h, shape, seed) end
function L.wipe(x, y, w, h, shape, seed) area(3, x, y, w, h, shape, seed) end
function L.gray(x, y, w, h) area(4, x, y, w, h) end

------------------------------------------------------------------ composing
-- one row of an area: see L.fill
local function area_row(W, base, x0, x1, op, y)
  if x0 < 0 then x0 = 0 end
  if x1 > SW - 1 then x1 = SW - 1 end
  if x1 < x0 then return end
  local chk = y % 2 == 0 and 0xAAAA or 0x5555
  chk = chk << 16 | chk
  for wi = x0 // 32, x1 // 32 do
    local a = wi * 32
    local lo = x0 > a and x0 - a or 0
    local hi = x1 < a + 31 and x1 - a or 31
    local mask = ((1 << (hi - lo + 1)) - 1) << (31 - hi)
    local idx = base + wi + 1
    if op == 1 then W[idx] = W[idx] | mask
    elseif op == 2 then W[idx] = W[idx] ~ mask
    elseif op == 3 then W[idx] = W[idx] & ~mask
    else W[idx] = W[idx] & (chk | ~mask) end
  end
end
-- the whole words wa to wb, and no more than the dots from x0 to x1, for n rows down from row y: column by column
local function area_box(W, top, x0, x1, n, op, y)
  if x0 < 0 then x0 = 0 end
  if x1 > SW - 1 then x1 = SW - 1 end
  if x1 < x0 then return end
  for wi = x0 // 32, x1 // 32 do
    local a = wi * 32
    local lo = x0 > a and x0 - a or 0
    local hi = x1 < a + 31 and x1 - a or 31
    local mask = ((1 << (hi - lo + 1)) - 1) << (31 - hi)
    local i0 = top + wi + 1
    local i1 = i0 - (n - 1) * NW
    if op == 1 then for i = i0, i1, -NW do W[i] = W[i] | mask end
    elseif op == 2 then for i = i0, i1, -NW do W[i] = W[i] ~ mask end
    elseif op == 3 then mask = ~mask for i = i0, i1, -NW do W[i] = W[i] & mask end
    else
      local m1, m2 = 0xAAAAAAAA | ~mask, 0x55555555 | ~mask
      if y % 2 == 1 then m1, m2 = m2, m1 end
      for i = i0, i1, -2 * NW do W[i] = W[i] & m1 end
      for i = i0 - NW, i1, -2 * NW do W[i] = W[i] & m2 end
    end
  end
end
-- how far a row r of h is set in from the left and the right
local WAVE = { 0, 0, 1, 1, 2, 1, 0, 0, 1, 2, 2, 1, 1, 0, 1, 1 }
local function inset(shape, r, w, h, seed)
  if shape == 'tag' then return math.abs(2 * r - h + 1) * 9 // (h - 1), 0 end
  if shape == 'disc' then
    local k = math.floor((h - math.sqrt(h * h - (2 * r - h + 1) ^ 2)) / 2 + 0.5)
    return k, k
  end
  local a = WAVE[(r // 3 + seed) % 16 + 1]
  local b = WAVE[(r // 4 + seed * 5 + 7) % 16 + 1]
  local e = r < h - 1 - r and r or h - 1 - r          -- rows from the nearer edge
  if e < 4 then
    a, b = a + (4 - e) // 2, b + (4 - e) // 2
    -- the first row covers a part of the width, as where the brush was set down
    if e == 0 then a, b = a + (seed * 37 + r) % (w // 3 + 1), b + (seed * 23 + r * 3) % (w // 4 + 1)
    elseif e == 1 then a = a + (seed * 11 + r) % (w // 5 + 1) end
  end
  return a, b
end

-- the 45 degree hatching of a row as one word: dots where (x + phase) divides by the step
local HP = {}
local function hatch_word(st, phase)
  local k = st * 64 + phase
  local w = HP[k]
  if not w then
    w = 0
    for i = 0, 31 do if (i + phase) % st == 0 then w = w | 1 << (31 - i) end end
    HP[k] = w
  end
  return w
end

-- string.unpack formats: a column of 1 to 4 bytes from one row, or from four rows of bw bytes at once
local PART, FOUR = {}, {}
for n = 1, 4 do PART[n] = '>I' .. n end
local function four(n, bw)
  local k = bw * 8 + n
  local f = FOUR[k]
  if not f then
    f = '>I' .. n .. (string.rep('x', bw - n) .. 'I' .. n):rep(3)
    FOUR[k] = f
  end
  return f
end

-- a column of n bytes from eight rows of bw bytes at once, for pictures wider than one word (0.9.1)
local EIGHT = {}
local function eight(n, bw)
  local f = '>I' .. n .. (string.rep('x', bw - n) .. 'I' .. n):rep(7)
  EIGHT[bw * 8 + n] = f
  return f
end

-- ORs a bitmap (rows of bw bytes from byte `first` of bits) into W, a band of BAND rows from y0 with its
-- LAST row first
local function paint(bits, first, x, iy, bw, h, W, y0)
  local ya, yb = y0, y0 + BAND - 1
  if iy > ya then ya = iy end
  if iy + h - 1 < yb then yb = iy + h - 1 end
  if yb < ya then return end
  local top = (y0 + BAND - 1 - ya) * NW          -- the word before the first painted row
  -- four bytes at a time, column by column (the word and the shift are the same for every row), four rows
  -- with one string.unpack (0.5.0)
  local unpack = string.unpack
  local rows = yb - ya + 1
  local n4 = rows // 4
  local n1 = rows - n4 * 4
  local o = first + (ya - iy) * bw
  local bw4 = bw * 4
  for g = 0, bw - 1, 4 do
    local p = x + g * 8
    if p >= SW then break end
    if p > -32 then
      local nb = bw - g
      if nb > 4 then nb = 4 end
      local f1, f4 = PART[nb], FOUR[bw * 8 + nb] or four(nb, bw)
      local wi = p // 32
      local s = 32 - nb * 8 - p + wi * 32        -- shift left into the word (negative: right)
      local q, idx = o + g, top + wi + 1
      local n4 = n4
      if bw > 4 and n4 > 1 and p >= 0 and (s >= 0 or wi < NW - 1) then
        -- a wide picture: eight rows with one string.unpack, and nothing to do where all eight are white
        local f8 = EIGHT[bw * 8 + nb] or eight(nb, bw)
        local bw8 = bw * 8
        local lo = s + 32
        for _ = 1, n4 // 2 do
          local a, b, c, d, e, f, u, v = unpack(f8, bits, q)
          local z = a | b | c | d | e | f | u | v
          if z ~= 0 then
            if z << s ~= 0 then                               -- and nothing for the half of them that is white (0.13.0)
              local i2, i3, i4, i5, i6, i7, i8 = idx - NW, idx - 2 * NW, idx - 3 * NW, idx - 4 * NW, idx - 5 * NW, idx - 6 * NW, idx - 7 * NW
              W[idx] = W[idx] | a << s; W[i2] = W[i2] | b << s
              W[i3] = W[i3] | c << s; W[i4] = W[i4] | d << s
              W[i5] = W[i5] | e << s; W[i6] = W[i6] | f << s
              W[i7] = W[i7] | u << s; W[i8] = W[i8] | v << s
            end
            if s < 0 and z << lo ~= 0 then
              idx = idx + 1
              local i2, i3, i4, i5, i6, i7, i8 = idx - NW, idx - 2 * NW, idx - 3 * NW, idx - 4 * NW, idx - 5 * NW, idx - 6 * NW, idx - 7 * NW
              W[idx] = W[idx] | a << lo; W[i2] = W[i2] | b << lo
              W[i3] = W[i3] | c << lo; W[i4] = W[i4] | d << lo
              W[i5] = W[i5] | e << lo; W[i6] = W[i6] | f << lo
              W[i7] = W[i7] | u << lo; W[i8] = W[i8] | v << lo
              idx = idx - 1
            end
          end
          q = q + bw8; idx = idx - 8 * NW
        end
        n4 = n4 % 2
      end
      if p < 0 or s < 0 then
        -- over two words, or cut at an edge of the screen
        local lo = s + 32
        local left, right = wi >= 0, wi < NW - 1
        for _ = 1, n4 do
          local a, b, c, d = unpack(f4, bits, q)
          local i2, i3, i4 = idx - NW, idx - 2 * NW, idx - 3 * NW
          if left then
            W[idx] = W[idx] | a << s; W[i2] = W[i2] | b << s
            W[i3] = W[i3] | c << s; W[i4] = W[i4] | d << s
          end
          if right then
            W[idx + 1] = W[idx + 1] | a << lo; W[i2 + 1] = W[i2 + 1] | b << lo
            W[i3 + 1] = W[i3 + 1] | c << lo; W[i4 + 1] = W[i4 + 1] | d << lo
          end
          q = q + bw4; idx = i4 - NW
        end
        for _ = 1, n1 do
          local a = unpack(f1, bits, q)
          if left then W[idx] = W[idx] | a << s end
          if right then W[idx + 1] = W[idx + 1] | a << lo end
          q = q + bw; idx = idx - NW
        end
      else
        for _ = 1, n4 do
          local a, b, c, d = unpack(f4, bits, q)
          local i2, i3, i4 = idx - NW, idx - 2 * NW, idx - 3 * NW
          W[idx] = W[idx] | a << s; W[i2] = W[i2] | b << s
          W[i3] = W[i3] | c << s; W[i4] = W[i4] | d << s
          q = q + bw4; idx = i4 - NW
        end
        for _ = 1, n1 do
          W[idx] = W[idx] | unpack(f1, bits, q) << s
          q = q + bw; idx = idx - NW
        end
      end
    end
  end
end

-- a line of text that is painted again in a later frame is made into one small picture first (0.9.1): four
-- bytes at a time instead of letter by letter. Most taps repaint lines that did not change.
L.builds = 0                -- pages built so far
local T = {}
local function bake(r)
  local x0, x1 = 0, 0
  for i = 1, #r, 2 do
    local a = r[i]
    local b = a + r[i + 1].w
    if a < x0 then x0 = a end
    if b > x1 then x1 = b end
  end
  if r.h > BAND or x1 - x0 > SW then r.seen = -1 return end      -- too large: stays letters
  local nw = (x1 - x0 + 31) // 32
  table.move(ZERO, 1, BAND * NW, 1, T)
  for i = 1, #r, 2 do
    local g = r[i + 1]
    paint(g.bits, 6, r[i] - x0, g.y - r.y, g.bw, g.h, T, 0)
  end
  if WIDE then trim(T) end
  local fmt, rows, pack, unpack = '>' .. string.rep('I4', nw), {}, string.pack, table.unpack
  for y = 0, r.h - 1 do
    local a = (BAND - 1 - y) * NW
    rows[y + 1] = pack(fmt, unpack(T, a + 1, a + nw))
  end
  ink_of(r)                                                      -- asked for later, when the letters are gone
  r.bits, r.bw, r.x0 = table.concat(rows), nw * 4, x0
  for i = #r, 1, -1 do r[i] = nil end
end

-- paints one item into W, a band of BAND rows starting at y0 with its LAST row first, as the BMP wants it
local function apply(it, W, y0)
  local r = it.run
  if r then
    if not r.bits and r.seen ~= L.builds then
      if r.seen and r.seen >= 0 then bake(r) else r.seen = r.seen or L.builds end
    end
    if r.bits then return paint(r.bits, 1, it.x + r.x0, it.y, r.bw, r.h, W, y0) end
    local x, y = it.x, it.top
    for i = 1, #r, 2 do
      local g = r[i + 1]
      paint(g.bits, 6, x + r[i], y + g.y, g.bw, g.h, W, y0)
    end
    return
  end
  if it.bits then return paint(it.bits, 1, it.x, it.y, it.bw, it.h, W, y0) end
  local iy, ya, yb = it.y, y0, y0 + BAND - 1
  local iy0 = iy
  if iy > ya then ya = iy end
  if iy + it.h - 1 < yb then yb = iy + it.h - 1 end
  if yb < ya then return end
  local top = (y0 + BAND - 1 - ya) * NW          -- the word before the first painted row
  if it.kind == 'clear' then
    area_box(W, top, it.x, it.x + it.w - 1, yb - ya + 1, 3, ya)
    return
  end
  if it.kind == 'area' then
    local op, shape = it.op, it.shape
    if not shape then area_box(W, top, it.x, it.x + it.w - 1, yb - ya + 1, op, ya) return end
    -- the words in the middle of a slab are full in every row but the first two and the last two
    local x1 = it.x + it.w - 1
    local ma, mb = (it.x + 35) // 32 * 32, (x1 - 2) // 32 * 32 - 1
    local ra, rb = math.max(ya, iy0 + 2), math.min(yb, iy0 + it.h - 3)
    local mid = shape == 'slab' and mb > ma and ma >= 0 and mb < SW and rb >= ra
    if mid then area_box(W, top - (ra - ya) * NW, ma, mb, rb - ra + 1, op, ra) end
    for ry = ya, yb do
      local a, b = inset(shape, ry - iy0, it.w, it.h, it.seed)
      local base = top - (ry - ya) * NW
      if mid and ry >= ra and ry <= rb then
        area_row(W, base, it.x + a, ma - 1, op, ry); area_row(W, base, mb + 1, x1 - b, op, ry)
      else area_row(W, base, it.x + a, x1 - b, op, ry) end
    end
    return
  end
  if it.kind == 'hatch' then
    local st, x0, x1 = it.step, math.max(it.x, 0), math.min(it.x + it.w - 1, SW - 1)
    if x1 < x0 then return end
    for wi = x0 // 32, x1 // 32 do
      local a = wi * 32
      local lo = x0 > a and x0 - a or 0
      local hi = x1 < a + 31 and x1 - a or 31
      local mask = ((1 << (hi - lo + 1)) - 1) << (31 - hi)
      for ry = ya, yb do
        local idx = top - (ry - ya) * NW + wi + 1
        W[idx] = W[idx] | hatch_word(st, (ry + a) % st) & mask
      end
    end
  end
end

-- a finished piece kept as one picture (0.5.0: hand cards): the first time, fn draws it with its corner at
-- 0, 0 and the result, w x h with w a multiple of 8, is kept like a sprite; after that it is one item to
-- paint. Not kept when a picture in it could not be read.
function L.stamp(name, x, y, w, h, fn)
  local s = sprites[name]
  if not s then
    local q0, k0, kn0, m0 = Q, K, kn, L.missed
    Q, K, kn = {}, {}, 0
    fn()
    local items = Q
    Q, K, kn = q0, k0, kn0
    local bw, W, rows = w // 8, {}, {}
    local nw = (bw + 3) // 4
    local fmt = '>' .. string.rep('I4', nw)
    for y0 = 0, h - 1, BAND do
      table.move(ZERO, 1, BAND * NW, 1, W)
      for i = 1, #items do apply(items[i], W, y0) end
      if WIDE then trim(W) end
      for r = 0, math.min(BAND, h - y0) - 1 do
        local a = (BAND - 1 - r) * NW
        rows[#rows + 1] = string.pack(fmt, table.unpack(W, a + 1, a + nw)):sub(1, bw)
      end
    end
    s = { w = w, h = h, bw = bw, bits = table.concat(rows) }
    if L.missed == m0 then remember(name, s, true) end
  end
  x, y = math.floor(x), math.floor(y)
  key('s' .. name .. ',' .. x .. ',' .. y)
  q({ x = x, y = y, h = h, bw = s.bw, bits = s.bits })
end

-- the same for a piece anywhere on the page: it is painted from a whole word on, which halves the work. fn gets the x to
-- draw at (0 to 31); y is 0 (0.10.0)
function L.piece(name, x, y, w, h, fn)
  local o = x % 32
  L.stamp(name .. '/' .. o, x - o, y, (o + w + 7) // 8 * 8, h, function() fn(o) end)
end

function L.stamped(name) return sprites[name] ~= nil end

-- the lowest n bands of a page, painted once and kept as they go into the picture (0.15.0): fn draws them as it would a page.
-- nil when a picture in it could not be read. L.under lays one under everything else: that costs next to nothing
function L.scene(n, fn)
  local q0, k0, kn0, m0 = Q, K, kn, L.missed
  Q, K, kn = {}, {}, 0
  fn()
  local items = Q
  Q, K, kn = q0, k0, kn0
  if L.missed ~= m0 then return nil end
  local W, rows = {}, {}
  for b = 0, n - 1 do
    table.move(ZERO, 1, BAND * NW, 1, W)
    for i = 1, #items do apply(items[i], W, b * BAND) end
    if WIDE then trim(W) end
    rows[b] = string.pack(PACK_BAND, table.unpack(W, 1, BAND * NW))
  end
  return { rows = rows, n = n }
end
function L.under(s)
  key('u' .. s.name)
  table.insert(Q, 1, { kind = 'under', x = 0, y = 0, w = SW, h = s.n * BAND, rows = s.rows, k = kn })
end

local function le32(v) return string.pack('<I4', v) end
local HEADER = 'BM' .. le32(62 + SW * SH // 8) .. le32(0) .. le32(62) .. le32(40) .. le32(SW) .. le32(SH)
  .. string.pack('<I2I2', 1, 1) .. le32(0) .. le32(SW * SH // 8) .. le32(2835) .. le32(2835) .. le32(2) .. le32(0)
  .. string.char(255, 255, 255, 0, 0, 0, 0, 0)

-- rows of each band from the last build, kept with the calls that made them, so a band whose
-- calls did not change is reused as it is (most taps change only a few bands)
local cache = {}
L.reused = 0

local function band_key(list)
  local ks, last = {}, nil
  for _, it in ipairs(list) do
    if it.k ~= last then ks[#ks + 1] = K[it.k]; last = it.k end
  end
  return table.concat(ks, '\1')
end

local function band_rows(list, b, W)
  local u = list[1].kind == 'under' and list[1].rows[b]
  if u and #list == 1 then return u end
  if u then W = { string.unpack(PACK_BAND, u) } else table.move(ZERO, 1, BAND * NW, 1, W) end
  for k = u and 2 or 1, #list do apply(list[k], W, b * BAND) end
  if WIDE then trim(W) end
  return string.pack(PACK_BAND, table.unpack(W, 1, BAND * NW))
end

local last, lastK = nil, nil               -- what was painted last
-- paints the bands of the last page again over another scene (L.under) and puts them by: when only the scene has changed in a
-- band by the next page, it is done already (0.15.0)
function L.prepaint(s)
  if not last then return end
  local K0 = K
  K = lastK
  K[0] = 'u' .. s.name
  local W = {}
  for b = 0, s.n - 1 do
    local list, slot = last[b], cache[b]
    if list and slot and list[1].kind == 'under' then
      local l = table.move(list, 2, #list, 2, { { kind = 'under', rows = s.rows, k = 0 } })
      local bk = band_key(l)
      if slot[1].key ~= bk and not (slot[2] and slot[2].key == bk) then slot[3] = { key = bk, rows = band_rows(l, b, W) } end
    end
  end
  K = K0
end

function L.compose()
  local bands = {}
  for i = 1, #Q do
    local it = Q[i]
    local y, y1 = it.y, it.y + it.h - 1
    if y1 >= 0 and y < SH then
      if y < 0 then y = 0 end
      if y1 >= SH then y1 = SH - 1 end
      for b = y // BAND, y1 // BAND do
        local t = bands[b]
        if not t then t = {}; bands[b] = t end
        t[#t + 1] = it
      end
    end
  end
  -- each band is kept as one string, its rows bottom first as the BMP wants them (0.5.0)
  last, lastK = bands, K
  local W = {}
  local out = { HEADER }
  L.reused = 0
  for b = NB - 1, 0, -1 do
    local list = bands[b]
    if not list then out[NB - b + 1] = BLANK
    else
      local bk = band_key(list)
      local slot = cache[b]
      if not slot then slot = {}; cache[b] = slot end
      local c = (slot[1] and slot[1].key == bk and slot[1]) or (slot[2] and slot[2].key == bk and slot[2]) or (slot[3] and slot[3].key == bk and slot[3])
      if c then
        if c == slot[2] then slot[1], slot[2] = slot[2], slot[1]
        elseif c == slot[3] then slot[1], slot[2], slot[3] = c, slot[1], nil end
        L.reused = L.reused + 1
      else
        c = { key = bk, rows = band_rows(list, b, W) }
        slot[2] = slot[1]; slot[1] = c                         -- keep this and the one before
      end
      out[NB - b + 1] = c.rows
    end
  end
  return table.concat(out)
end

------------------------------------------------------------------ drawing
L.mode = 'image'            -- 'image', or 'native' when the device refused the image
L.last_ms = 0               -- time the last build took (shown on the device test screen)
local img, img_key, old = nil, nil, {}

local function now() local ok, t = pcall(function() return ctx.clock:millis() end); return ok and tonumber(t) or 0 end

function L.flush(gg)
  -- release pictures replaced in an earlier frame (never in the frame that drew them)
  for i = #old, 1, -1 do pcall(function() old[i]:release() end); old[i] = nil end
  local k = table.concat(K, '\1')
  if L.mode == 'image' and (k ~= img_key or not img) then
    -- the frame that drew the old layer has finished: free it before decoding the new one, so a
    -- screen with several pictures stays inside the 8 decoded images
    if img then pcall(function() img:release() end); img = nil end
    pcall(function() ctx.budget:extend() end)
    local t0 = now()
    -- a fault in the painting must not leave a blank page: the firmware font takes over and the text of
    -- the fault is kept (main.lua writes it on the page)
    local made, bytes = pcall(L.compose)
    if not made then L.err = tostring(bytes); cache = {} end
    local ok, im = false, nil
    if made then ok, im = pcall(function() return ctx.image:decode(bytes) end) end
    if __TEST then __TEST.bytes = bytes end
    bytes = nil
    L.built = true                           -- U.draw frees memory once at the end of the frame
    L.last_ms = now() - t0
    L.builds = L.builds + 1
    if ok and im then
      img, img_key = im, k
    else
      L.mode = 'native'
    end
  end
  if L.mode == 'image' and img then
    gg:image(img, 0, 0)
  else
    -- fallback: the firmware font, no sprites
    for _, s in ipairs(K) do
      if s:sub(1, 1) == 't' then
        local x, y, size, _b, rest = s:match('^t(%-?%d+),(%-?%d+),([ri]?%d+)([bnt])(.*)$')
        local n = tonumber((size:gsub('%a', '')))
        local f = ctx.fonts and (n >= 30 and ctx.fonts.large or n >= 24 and ctx.fonts.medium or ctx.fonts.small)
        pcall(function() gg:text(tonumber(x), tonumber(y), rest, { font = f }) end)
      end
    end
  end
end

-- the page as it was flushed last; false when there is no image to show again
function L.again(gg)
  if L.mode ~= 'image' or not img then return false end
  gg:image(img, 0, 0)
  return true
end

function L.reset() img_key = nil; cache = {} end

-- free memory now if the host lets us (collectgarbage is missing on the device; ctx.gc instead)
function L.gc()
  if collectgarbage then pcall(collectgarbage, 'collect') return end
  pcall(function()
    local g = ctx.gc
    if type(g) == 'function' then g(ctx) elseif type(g) == 'table' and g.collect then g:collect() end
  end)
end

return L
