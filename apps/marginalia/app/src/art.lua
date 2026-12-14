-- Four tone pictures (black, two greys, white) built into 8 bit paletted BMPs on the device.
-- The pixels live in the package data section (data/art1.txt and art2.txt, packed by tools/pack_art.py) and are
-- read with ctx.package when a picture is first needed. At most 8 decoded images may be alive, so
-- lane sprites are composited into strips (one image for all the foes, one per run of allies).
local B = require('b64')
local AD = require('artdata')
local IDX = require('artindex')
local A = {}

local function le32(v) return string.pack('<I4', v) end
local function bmp(w, h, bpp, palette, rows_bottom_up)
  local pix = table.concat(rows_bottom_up)
  local npal = #palette // 4
  local off = 14 + 40 + #palette
  return 'BM' .. le32(off + #pix) .. le32(0) .. le32(off) .. le32(40) .. le32(w) .. le32(h)
    .. string.pack('<I2I2', 1, bpp) .. le32(0) .. le32(#pix) .. le32(2835) .. le32(2835) .. le32(npal) .. le32(0)
    .. palette .. pix
end
A.bmp = bmp

local TONES = { 0, 85, 170, 255 }
local PAL = nil
local function palette()
  if PAL then return PAL end
  local p = {}
  for i = 1, 4 do local t = TONES[i]; p[i] = string.char(t, t, t, 0) end
  PAL = table.concat(p)
  return PAL
end
local QUAD = nil   -- byte of 4 two bit pixels -> 4 palette index bytes
local function quad()
  if QUAD then return QUAD end
  QUAD = {}
  for b = 0, 255 do
    QUAD[b] = string.char((b >> 6) & 3, (b >> 4) & 3, (b >> 2) & 3, b & 3)
  end
  return QUAD
end

------------------------------------------------------------------ reading the data section
local function now() local ok, t = pcall(function() return ctx.clock:millis() end); return ok and tonumber(t) or 0 end

A.status = 'not tried'     -- shown on the device test screen
A.seek = nil               -- true when seeking to a record works, false when the game reads from the top
A.last_ms = 0              -- time the last picture read took

local function marker(n)
  local M = IDX._mark
  local a, b, c = n // 400, n // 20 % 20, n % 20
  return M:sub(a + 1, a + 1) .. M:sub(b + 1, b + 1) .. M:sub(c + 1, c + 1)
end

-- One reader stays open and is reused for every picture (seek to the record). Opening a reader per
-- picture ran out on the device in 0.2.0 (art vanished after a while, Dec 13 2026). A failed read is
-- retried once with a fresh reader and never turns the art off for good: A.ok() stays true until
-- 12 reads in a row have failed.
A.fails, A.streak, A.err = 0, 0, nil
-- one reader per art file (each file stays under 1 MiB: a 1.06 MB art.txt showed no pictures at all
-- on the device in 0.4.0, Dec 14 2026)
local readers = {}

local function open_art(f)
  local P = ctx and ctx.package
  if not P then return nil, 'no ctx.package' end
  local ok, r = pcall(function() return P:open_text(IDX._files[f], { max_line_bytes = 512 }) end)
  if ok and r ~= nil and type(r) ~= 'string' then return r end
  return nil, 'open ' .. tostring(IDX._files[f]) .. ' failed: ' .. tostring(r)
end

local function close(r) pcall(function() r:close() end) end
function A.close() for f, r in pairs(readers) do close(r); readers[f] = nil end end

-- n lines that must carry the markers of records first .. first + n - 1
local function read_records(r, first, n)
  local parts = {}
  for i = 0, n - 1 do
    local ok, l = pcall(function() return r:read_line() end)
    if not ok or type(l) ~= 'string' or l:sub(2, 4) ~= marker(first + i) then return nil end
    parts[i + 1] = l
  end
  return table.concat(parts)
end

local function try_read(d)
  local f = d[6] or 1
  if not readers[f] then
    local r, why = open_art(f)
    if not r then return nil, why end
    readers[f] = r
  end
  local r = readers[f]
  if A.seek ~= false then
    if pcall(function() r:seek(d[3] * IDX._stride) end) then
      local s = read_records(r, d[3], d[4])
      if s then A.seek = true; return s end
    end
    if A.seek == nil then A.seek = false end
  end
  if A.seek == false then
    -- no seeking: read from the top with a fresh reader (slow for late pictures, but it works)
    A.close()
    local r2, why = open_art(f)
    if not r2 then return nil, why end
    for _ = 1, d[3] do
      local ok, l = pcall(function() return r2:read_line() end)
      if not ok or l == nil then break end
    end
    local s = read_records(r2, d[3], d[4])
    close(r2)
    return s, s == nil and 'bad records' or nil
  end
  return nil, 'bad records'
end

-- per frame limits (0.3.2): a frame reads at most READS pictures from the data file and builds at
-- most BUILDS new decoded pictures; the rest wait for the next frame, which U.draw asks for
A.READS, A.BUILDS = 6, 2
A.frame = { reads = 0, builds = 0, deferred = false, read_ms = 0, build_ms = 0 }
function A.new_frame() A.frame = { reads = 0, builds = 0, deferred = false, read_ms = 0, build_ms = 0 } end
local function may_read()
  if A.frame.reads >= A.READS then A.frame.deferred = true return false end
  A.frame.reads = A.frame.reads + 1
  return true
end

local raw_cache, raw_order = {}, {}   -- small pictures (lane sprites, card pictures) stay decoded
local RAW_KEEP = 12
local failed = {}

-- name -> w, h, raw (2 bits a pixel, rows padded to whole bytes); nil when it cannot be read
function A.raw(name)
  local d = IDX[name]
  if not d then return nil end
  local c = raw_cache[name]
  if c then return d[1], d[2], c end
  if A.status == 'no ctx.package' then return nil end
  if A.status == 'ok' and not may_read() then return nil end
  local t0 = now()
  local s, why = try_read(d)
  if not s then
    A.close()                                   -- a fresh reader, then once more
    s, why = try_read(d)
  end
  if not s then
    A.fails = A.fails + 1
    A.streak = A.streak + 1
    A.err = name .. ': ' .. tostring(why)
    if why == 'no ctx.package' then A.status = why
    elseif A.streak >= 12 then A.status = 'failing' end
    return nil
  end
  if A.streak > 0 then failed = {} end           -- pictures that failed before may build now
  A.streak = 0
  local raw = B.decode(s)
  s = nil
  A.status = 'ok'
  A.last_ms = now() - t0
  A.frame.read_ms = A.frame.read_ms + A.last_ms
  if d[1] * d[2] <= 9216 then
    raw_cache[name] = raw
    raw_order[#raw_order + 1] = name
    if #raw_order > RAW_KEEP then raw_cache[table.remove(raw_order, 1)] = nil end
  end
  return d[1], d[2], raw
end

-- a 1 bit copy (d_ names): w, h, bits (rows MSB left, 1 = black), for the paper layer; nil when it
-- cannot be read now
function A.bits1(name)
  local d = IDX[name]
  if not d or d[5] ~= 1 or not A.ok() or A.failed(name) then return nil end
  if not may_read() then return nil end
  local t0 = now()
  local s = try_read(d)
  if not s then A.close(); s = try_read(d) end
  A.frame.read_ms = A.frame.read_ms + now() - t0
  if not s then failed[name] = now(); return nil end
  local bits = B.decode(s)
  local bw = (d[1] + 7) // 8
  return d[1], d[2], bits:sub(1, bw * d[2])
end

-- true when the picture data can be read (tried once with the hero portrait)
local probe = 0
function A.ok()
  if A.status == 'not tried' then A.raw('escargot_head72') end
  if A.status == 'failing' then
    -- now and then, try a fresh reader again
    probe = probe + 1
    if probe % 40 == 0 then
      A.close()
      if try_read(IDX.escargot_head72) then A.status = 'ok'; A.streak = 0; failed = {} end
    end
  end
  return A.status == 'ok'
end

-- d_ names (1 bit copies) live in data/sprites.txt with the paper layer sprites since 0.4.3
local SPR = require('spriteindex')
function A.has(name) return IDX[name] ~= nil or (name:sub(1, 2) == 'd_' and SPR[name] ~= nil) end
function A.size(name) local d = IDX[name]; if d then return d[1], d[2] end end

------------------------------------------------------------------ building BMPs
-- the rows of a picture as palette index strings, top first
local function rows8(w, h, raw)
  local bpr = (w + 3) // 4
  local Qd = quad()
  local out = {}
  for y = 0, h - 1 do
    local parts = {}
    for i = 1, bpr do parts[i] = Qd[raw:byte(y * bpr + i)] end
    out[y + 1] = table.concat(parts):sub(1, w)
  end
  return out
end

function A.four_tone_bmp(name)
  local w, h, raw = A.raw(name)
  if not raw then return nil end
  local R = rows8(w, h, raw)
  local pad = string.rep('\0', (4 - w % 4) % 4)
  local rows = {}
  for y = h, 1, -1 do rows[#rows + 1] = R[y] .. pad end
  return bmp(w, h, 8, palette(), rows)
end

-- several pictures on one white strip w x h. An item is { src, x, y [, r0, h] [, over] }: src is a
-- picture name, or '1:' .. a 1 bit sprite of the paper layer; r0 and h crop it to rows r0 .. r0 + h - 1;
-- over is a list of { src, dx, dy } laid on top of it (a card frame with its vignette).
local WHITE = {}
local function white(n)
  local s = WHITE[n]
  if not s then s = string.rep('\3', n); WHITE[n] = s end
  return s
end
local BIT8 = nil
local function bit8()
  if BIT8 then return BIT8 end
  BIT8 = {}
  for b = 0, 255 do
    local t = {}
    for i = 7, 0, -1 do t[#t + 1] = ((b >> i) & 1) == 1 and '\0' or '\3' end
    BIT8[b] = table.concat(t)
  end
  return BIT8
end
-- any source -> w, h, rows (palette index strings, top first); nil if it cannot be read
local function src_rows(src, r0, hh)
  if src:sub(1, 2) == '1:' then
    local ok, w, h, bw, bits = pcall(function() return require('layer').bits(src:sub(3)) end)
    if not ok then return nil end
    r0 = r0 or 0; hh = math.min(hh or h, h - r0)
    local T = bit8()
    local out = {}
    for y = r0, r0 + hh - 1 do
      local parts = {}
      for i = 1, bw do parts[i] = T[bits:byte(y * bw + i)] end
      out[#out + 1] = table.concat(parts):sub(1, w)
    end
    return w, hh, out
  end
  local w, h, raw = A.raw(src)
  if not raw then return nil end
  local R = rows8(w, h, raw)
  if r0 or hh then
    r0 = r0 or 0; hh = math.min(hh or h, h - r0)
    local out = {}
    for y = r0 + 1, r0 + hh do out[#out + 1] = R[y] end
    return w, hh, out
  end
  return w, h, R
end

local STRIPS = {}
local function key_of(v)
  if type(v) ~= 'table' then return tostring(v) end
  local t = {}
  for i, x in ipairs(v) do t[i] = key_of(x) end
  return '(' .. table.concat(t, ',') .. ')'
end
function A.strip_name(w, h, items)
  local name = 'S|' .. w .. '|' .. h .. '|' .. key_of(items)
  STRIPS[name] = { w = w, h = h, items = items }
  return name
end

local function strip_bmp(name)
  local sp = STRIPS[name]
  if not sp then return nil end
  local w, h = sp.w, sp.h
  local items = {}
  for _, it in ipairs(sp.items) do
    local iw, ih, R = src_rows(it[1], it[4], it[5])
    if not R then return nil end
    for _, o in ipairs(it[6] or {}) do
      local ow, oh, OR = src_rows(o[1])
      if not OR then return nil end
      for y = 1, oh do
        local ry = o[3] + y
        local row = R[ry]
        if row and o[2] >= 0 and o[2] + ow <= iw then
          R[ry] = row:sub(1, o[2]) .. OR[y] .. row:sub(o[2] + ow + 1)
        end
      end
    end
    items[#items + 1] = { x = it[2], y = it[3], w = iw, h = ih, rows = R }
  end
  table.sort(items, function(a, b) return a.x < b.x end)
  local pad = string.rep('\0', (4 - w % 4) % 4)
  local rows = {}
  for y = h - 1, 0, -1 do
    local parts, x = {}, 0
    for _, it in ipairs(items) do
      local ry = y - it.y
      if ry >= 0 and ry < it.h and it.x >= x then
        if it.x > x then parts[#parts + 1] = white(it.x - x) end
        local row = it.rows[ry + 1]
        local cut = math.min(it.w, w - it.x)
        parts[#parts + 1] = cut < it.w and row:sub(1, cut) or row
        x = it.x + cut
      end
    end
    if x < w then parts[#parts + 1] = white(w - x) end
    rows[#rows + 1] = table.concat(parts) .. pad
  end
  return bmp(w, h, 8, palette(), rows)
end

-- a 16 step grey ramp, 448 x 40, as an 8 bit or a 4 bit BMP
function A.ramp_bmp(bpp)
  local w, h = 448, 40
  local pal = {}
  for i = 0, 15 do local t = i * 17; pal[#pal + 1] = string.char(t, t, t, 0) end
  local row
  if bpp == 8 then
    local p = {}
    for i = 0, 15 do p[#p + 1] = string.rep(string.char(i), 28) end
    row = table.concat(p)
  else
    local p = {}
    for i = 0, 15 do p[#p + 1] = string.rep(string.char(i * 16 + i), 14) end
    row = table.concat(p)
  end
  local rows = {}
  for _ = 1, h do rows[#rows + 1] = row end
  return bmp(w, h, bpp, table.concat(pal), rows)
end

------------------------------------------------------------------ the decoded image cache
local cache = {}
local function decode(bytes)
  local ok, im = pcall(function() return ctx.image:decode(bytes) end)
  if ok and im then return im end
  return nil
end

-- name -> image, built once; nil when the device refused it or the data could not be read
function A.get(name)
  if cache[name] then return cache[name] end
  if A.failed(name) then return nil end
  if A.frame.builds >= A.BUILDS then A.frame.deferred = true return nil end
  A.frame.builds = A.frame.builds + 1
  local t0 = now()
  pcall(function() ctx.budget:extend() end)
  local bytes
  if name == 'ramp8' then bytes = A.ramp_bmp(8)
  elseif name == 'ramp4' then bytes = A.ramp_bmp(4)
  elseif name == 'ramp_jpg' then bytes = B.decode(AD.ramp_jpg)
  elseif name:sub(1, 2) == 'S|' then bytes = strip_bmp(name)
  else bytes = A.four_tone_bmp(name) end
  if not bytes and A.frame.deferred then return nil end      -- waiting for its reads: next frame
  local im = bytes and decode(bytes)
  bytes = nil
  A.frame.build_ms = A.frame.build_ms + now() - t0
  if im then cache[name] = im else failed[name] = now() end
  return im
end

-- a picture that failed is left to its 1 bit fallback for a few seconds, then tried again
function A.failed(name)
  local t = failed[name]
  if not t then return false end
  if now() - t < 5000 then return true end
  failed[name] = nil
  return false
end

-- release pictures no longer shown (call at the start of a frame, never mid frame)
local keep_set = {}
function A.keep(list)
  keep_set = {}
  for _, n in ipairs(list) do keep_set[n] = true end
  for n, im in pairs(cache) do
    if not keep_set[n] then pcall(function() im:release() end); cache[n] = nil end
  end
  for n in pairs(STRIPS) do if not keep_set[n] then STRIPS[n] = nil end end
end

function A.alive()
  local n = 0
  for _ in pairs(cache) do n = n + 1 end
  return n
end

function A.draw(gg, name, x, y)
  local im = A.get(name)
  if im then gg:image(im, math.floor(x), math.floor(y)) return true end
  return false
end

return A
