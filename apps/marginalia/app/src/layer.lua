-- The paper layer: all text (IM Fell English SC glyphs) and 1 bit sprites of a screen are ORed into
-- one 480 x 800 1 bit image, which is drawn first with a single image call. Vector lines and the
-- four tone pictures are drawn on top of it. The image is rebuilt only when its contents change.
--
--   L.begin()                         start a frame
--   L.text(x, y, s, size, opts)       y is the top of the line box; opts: bold, align ('center' |
--                                     'right'), w (box width for align)
--   L.sprite(name, x, y)              a generated sprite (data/sprites.txt, read when first drawn)
--   L.clear(x, y, w, h)               white out a box (for things drawn over others)
--   L.hatch(x, y, w, h, step)         45 degree hatching
--   L.flush(gg)                       build if changed, draw at 0, 0
--   L.width(s, size, bold), L.wrap(s, size, maxw, bold), L.lh(size), L.sprite_size(name)
local B = require('b64')
local FD = require('fontdata')
-- the sprites live in the package data section (0.3.4), not in the code: name -> { w, h, first
-- record, records }; see tools/pack_sprites.py
local SD = require('spriteindex')

local L = {}
local SW, SH, NW = 480, 800, 20          -- NW words of 24 bits per row
local BAND = 32
local BLANK = string.rep('\0', SW // 8)

------------------------------------------------------------------ fonts
local fonts = {}
local function font(size)
  local f = fonts[size]
  if f then return f end
  local d = FD[size]
  if not d then error('no font size ' .. tostring(size)) end
  f = { lh = d.lh, base = d.base, g = {} }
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
  for _, c in utf8.codes(s) do w = w + string.unpack('b', glyph(f, c)) + (bold and 1 or 0) end
  return w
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
-- one reader for data/sprites.txt, reused (seek to the record); reopened once when a read fails
local reader = nil
L.reads, L.read_ms, L.read_fail = 0, 0, 0
local function read_sprite(d)
  for attempt = 1, 2 do
    if not reader then
      local ok, r = pcall(function() return ctx.package:open_text(SD._file, { max_line_bytes = 512 }) end)
      if not ok or r == nil or type(r) == 'string' then return nil end
      reader = r
    end
    local parts, good = {}, pcall(function() reader:seek(d[3] * SD._stride) end)
    if good then
      for i = 0, d[4] - 1 do
        local ok, l = pcall(function() return reader:read_line() end)
        if not ok or type(l) ~= 'string' or l:sub(2, 4) ~= marker(d[3] + i) then good = false break end
        parts[i + 1] = l
      end
    end
    if good then return table.concat(parts) end
    pcall(function() reader:close() end); reader = nil
  end
  L.read_fail = L.read_fail + 1
  return nil
end
function L.close() if reader then pcall(function() reader:close() end); reader = nil end end

-- decoded sprites are kept up to CACHE_MAX bytes (least recently used go first); a big one (the
-- title frame, full card frames) is kept alone in its own slot
local sprites, order, held = {}, {}, 0
local CACHE_MAX = 96 * 1024
local big = { name = nil, s = nil }
local function remember(name, s)
  local n = #s.bits
  if n > 6000 then big.name, big.s = name, s return end
  sprites[name] = s
  order[#order + 1] = name
  held = held + n
  while held > CACHE_MAX and #order > 1 do
    local old = table.remove(order, 1)
    local o = sprites[old]
    if o and old ~= name then held = held - #o.bits; sprites[old] = nil end
  end
end
-- L.provider(name) -> w, h, bits for sprites not in spritedata (the 1 bit engravings in the data
-- section, d_ names); set by ui.lua
L.provider = nil
local function sprite(name)
  local s = sprites[name]
  if s then return s end
  if big.name == name then return big.s end
  local d = SD[name]
  if not d and L.provider then
    local w, h, bits = L.provider(name)
    if not bits then return nil end
    s = { w = w, h = h, bw = (w + 7) // 8, bits = bits }
    remember(name, s)
    return s
  end
  if not d then return nil end          -- a missing sprite draws nothing rather than stopping the game
  local t0 = now()
  local packed = read_sprite(d)
  L.reads = L.reads + 1
  L.read_ms = L.read_ms + now() - t0
  if not packed then return nil end
  s = { w = d[1], h = d[2], bw = (d[1] + 7) // 8, bits = B.unzero(B.decode(packed)) }
  packed = nil
  remember(name, s)
  return s
end
function L.sprite_size(name) local d = SD[name]; return d[1], d[2] end
-- a 1 bit sprite's pixels (rows MSB left, bw bytes a row), for pictures that composite it
function L.bits(name) local sp = sprite(name); if not sp then error('no sprite ' .. tostring(name)) end; return sp.w, sp.h, sp.bw, sp.bits end
function L.has_sprite(name) return SD[name] ~= nil end
function L.forget_sprite(name) sprites[name] = nil end

------------------------------------------------------------------ the queue
local Q, K, kn = {}, {}, 0
function L.begin() Q = {}; K = {}; kn = 0 end
local function key(s) kn = kn + 1; K[kn] = s end
local function q(it) it.k = kn; Q[#Q + 1] = it end

function L.text(x, y, s, size, opts)
  s = tostring(s)
  if s == '' then return end
  local f = font(size)
  local bold = opts and opts.bold
  local w = nil
  if opts and opts.align then
    w = L.width(s, size, bold)
    if opts.align == 'center' then x = x + ((opts.w or 0) - w) // 2
    elseif opts.align == 'right' then x = x + (opts.w or 0) - w end
  end
  x, y = math.floor(x), math.floor(y)
  key('t' .. x .. ',' .. y .. ',' .. size .. (bold and 'b' or 'n') .. s)
  local pen = x
  for _, c in utf8.codes(s) do
    local g = glyph(f, c)
    local adv, xo, yo, gw, gh = string.unpack('bbbBB', g)
    if gw > 0 then
      local it = { x = pen + xo, y = y + f.base + yo, h = gh, bw = (gw + 7) // 8, bits = g, off = 5 }
      q(it)
      if bold then q({ x = it.x + 1, y = it.y, h = gh, bw = it.bw, bits = g, off = 5 }) end
    end
    pen = pen + adv + (bold and 1 or 0)
  end
  return pen - x
end

-- true when the sprite exists and was drawn (a d_ engraving may not be readable this frame)
-- true when the sprite can be drawn now (loads it), without drawing it
function L.ready(name) return sprite(name) ~= nil end

function L.try_sprite(name, x, y)
  local s = sprite(name)
  if not s then return false end
  x, y = math.floor(x), math.floor(y)
  key('s' .. name .. ',' .. x .. ',' .. y)
  q({ x = x, y = y, h = s.h, bw = s.bw, bits = s.bits, off = 0 })
  return true
end

function L.sprite(name, x, y)
  local s = sprite(name)
  if not s then return end
  x, y = math.floor(x), math.floor(y)
  key('s' .. name .. ',' .. x .. ',' .. y)
  q({ x = x, y = y, h = s.h, bw = s.bw, bits = s.bits, off = 0 })
end

function L.clear(x, y, w, h)
  key('c' .. x .. ',' .. y .. ',' .. w .. ',' .. h)
  q({ kind = 'clear', x = math.floor(x), y = math.floor(y), w = math.floor(w), h = math.floor(h) })
end

function L.hatch(x, y, w, h, step)
  if w <= 0 or h <= 0 then return end
  key('h' .. x .. ',' .. y .. ',' .. w .. ',' .. h .. ',' .. (step or 4))
  q({ kind = 'hatch', x = math.floor(x), y = math.floor(y), w = math.floor(w), h = math.floor(h), step = step or 4 })
end

------------------------------------------------------------------ composing
local function put(W, base, p, byte)
  if p < 0 then
    if p <= -8 then return end
    byte = (byte << -p) & 0xFF; p = 0
  end
  if p > SW - 8 then
    if p >= SW then return end
    byte = byte & ((0xFF << (p + 8 - SW)) & 0xFF)
  end
  local wi = p // 24
  local off = p - wi * 24
  local idx = base + wi + 1
  if off <= 16 then
    W[idx] = W[idx] | (byte << (16 - off))
  else
    local k = off - 16
    W[idx] = W[idx] | (byte >> k)
    local lo = byte & ((1 << k) - 1)
    if lo ~= 0 and W[idx + 1] then W[idx + 1] = W[idx + 1] | (lo << (24 - k)) end   -- nothing spills past the right edge
  end
end

local function clear_row(W, base, x0, x1)
  if x0 < 0 then x0 = 0 end
  if x1 > SW - 1 then x1 = SW - 1 end
  if x1 < x0 then return end
  for wi = x0 // 24, x1 // 24 do
    local lo = math.max(x0, wi * 24) - wi * 24
    local hi = math.min(x1, wi * 24 + 23) - wi * 24
    local mask = ((1 << (hi - lo + 1)) - 1) << (23 - hi)
    local idx = base + wi + 1
    W[idx] = W[idx] & (~mask & 0xFFFFFF)
  end
end

local function apply(it, W, y0)
  local ya = math.max(it.y, y0)
  local yb = math.min(it.y + it.h - 1, y0 + BAND - 1, SH - 1)
  if it.kind == 'clear' then
    for ry = ya, yb do clear_row(W, (ry - y0) * NW, it.x, it.x + it.w - 1) end
    return
  end
  if it.kind == 'hatch' then
    local st = it.step
    for ry = ya, yb do
      local base = (ry - y0) * NW
      local px = it.x + (st - (it.x + ry) % st) % st
      while px < it.x + it.w do
        if px >= 0 and px < SW then
          local wi = px // 24
          local idx = base + wi + 1
          W[idx] = W[idx] | (1 << (23 - (px - wi * 24)))
        end
        px = px + st
      end
    end
    return
  end
  local bw, bits, x = it.bw, it.bits, it.x
  local byte = string.byte
  for ry = ya, yb do
    local base = (ry - y0) * NW
    local o = it.off + (ry - it.y) * bw
    for i = 1, bw do
      local b = byte(bits, o + i)
      if b and b ~= 0 then put(W, base, x + (i - 1) * 8, b) end
    end
  end
end

local function le32(v) return string.pack('<I4', v) end
local HEADER = 'BM' .. le32(62 + SW * SH // 8) .. le32(0) .. le32(62) .. le32(40) .. le32(SW) .. le32(SH)
  .. string.pack('<I2I2', 1, 1) .. le32(0) .. le32(SW * SH // 8) .. le32(2835) .. le32(2835) .. le32(2) .. le32(0)
  .. string.char(255, 255, 255, 0, 0, 0, 0, 0)
local PACK = '>' .. string.rep('I3', NW)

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

function L.compose()
  local bands = {}
  for _, it in ipairs(Q) do
    if it.y + it.h > 0 and it.y < SH then
      local b0 = math.max(0, it.y) // BAND
      local b1 = math.min(SH - 1, it.y + it.h - 1) // BAND
      for b = b0, b1 do
        local t = bands[b]
        if not t then t = {}; bands[b] = t end
        t[#t + 1] = it
      end
    end
  end
  local rows = {}
  local W = {}
  L.reused = 0
  for b = 0, SH // BAND - 1 do
    local list = bands[b]
    local y0 = b * BAND
    if not list then
      for r = 1, BAND do rows[y0 + r] = BLANK end
    else
      local bk = band_key(list)
      local slot = cache[b]
      if not slot then slot = {}; cache[b] = slot end
      local c = (slot[1] and slot[1].key == bk and slot[1]) or (slot[2] and slot[2].key == bk and slot[2])
      if c then
        for r = 1, BAND do rows[y0 + r] = c.rows[r] end
        if c == slot[2] then slot[1], slot[2] = slot[2], slot[1] end
        L.reused = L.reused + 1
      else
        for i = 1, BAND * NW do W[i] = 0 end
        for _, it in ipairs(list) do apply(it, W, y0) end
        local br = {}
        for r = 0, BAND - 1 do
          local base = r * NW
          local blank = true
          for i = base + 1, base + NW do if W[i] ~= 0 then blank = false; break end end
          br[r + 1] = blank and BLANK or string.pack(PACK, table.unpack(W, base + 1, base + NW))
          rows[y0 + r + 1] = br[r + 1]
        end
        slot[2] = slot[1]; slot[1] = { key = bk, rows = br }   -- keep this and the one before
      end
    end
  end
  local out = { HEADER }
  for y = SH, 1, -1 do out[#out + 1] = rows[y] end
  return table.concat(out)
end

------------------------------------------------------------------ drawing
L.mode = 'image'            -- 'image', or 'native' when the device refused the image
L.last_ms = 0               -- time the last build took (shown on the device test screen)
L.builds = 0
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
    local bytes = L.compose()
    local ok, im = pcall(function() return ctx.image:decode(bytes) end)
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
        local x, y, size, _b, rest = s:match('^t(%-?%d+),(%-?%d+),(%d+)([bn])(.*)$')
        local n = tonumber(size)
        local f = ctx.fonts and (n >= 30 and ctx.fonts.large or n >= 24 and ctx.fonts.medium or ctx.fonts.small)
        pcall(function() gg:text(tonumber(x), tonumber(y), rest, { font = f }) end)
      end
    end
  end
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
