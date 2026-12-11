-- Four tone pictures (black, two greys, white) built into 8 bit paletted BMPs on the device, and
-- the test pictures of the device test screen. At most 8 decoded images may be alive: the
-- paper layer, the hero portrait and the test pictures stay well under that.
local B = require('b64')
local AD = require('artdata')
do   -- boss portraits (four tone) live in their own generated module
  local BA = require('bossart')
  for k, v in pairs(BA) do AD[k] = v end
end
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
local QUAD = nil   -- byte of 4 two bit pixels -> 4 palette index bytes
local function quad()
  if QUAD then return QUAD end
  QUAD = {}
  for b = 0, 255 do
    QUAD[b] = string.char((b >> 6) & 3, (b >> 4) & 3, (b >> 2) & 3, b & 3)
  end
  return QUAD
end

function A.four_tone_bmp(name)
  local d = AD[name]
  local w, h = d[1], d[2]
  local raw = B.decode(d[3])
  local bpr = (w + 3) // 4
  local pad = string.rep('\0', (4 - w % 4) % 4)
  local Qd = quad()
  local rows = {}
  for y = h - 1, 0, -1 do
    local parts = {}
    for i = 1, bpr do parts[i] = Qd[raw:byte(y * bpr + i)] end
    rows[#rows + 1] = table.concat(parts):sub(1, w) .. pad
  end
  local pal = {}
  for i = 1, 4 do local t = TONES[i]; pal[i] = string.char(t, t, t, 0) end
  return bmp(w, h, 8, table.concat(pal), rows)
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
local cache, failed = {}, {}
local function decode(bytes)
  local ok, im = pcall(function() return ctx.image:decode(bytes) end)
  if ok and im then return im end
  return nil
end

-- name -> image, built once; nil when the device refused it
function A.get(name)
  if cache[name] then return cache[name] end
  if failed[name] then return nil end
  pcall(function() ctx.budget:extend() end)
  local bytes
  if name == 'ramp8' then bytes = A.ramp_bmp(8)
  elseif name == 'ramp4' then bytes = A.ramp_bmp(4)
  elseif name == 'ramp_jpg' then bytes = B.decode(AD.ramp_jpg)
  else bytes = A.four_tone_bmp(name) end
  local im = decode(bytes)
  bytes = nil
  pcall(function() require('layer').gc() end)
  if im then cache[name] = im else failed[name] = true end
  return im
end

function A.has(name) return AD[name] ~= nil end

function A.failed(name) return failed[name] end

-- release pictures no longer shown (call at the start of a frame, never mid frame)
local keep_set = {}
function A.keep(list)
  keep_set = {}
  for _, n in ipairs(list) do keep_set[n] = true end
  for n, im in pairs(cache) do
    if not keep_set[n] then pcall(function() im:release() end); cache[n] = nil end
  end
end

function A.draw(gg, name, x, y)
  local im = A.get(name)
  if im then gg:image(im, math.floor(x), math.floor(y)) return true end
  return false
end

return A
