-- Screen art for the Letter Blocks look (shared with NYT Games and Sudoku; this copy adds pic and wipe for the pieces). Shapes and big letters are recorded, rasterized into one
-- 480 x 792 1 bit BMP and drawn with a single image command. Native text goes on top. If the host
-- cannot decode the image, the same list is drawn as plain vector frames.
local G = require('glyphs')
local P = require('pieces')                     -- the selectable piece sets, one character per number
local DEC = {}
for i = 1, #P.ALPHA do DEC[P.ALPHA:byte(i)] = i - 1 end
for name, set in pairs(P) do if name ~= 'ALPHA' then G[name] = set end end

-- Speed: the picture is kept as 33 bands of 24 rows. A frame repaints only bands whose list of shapes
-- changed. Shapes go into three layers, each cached on top of the one before: C.layer(1) for what never
-- changes on a screen (the board), C.layer(2) for what changes now and then (the pieces), C.layer(3), the
-- default, for the rest. C.base(true) is layer 1.
local W, H, BH = 480, 792, 24
local NB = H // BH
local FULL = 0xFFFFFFFF
local C = {}
local LAYERS = { {}, {}, {} }
local ops = LAYERS[3]
local rows, src, Y0, Y1 = {}, nil, 0, 0          -- band being painted: rows Y0 to Y1 over string src
local cache = { img = nil, old = nil, tried = false }
local sigs, strs = { {}, {}, {} }, { {}, {}, {} }  -- per layer and band: shape list and picture so far

function C.begin() LAYERS = { {}, {}, {} }; ops = LAYERS[3] end
function C.layer(n) ops = LAYERS[n] end
function C.base(on) ops = LAYERS[on and 1 or 3] end
function C.ops()
  local all = {}
  for i = 1, 3 do for _, o in ipairs(LAYERS[i]) do all[#all + 1] = o end end
  return all
end

local function add(...) ops[#ops + 1] = { ... } end
-- framed rounded block with white face: border th
function C.box(x, y, w, h, r, th) add('box', x, y, w, h, r or 0, th or 1) end
-- the frame alone, without the white face
function C.ring(x, y, w, h, r, th) add('ring', x, y, w, h, r or 0, th or 1) end
-- dotted drop shadow of a block, drawn before the block
function C.shadow(x, y, w, h, r, d) add('shadow', x, y, w, h, r or 0, d or 5) end
-- gray dots inside a block
function C.dots(x, y, w, h, r, step) add('dots', x, y, w, h, r or 0, step or 3) end
function C.fill(x, y, w, h, r, white) add('fill', x, y, w, h, r or 0, white and 0 or 1) end
function C.disc(cx, cy, r, white) add('fill', cx - r, cy - r, 2 * r + 1, 2 * r + 1, r, white and 0 or 1) end
function C.line(x1, y1, x2, y2, th) add('line', x1, y1, x2, y2, th or 1) end

function C.width(set, s)
  local f, w = G[set], 0
  for ch in s:gmatch('.') do
    local gl = f.c[ch]
    w = w + (gl and gl[1] or f.space)
  end
  return w
end
-- letters centered on cx, capitals centered on cy
function C.word(set, cx, cy, s) add('word', set, cx - C.width(set, s) // 2, cy - G[set].cap // 2, s) end
function C.word_left(set, x, cy, s) add('word', set, x, cy - G[set].cap // 2, s) end

-- a picture from a glyph set with its top left corner at x, y; wipe clears its shape to white instead
function C.pic(set, x, y, ch) add('word', set, x + 2, y, ch) end
function C.wipe(set, x, y, ch) add('wipe', set, x + 2, y, ch) end
-- wipe the shape ch2 of set2 and draw ch of set in one pass (same picture size)
function C.stamp(set, x, y, ch, set2, ch2) add('stamp', set, x, y, ch, set2, ch2) end

------------------------------------------------------------------ raster

local LM, RM = {}, {}
for i = 0, 31 do LM[i] = FULL >> i; RM[i] = (FULL << (31 - i)) & FULL end
local DOTS = {}                                   -- dot pattern words per step
local function dot_words(step)
  local t = {}
  for i = 0, 14 do
    local dm = 0
    for bit = (-i * 32) % step, 31, step do dm = dm | (1 << (31 - bit)) end
    t[i + 1] = dm
  end
  DOTS[step] = t
  return t
end

local FMT = '>' .. string.rep('I4', W // 32)
local ROWB = W // 8
local BLANK = string.rep('\0', ROWB * BH)

local function get_row(y)
  local row = rows[y]
  if not row then
    row = { string.unpack(FMT, src, (Y1 - y) * ROWB + 1) }
    rows[y] = row
  end
  return row
end

local function span(y, x0, x1, mode, step)
  if y < Y0 or y > Y1 then return end
  if x0 < 0 then x0 = 0 end
  if x1 > W - 1 then x1 = W - 1 end
  if x1 < x0 then return end
  if mode == 2 and y % step ~= 0 then return end
  local row = rows[y] or get_row(y)
  local i, j = x0 // 32 + 1, x1 // 32 + 1
  local a, b = LM[x0 % 32], RM[x1 % 32]
  if i == j then a = a & b end
  if mode == 1 then
    row[i] = row[i] | a
    if i ~= j then
      for k = i + 1, j - 1 do row[k] = FULL end
      row[j] = row[j] | b
    end
  elseif mode == 0 then
    row[i] = row[i] & ~a
    if i ~= j then
      for k = i + 1, j - 1 do row[k] = 0 end
      row[j] = row[j] & ~b
    end
  elseif step == 1 then
    local c = (y % 2 == 0) and 0xAAAAAAAA or 0x55555555
    row[i] = row[i] | (c & a)
    if i ~= j then
      for k = i + 1, j - 1 do row[k] = row[k] | c end
      row[j] = row[j] | (c & b)
    end
  else
    local d = DOTS[step] or dot_words(step)
    row[i] = row[i] | (d[i] & a)
    if i ~= j then
      for k = i + 1, j - 1 do row[k] = row[k] | d[k] end
      row[j] = row[j] | (d[j] & b)
    end
  end
end

local INSET = {}                                  -- corner inset per radius and row
local function insets(r)
  local t = {}
  for e = 0, r - 1 do
    local dy = r - e - 0.5
    t[e] = math.floor(r - math.sqrt(r * r - dy * dy) + 0.5)
  end
  INSET[r] = t
  return t
end

local function radius(w, h, r)
  if r > w // 2 then r = w // 2 end
  if r > h // 2 then r = h // 2 end
  return r < 0 and 0 or r
end

local function rrect(x, y, w, h, r, mode, step)
  if w <= 0 or h <= 0 then return end
  r = radius(w, h, r)
  local t = INSET[r] or insets(r)
  for j = math.max(0, Y0 - y), math.min(h - 1, Y1 - y) do
    local inset = t[j] or t[h - 1 - j] or 0
    span(y + j, x + inset, x + w - 1 - inset, mode, step)
  end
end

local function ring(x, y, w, h, r, th)
  r = radius(w, h, r)
  local iw, ih = w - 2 * th, h - 2 * th
  local ir = radius(iw, ih, r - th)
  local t, u = INSET[r] or insets(r), INSET[ir] or insets(ir)
  for j = math.max(0, Y0 - y), math.min(h - 1, Y1 - y) do
    local a = t[j] or t[h - 1 - j] or 0
    local q = j - th
    if q < 0 or q >= ih then span(y + j, x + a, x + w - 1 - a, 1)
    else
      local b = th + (u[q] or u[ih - 1 - q] or 0)
      span(y + j, x + a, x + b - 1, 1)
      span(y + j, x + w - b, x + w - 1 - a, 1)
    end
  end
end

-- letters are unpacked once into 32 bit words per row
local GW = {}
local function glyph(set, ch)
  local gl = G[set].c[ch]
  if not gl then return nil end
  local d, p, list, wide = gl[2], 1, {}, 0
  local dec = gl[3] and DEC
  local function at(i) local v = d:byte(i); if dec then return dec[v] end return v end
  while p <= #d do
    local n = at(p); p = p + 1
    local runs = {}
    for _ = 1, n do
      local s, len = at(p), at(p + 1); p = p + 2
      runs[#runs + 1] = { s, s + len - 1 }
      if s + len > wide then wide = s + len end
    end
    list[#list + 1] = runs
  end
  local nw = (wide + 31) // 32
  local out = { nw = nw, n = #list, adv = gl[1] }
  for j, runs in ipairs(list) do
    for k = 0, nw - 1 do
      local m = 0
      for _, q in ipairs(runs) do
        local a, b = math.max(q[1] - k * 32, 0), math.min(q[2] - k * 32, 31)
        if a <= b then m = m | (LM[a] & RM[b]) end
      end
      out[(j - 1) * nw + k + 1] = m
    end
  end
  GW[set .. ch] = out
  return out
end

local function word(set, x, y, str, clear)
  local f = G[set]
  y = y - (f.lift or 0)
  for ch in str:gmatch('.') do
    local gl = GW[set .. ch] or glyph(set, ch)
    if gl then
      local gx, nw = x - 2, gl.nw
      local i0, sh = gx // 32, gx % 32
      for j = math.max(0, Y0 - y), math.min(gl.n - 1, Y1 - y) do
        local row = rows[y + j] or get_row(y + j)
        for k = 1, nw do
          local m = gl[j * nw + k]
          if m ~= 0 then
            local i = i0 + k
            if clear then
              if i >= 1 and i <= 15 then row[i] = row[i] & ~(m >> sh) end
              if sh > 0 and i >= 0 and i < 15 then row[i + 1] = row[i + 1] & ~((m << (32 - sh)) & FULL) end
            else
              if i >= 1 and i <= 15 then row[i] = row[i] | (m >> sh) end
              if sh > 0 and i >= 0 and i < 15 then row[i + 1] = row[i + 1] | ((m << (32 - sh)) & FULL) end
            end
          end
        end
      end
      x = x + gl.adv
    else x = x + f.space end
  end
end

local function stamp(set, x, y, ch, set2, ch2)
  local a, b = GW[set .. ch] or glyph(set, ch), GW[set2 .. ch2] or glyph(set2, ch2)
  local i0, sh, nw, nb = x // 32 + 1, x % 32, a.nw, b.nw
  local up = 32 - sh
  for j = math.max(0, Y0 - y), math.min(b.n - 1, Y1 - y) do
    local p, q = j * nw, j * nb
    local m1, m2 = b[q + 1], nb > 1 and b[q + 2] or 0
    if m1 | m2 ~= 0 then
      local k1, k2 = a[p + 1] or 0, nw > 1 and a[p + 2] or 0
      local row = rows[y + j] or get_row(y + j)
      if sh == 0 then
        row[i0] = row[i0] & ~m1 | k1
        row[i0 + 1] = row[i0 + 1] & ~m2 | k2
      else
        row[i0] = row[i0] & ~(m1 >> sh) | (k1 >> sh)
        row[i0 + 1] = row[i0 + 1] & ~((m1 << up) & FULL | (m2 >> sh)) | (k1 << up) & FULL | (k2 >> sh)
        local t = (m2 << up) & FULL
        if t ~= 0 then row[i0 + 2] = row[i0 + 2] & ~t | (k2 << up) & FULL end
      end
    end
  end
end

local function raster(o)
  local k = o[1]
  if k == 'box' then
    local x, y, w, h, r, th = o[2], o[3], o[4], o[5], o[6], o[7]
    rrect(x + th, y + th, w - 2 * th, h - 2 * th, r - th, 0)
    ring(x, y, w, h, r, th)
  elseif k == 'ring' then ring(o[2], o[3], o[4], o[5], o[6], o[7])
  elseif k == 'shadow' then rrect(o[2] + o[7], o[3] + o[7], o[4], o[5], o[6], 2, 2)
  elseif k == 'dots' then rrect(o[2], o[3], o[4], o[5], o[6], 2, o[7])
  elseif k == 'fill' then rrect(o[2], o[3], o[4], o[5], o[6], o[7])
  elseif k == 'line' then
    local x1, y1, x2, y2, th = o[2], o[3], o[4], o[5], o[6]
    local e = th // 2
    if x1 == x2 or y1 == y2 then
      local xa, xb = math.min(x1, x2) - e, math.max(x1, x2) - e + th - 1
      for y = math.max(Y0, math.min(y1, y2) - e), math.min(Y1, math.max(y1, y2) - e + th - 1) do span(y, xa, xb, 1) end
    else
      local n = math.max(math.abs(x2 - x1), math.abs(y2 - y1), 1)
      for i = 0, n do
        local x = x1 + math.floor((x2 - x1) * i / n + 0.5)
        local y = y1 + math.floor((y2 - y1) * i / n + 0.5)
        for t = 0, th - 1 do span(y - e + t, x - e, x - e + th - 1, 1) end
      end
    end
  elseif k == 'word' then word(o[2], o[3], o[4], o[5])
  elseif k == 'stamp' then stamp(o[2], o[3], o[4], o[5], o[6], o[7])
  elseif k == 'wipe' then word(o[2], o[3], o[4], o[5], true) end
end

-- first and last row a shape can touch
local function extent(o)
  local k = o[1]
  if k == 'line' then
    local e = o[6]
    return math.min(o[3], o[5]) - e, math.max(o[3], o[5]) + e
  elseif k == 'word' or k == 'wipe' then
    local f = G[o[2]]
    return o[4] - (f.lift or 0), o[4] + 2 * f.cap
  elseif k == 'stamp' then return o[4], o[4] + G[o[2]].size - 1
  elseif k == 'shadow' then return o[3] + o[7], o[3] + o[7] + o[5] - 1 end
  return o[3], o[3] + o[5] - 1
end

-- sort a list of shapes into bands; returns shapes and signature text per band
local function split(list)
  local bo, bt = {}, {}
  for i = 1, NB do bo[i] = {}; bt[i] = {} end
  for _, o in ipairs(list) do
    local a, b = extent(o)
    local t = table.concat(o, ',')
    for i = math.max(a // BH, 0) + 1, math.min(b // BH, NB - 1) + 1 do
      local p, q = bo[i], bt[i]
      p[#p + 1] = o
      q[#q + 1] = t
    end
  end
  return bo, bt
end

-- paint shapes of band i over the band string under; rows are stored bottom up, as in the BMP
local function paint_band(i, list, under)
  if #list == 0 then return under end
  Y0, Y1, rows, src = (i - 1) * BH, i * BH - 1, {}, under
  for _, o in ipairs(list) do raster(o) end
  local out = {}
  for y = Y1, Y0, -1 do
    local row = rows[y]
    local p = (Y1 - y) * ROWB
    out[#out + 1] = row and string.pack(FMT, table.unpack(row, 1, 15)) or under:sub(p + 1, p + ROWB)
  end
  rows, src = {}, nil
  return table.concat(out)
end

-- brings every band up to date; true when any of them changed
local function update()
  local under, fresh = nil, {}
  for l = 1, 3 do
    local bo, bt = split(LAYERS[l])
    local sig, str = sigs[l], strs[l]
    for i = 1, NB do
      local t = table.concat(bt[i], ';')
      if fresh[i] or t ~= sig[i] then
        str[i] = paint_band(i, bo[i], under and under[i] or BLANK)
        sig[i] = t
        fresh[i] = true
      end
    end
    under = str
  end
  return next(fresh) ~= nil
end

local OFF, PIX = 14 + 40 + 8, ROWB * H
local HEAD = 'BM' .. string.pack('<I4I2I2I4', OFF + PIX, 0, 0, OFF)
  .. string.pack('<I4i4i4I2I2I4I4i4i4I4I4', 40, W, H, 1, 1, 0, PIX, 2835, 2835, 2, 0)
  .. '\255\255\255\0\0\0\0\0'

local function bmp()
  local out = { HEAD }
  for i = NB, 1, -1 do out[#out + 1] = strs[3][i] end
  return table.concat(out)
end

local function vectors(g, textfn)
  for _, o in ipairs(C.ops()) do
    local k = o[1]
    if k == 'box' or k == 'ring' then
      for i = 0, o[7] - 1 do g:rect(o[2] + i, o[3] + i, o[4] - 2 * i, o[5] - 2 * i, { line_width = 1 }) end
    elseif k == 'dots' then
      for yy = o[3] + 5, o[3] + o[5] - 5, 6 do g:line(o[2] + 2, yy, o[2] + o[4] - 3, yy) end
    elseif k == 'fill' and o[7] == 1 then g:rect(o[2], o[3], o[4], o[5], { fill = true })
    elseif k == 'line' then g:line(o[2], o[3], o[4], o[5])
    elseif k == 'word' or k == 'stamp' then textfn(o[3], o[4], o[5], o[2]) end
  end
end

-- draw the recorded art; textfn(x, y, str, set) stands in for big letters in the fallback
function C.paint(g, textfn)
  pcall(function() ctx.budget:extend() end)
  if update() or not cache.tried then
    pcall(function() ctx.budget:extend() end)
    local ok, img = pcall(function() return ctx.image:decode(bmp()) end)
    local gone = cache.old                          -- drawn two pictures ago: its frame is finished
    cache.old, cache.img = cache.img, (ok and img) or nil
    cache.tried = true
    if gone then pcall(function() gone.release(gone) end) end
  end
  if cache.img then g:image(cache.img, 0, 0) else vectors(g, textfn) end
end

return C
