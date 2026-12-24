-- Portraits from the artwork layers. The layers (portdata.lua) are put together in Lua, on a hatched
-- backdrop, into one small picture per look and size. The picture is handed to the host as an 8 bit
-- grey BMP (black, grey, white), or as a 1 bit BMP if the host will not take that, and drawn as one
-- image. If neither works, P.draw returns false and the caller draws the old vector portrait.

local DATA = require('portdata')

local P = { mode = 'bmp8', frame = 0, made = 0, lastms = 0 }
local ctx
local cache, order = {}, {}      -- key -> { img, frame }, and keys oldest first
local ALIVE_MAX = 7              -- the host holds at most 8 runtime images
local ORDER = { 'coat', 'face', 'eyes', 'mouth', 'beard', 'hair', 'prop' }
local VAL = { k = 1, g = 2, w = 3 }

function P.init(c) ctx = c end
function P.sizes_ok(size) return DATA[size] ~= nil end

function P.begin() P.frame = P.frame + 1 end

-- release pictures that this frame did not draw. Safe: they were drawn in earlier frames only.
local function drop(key)
  local e = cache[key]
  if not e then return end
  pcall(function() e.img:release() end)
  cache[key] = nil
  for i, k in ipairs(order) do if k == key then table.remove(order, i); break end end
end
function P.sweep()
  local stale = {}
  for _i, key in ipairs(order) do if cache[key].frame ~= P.frame then stale[#stale + 1] = key end end
  for _i, key in ipairs(stale) do drop(key) end
end
local function room()
  if #order < ALIVE_MAX then return true end
  for _i, key in ipairs(order) do
    if cache[key].frame ~= P.frame then drop(key); return true end
  end
  return false
end

-- the layers a look uses, back to front
local function layer_names(look)
  local n = {}
  n[#n + 1] = 'coat_' .. look.coat
  n[#n + 1] = 'face_' .. look.face
  n[#n + 1] = 'eyes_' .. look.eyes
  n[#n + 1] = 'mouth_' .. look.mouth
  if look.beard and look.beard > 1 then n[#n + 1] = 'beard_' .. look.beard end
  n[#n + 1] = 'hair_' .. look.hair
  if look.prop and look.prop > 1 then n[#n + 1] = 'prop_' .. look.prop end
  return n
end

-- character -> its index in the packing alphabet
local DEC = {}
for i = 1, #DATA.alpha do DEC[DATA.alpha:byte(i)] = i - 1 end

-- runs are copied from ready made strips, which costs far fewer Lua steps than a loop over pixels
local STRIP = { {}, {}, {} }
for v = 1, 3 do for i = 1, 160 do STRIP[v][i] = v end end

-- paint run length text into cv (values 1 black, 2 grey, 3 white; 0 leaves what is there)
local function paint(cv, rle)
  local pos, i, L = 1, 1, #rle
  while i <= L do
    local d = DEC[rle:byte(i)]
    local v, n
    if d < 88 then v = d // 22; n = d % 22 + 1; i = i + 1
    else
      v = DEC[rle:byte(i + 1)]
      n = DEC[rle:byte(i + 2)] * 8100 + DEC[rle:byte(i + 3)] * 90 + DEC[rle:byte(i + 4)]
      i = i + 5
    end
    if v > 0 then
      local q, left = pos, n
      while left > 0 do
        local k = left < 160 and left or 160
        table.move(STRIP[v], 1, k, q, cv)
        q = q + k; left = left - k
      end
    end
    pos = pos + n
  end
end

-- paint the look into a table of size*size values: 1 black, 2 grey, 3 white. The backdrop is a
-- diagonal hatch, a black pixel wherever (x + y) is a multiple of step; step 0 is plain white.
local function compose(look, size, step)
  local set = DATA[size]
  local cv, line = {}, {}
  for i = 0, 2 * size do line[i + 1] = (step > 0 and i > 0 and i % step == 0) and 1 or 3 end
  for y = 0, size - 1 do table.move(line, y + 1, y + size, y * size + 1, cv) end
  for _i, name in ipairs(layer_names(look)) do
    if set[name] then paint(cv, set[name]) end
  end
  return cv
end

local function le16(v) return string.pack('<I2', v) end
local function le32(v) return string.pack('<I4', v) end

local function bmp8(cv, w, h, step)
  local rowlen = (w + 3) // 4 * 4
  local rows = {}
  local pad = string.rep('\0', rowlen - w)
  for y = h - 1, 0, -1 do        -- BMP rows run bottom to top; the values are the palette numbers
    rows[#rows + 1] = string.char(table.unpack(cv, y * w + 1, y * w + w)) .. pad
  end
  local pal = { string.char(0, 0, 0, 0), string.char(0, 0, 0, 0), string.char(124, 124, 124, 0), string.char(255, 255, 255, 0) }
  local palette = table.concat(pal) .. string.rep('\0', 4 * 252)
  local pix = table.concat(rows)
  local off = 14 + 40 + #palette
  return 'BM' .. le32(off + #pix) .. le16(0) .. le16(0) .. le32(off)
    .. le32(40) .. le32(w) .. le32(h) .. le16(1) .. le16(8) .. le32(0) .. le32(#pix)
    .. le32(2835) .. le32(2835) .. le32(0) .. le32(0) .. palette .. pix
end

-- 1 bit fallback: grey becomes a diagonal hatch, white stays white
local function bmp1(cv, w, h, step)
  local rowlen = (w + 31) // 32 * 4
  local rows = {}
  for y = h - 1, 0, -1 do
    local base = y * w
    local bytes = {}
    local acc, nb, bi = 0, 0, 0
    for x = 0, w - 1 do
      local v = cv[base + x + 1]
      local white
      if v == 1 then white = false
      elseif v == 2 then white = (x + y) % 3 ~= 0
      else white = true end
      acc = acc * 2 + (white and 1 or 0)
      nb = nb + 1
      if nb == 8 then bi = bi + 1; bytes[bi] = acc; acc = 0; nb = 0 end
    end
    if nb > 0 then bi = bi + 1; bytes[bi] = acc << (8 - nb) end
    local s = string.char(table.unpack(bytes, 1, bi))
    rows[#rows + 1] = s .. string.rep('\0', rowlen - #s)
  end
  local palette = string.char(0, 0, 0, 0, 255, 255, 255, 0)
  local pix = table.concat(rows)
  local off = 14 + 40 + #palette
  return 'BM' .. le32(off + #pix) .. le16(0) .. le16(0) .. le32(off)
    .. le32(40) .. le32(w) .. le32(h) .. le16(1) .. le16(1) .. le32(0) .. le32(#pix)
    .. le32(2835) .. le32(2835) .. le32(2) .. le32(0) .. palette .. pix
end

local function decode(bytes)
  local ok, img = pcall(function() return ctx.image:decode(bytes) end)
  if ok and img then return img end
  return nil
end

local function make(cv, w, h, step)
  pcall(function() ctx.budget:extend() end)
  local img
  if P.mode == 'bmp8' then
    img = decode(bmp8(cv, w, h, step))
    if not img then P.mode = 'bmp1' end
  end
  if not img and P.mode == 'bmp1' then
    img = decode(bmp1(cv, w, h, step))
    if not img then P.mode = 'none' end
  end
  if img then P.ok = P.mode end
  return img
end

local function key_of(look, size, plain)
  return table.concat({ size, look.face, look.hair, look.beard or 1, look.coat, look.prop or 1, look.eyes, look.mouth, plain and 'p' or 'h' }, ':')
end

-- fetch or build a picture and draw it; build() returns cv, w, h, step
local function show(gg, x, y, key, build)
  if P.mode == 'none' or not ctx or not ctx.image then return false end
  local e = cache[key]
  if not e then
    if not room() then return false end
    local ok, img = pcall(function() return make(build()) end)
    if not ok or not img then return false end
    e = { img = img }
    cache[key] = e
    order[#order + 1] = key
    P.made = P.made + 1
  end
  e.frame = P.frame
  return (pcall(function() gg:image(e.img, x, y) end))
end

-- draw the portrait with its top left at x, y. False if it could not be drawn this way.
-- plain: a white backdrop instead of the hatch (the ID card)
function P.draw(gg, x, y, size, look, plain)
  if not DATA[size] then return false end
  return show(gg, x, y, key_of(look, size, plain), function()
    local step = plain and 0 or (size >= 100 and 4 or 5)
    return compose(look, size, step), size, size, step
  end)
end

function P.label()
  if P.mode == 'none' then return 'Portraits: drawn, host would not show pictures'
  elseif P.ok == 'bmp8' then return 'Portraits: artwork, 3 tone'
  elseif P.ok == 'bmp1' then return 'Portraits: artwork, 1 bit fallback'
  else return 'Portraits: artwork, not shown yet' end
end

-- for the tests: forget every picture and start in the first mode again
function P._reset()
  for key in pairs(cache) do pcall(function() cache[key].img:release() end) end
  cache, order = {}, {}
  P.mode, P.ok, P.frame = 'bmp8', nil, 0
end
P._compose, P._paint = compose, paint
P._bmp8, P._bmp1 = bmp8, bmp1
return P
