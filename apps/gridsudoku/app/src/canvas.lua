-- Screen art for the Letter Blocks look (shared with NYT Games). Shapes and big letters are recorded, rasterized into one
-- 480 x 792 1 bit BMP and drawn with a single image command. Native text goes on top. If the host
-- cannot decode the image, the same list is drawn as plain vector frames.
local G = require('glyphs')

local W, H = 480, 792
local C = {}
local ops, rows = {}, nil
local cache = { sig = nil, img = nil }

function C.begin() ops = {} end
function C.ops() return ops end

local function add(...) ops[#ops + 1] = { ... } end
-- framed rounded block with white face: border th
function C.box(x, y, w, h, r, th) add('box', x, y, w, h, r or 0, th or 1) end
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

------------------------------------------------------------------ raster

local function span(y, x0, x1, mode, step)
  if y < 0 or y >= H then return end
  if x0 < 0 then x0 = 0 end
  if x1 > W - 1 then x1 = W - 1 end
  if x1 < x0 then return end
  if mode == 2 and y % step ~= 0 then return end
  local row = rows[y]
  if not row then
    if mode == 0 then return end
    row = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
    rows[y] = row
  end
  for i = x0 // 32, x1 // 32 do
    local base = i * 32
    local a = x0 > base and x0 - base or 0
    local b = x1 < base + 31 and x1 - base or 31
    local m = (0xFFFFFFFF >> a) & (0xFFFFFFFF << (31 - b))
    if mode == 1 then row[i + 1] = row[i + 1] | m
    elseif mode == 0 then row[i + 1] = row[i + 1] & ~m
    else
      local dm = 0
      for bit = (-base) % step, 31, step do dm = dm | (1 << (31 - bit)) end
      row[i + 1] = row[i + 1] | (dm & m)
    end
  end
end

local function rrect(x, y, w, h, r, mode, step)
  if w <= 0 or h <= 0 then return end
  if r > w // 2 then r = w // 2 end
  if r > h // 2 then r = h // 2 end
  if r < 0 then r = 0 end
  for j = 0, h - 1 do
    local inset = 0
    local e = j < r and j or (h - 1 - j < r and h - 1 - j or nil)
    if e then
      local dy = r - e - 0.5
      inset = math.floor(r - math.sqrt(r * r - dy * dy) + 0.5)
    end
    span(y + j, x + inset, x + w - 1 - inset, mode, step)
  end
end

local function raster(o)
  local k = o[1]
  if k == 'box' then
    local x, y, w, h, r, th = o[2], o[3], o[4], o[5], o[6], o[7]
    rrect(x, y, w, h, r, 1)
    rrect(x + th, y + th, w - 2 * th, h - 2 * th, r - th, 0)
  elseif k == 'shadow' then rrect(o[2] + o[7], o[3] + o[7], o[4], o[5], o[6], 2, 2)
  elseif k == 'dots' then rrect(o[2], o[3], o[4], o[5], o[6], 2, o[7])
  elseif k == 'fill' then rrect(o[2], o[3], o[4], o[5], o[6], o[7])
  elseif k == 'line' then
    local x1, y1, x2, y2, th = o[2], o[3], o[4], o[5], o[6]
    local n = math.max(math.abs(x2 - x1), math.abs(y2 - y1), 1)
    for i = 0, n do
      local x = x1 + math.floor((x2 - x1) * i / n + 0.5)
      local y = y1 + math.floor((y2 - y1) * i / n + 0.5)
      for t = 0, th - 1 do span(y - th // 2 + t, x - th // 2, x - th // 2 + th - 1, 1) end
    end
  elseif k == 'word' then
    local f, x, y = G[o[2]], o[3], o[4]
    y = y - (f.lift or 0)
    for ch in o[5]:gmatch('.') do
      local gl = f.c[ch]
      if gl then
        local d, p, j = gl[2], 1, 0
        while p <= #d do
          local n = d:byte(p); p = p + 1
          for _ = 1, n do
            local s, len = d:byte(p, p + 1); p = p + 2
            span(y + j, x - 2 + s, x - 3 + s + len, 1)
          end
          j = j + 1
        end
        x = x + gl[1]
      else x = x + f.space end
    end
  end
end

local function bmp()
  rows = {}
  for _, o in ipairs(ops) do raster(o) end
  local out, blank = {}, string.rep('\0', W // 8)
  local fmt = '>' .. string.rep('I4', W // 32)
  for y = H - 1, 0, -1 do
    out[#out + 1] = rows[y] and string.pack(fmt, table.unpack(rows[y])) or blank
  end
  rows = nil
  local pix = table.concat(out)
  local off = 14 + 40 + 8
  return 'BM' .. string.pack('<I4I2I2I4', off + #pix, 0, 0, off)
    .. string.pack('<I4i4i4I2I2I4I4i4i4I4I4', 40, W, H, 1, 1, 0, #pix, 2835, 2835, 2, 0)
    .. '\255\255\255\0\0\0\0\0' .. pix
end

local function vectors(g, textfn)
  for _, o in ipairs(ops) do
    local k = o[1]
    if k == 'box' then
      for i = 0, o[7] - 1 do g:rect(o[2] + i, o[3] + i, o[4] - 2 * i, o[5] - 2 * i, { line_width = 1 }) end
    elseif k == 'dots' then
      for yy = o[3] + 5, o[3] + o[5] - 5, 6 do g:line(o[2] + 2, yy, o[2] + o[4] - 3, yy) end
    elseif k == 'fill' and o[7] == 1 then g:rect(o[2], o[3], o[4], o[5], { fill = true })
    elseif k == 'line' then g:line(o[2], o[3], o[4], o[5])
    elseif k == 'word' then textfn(o[3], o[4], o[5], o[2]) end
  end
end

-- draw the recorded art; textfn(x, y, str, set) stands in for big letters in the fallback
function C.paint(g, textfn)
  local parts = {}
  for i, o in ipairs(ops) do parts[i] = table.concat(o, ',') end
  local sig = table.concat(parts, ';')
  if sig ~= cache.sig then
    pcall(function() ctx.budget:extend() end)
    local ok, img = pcall(function() return ctx.image:decode(bmp()) end)
    local old = cache.img
    cache.img = (ok and img) or nil
    cache.sig = sig
    if old then pcall(function() old.release(old) end) end
  end
  if cache.img then g:image(cache.img, 0, 0) else vectors(g, textfn) end
end

return C
