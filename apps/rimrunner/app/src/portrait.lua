-- Portraits. The parts are 3D models inked in black and white with angled hatching (art3d/people.py) and cut into layers, each
-- hair, beard, eye, mouth and extra fitted to each of the six faces (data/porNN.txt, portidx.lua). They
-- are stacked in Lua on a hatched backdrop into one small picture per look and size, handed to the host
-- as an 8 bit grey BMP (black, grey, white), or as a 1 bit BMP if the host will not take that. A mirrored
-- picture faces the other way. If nothing works, P.draw returns false and the caller draws the old
-- vector portrait.

local DATA = require('portidx')
local SP = require('sprites')

local P = { mode = 'bmp8', frame = 0, made = 0, fails = 0 }
local ctx
local cache, order = {}, {}      -- key -> { img, frame }, and keys oldest first
local ALIVE_MAX = 7              -- the host holds at most 8 runtime images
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

-- the layers a look uses, back to front (art3d/ptstack.py does the same)
local UNDER = { [2] = 15, [3] = 1, [6] = 15, [11] = 4, [13] = 15, [16] = 7 }      -- tall hair is worn flatter under a hat
local OVER = { [4] = true, [7] = true, [8] = true, [9] = true, [10] = true, [12] = true, [13] = true }
local SHORT = { [1] = true, [2] = true, [3] = true, [7] = true, [9] = true, [13] = true, [15] = true, [16] = true }
local function layer_names(look)
  local hair, beard, prop = look.hair or 1, look.beard or 1, look.prop or 1
  local n = { 'coat_' .. look.coat }
  local function add(s) n[#n + 1] = s end
  if prop >= 7 and prop <= 9 then hair = UNDER[hair] or hair end
  if prop == 5 or prop == 14 then add('prop_' .. prop); prop = 1 end      -- the bandolier and the scarf lie on the coat
  add('face')
  if hair > 1 then add('sh_hair_' .. hair) end       -- shadows first, so they never cover a part
  if beard > 1 then add('sh_beard_' .. beard) end
  if prop > 1 then add('sh_prop_' .. prop) end
  add('eyes_' .. look.eyes)
  if prop == 15 then add('prop_15') end              -- a beard grows over the scar
  if prop ~= 3 then add('mouth_' .. look.mouth) end  -- the bandana hides the mouth
  if beard > 1 then add('beard_' .. beard) end
  if prop == 15 then prop = 1 end
  local over = OVER[prop] or SHORT[hair]             -- straps go under long hair and over short hair
  if prop > 1 and not over then add('prop_' .. prop) end
  if hair > 1 then add('hair_' .. hair) end
  if prop > 1 and over then add('prop_' .. prop) end
  return n
end

local WHERE = {}
for i, n in ipairs(DATA.names) do WHERE[n] = i end
for i, n in ipairs(DATA.coats) do WHERE[n] = -i end

-- the run length text of a layer, or nil when it is empty (a part that throws no shadow, say)
local function layer(size, face, name)
  local w = WHERE[name]
  if not w then return nil end
  local e = DATA[size][w > 0 and face or 0]
  if w < 0 then w = -w end
  local rec = e[1] - 48 * (w - 1)
  for _i, c in ipairs({ e[2]:byte(1, w - 1) }) do rec = rec + c end
  local n = e[2]:byte(w) - 48
  if n > 0 then return SP.text('por', rec, n) end
end

-- character -> its index in the packing alphabet
local DEC = {}
for i = 1, #DATA.alpha do DEC[DATA.alpha:byte(i)] = i - 1 end

-- runs are copied from ready made strips, which costs far fewer Lua steps than a loop over pixels
local STRIP = { {}, {}, {} }
for v = 1, 3 do for i = 1, 160 do STRIP[v][i] = v end end
local GAP, LEN, NUM = {}, {}, {}
for b, d in pairs(DEC) do
  if d < 88 then GAP[b] = d // 8; LEN[b] = d % 8 + 1; NUM[b] = d end
end
local function long(s, at) return DEC[s:byte(at + 1)] * 6400 + DEC[s:byte(at + 2)] * 80 + DEC[s:byte(at + 3)] end

-- paint a layer into cv: 1 black, 3 white, what it does not cover stays. The text (art3d/ptpack.py) has two
-- halves with a ~ between them: the shape, filled white, then only the black runs, given as gap and length.
local function paint(cv, s)
  local move, gap, len, num = table.move, GAP, LEN, NUM
  local white, black = STRIP[3], STRIP[1]
  local pos, i, fill = 1, 1, false
  while true do
    local b = s:byte(i)
    if b == 126 then break end
    local n = num[b]
    if n then i = i + 1 else n = long(s, i); i = i + 4 end
    if fill then
      local q, left = pos, n
      while left > 0 do
        local k = left < 160 and left or 160
        move(white, 1, k, q, cv)
        q = q + k; left = left - k
      end
    end
    fill = not fill
    pos = pos + n
  end
  pos, i = 1, i + 1
  local L = #s
  while i <= L do
    local bs = { s:byte(i, i + 63) }        -- 64 at a time: fewer calls
    local k, m = 1, #bs
    while k <= m do
      local b = bs[k]
      local n = len[b]
      if n then
        pos = pos + gap[b]
        if n == 1 then cv[pos] = 1 else move(black, 1, n, pos, cv) end
        pos = pos + n
        k = k + 1
      elseif not DEC[b] then return         -- the spaces that fill the last record
      else
        pos = pos + long(s, i + k - 1)
        k = k + 4
      end
    end
    i = i + k - 1
  end
end

-- paint the look into a table of size*size values: 1 black, 2 grey, 3 white. The backdrop is a
-- diagonal hatch, a black pixel wherever (x + y) is a multiple of step; step 0 is plain white.
local function compose(look, size, step)
  local cv, line = {}, {}
  for i = 0, 2 * size do line[i + 1] = (step > 0 and i > 0 and i % step == 0) and 1 or 3 end
  for y = 0, size - 1 do table.move(line, y + 1, y + size, y * size + 1, cv) end
  for _i, name in ipairs(layer_names(look)) do
    local t = layer(size, look.face, name)
    if t then paint(cv, t) end
  end
  return cv
end

local function le16(v) return string.pack('<I2', v) end
local function le32(v) return string.pack('<I4', v) end

local function bmp8(cv, w, h, step, flip)
  local rowlen = (w + 3) // 4 * 4
  local rows = {}
  local pad = string.rep('\0', rowlen - w)
  for y = h - 1, 0, -1 do        -- BMP rows run bottom to top; the values are the palette numbers
    local s = string.char(table.unpack(cv, y * w + 1, y * w + w))
    rows[#rows + 1] = (flip and s:reverse() or s) .. pad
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
local function bmp1(cv, w, h, step, flip)
  local rowlen = (w + 31) // 32 * 4
  local rows = {}
  for y = h - 1, 0, -1 do
    local base = y * w
    local bytes = {}
    local acc, nb, bi = 0, 0, 0
    for x = 0, w - 1 do
      local v = cv[base + (flip and w - x or x + 1)]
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

local function make(cv, w, h, step, flip)
  pcall(function() ctx.budget:extend() end)
  local img
  if P.mode == 'bmp8' then
    img = decode(bmp8(cv, w, h, step, flip))
    if not img then P.mode = 'bmp1' end
  end
  if not img and P.mode == 'bmp1' then
    img = decode(bmp1(cv, w, h, step, flip))
    if not img then P.mode = 'none' end
  end
  if img then P.ok = P.mode end
  return img
end

local function key_of(look, size, plain, flip)
  return table.concat({ size, look.face, look.hair, look.beard or 1, look.coat, look.prop or 1, look.eyes, look.mouth, (plain and 'p' or 'h') .. (flip and 'm' or '') }, ':')
end

-- fetch or build a picture and draw it; build() returns cv, w, h, step, flip
local function show(gg, x, y, key, build)
  if P.off or P.mode == 'none' or not ctx or not ctx.image then return false end
  local e = cache[key]
  if not e then
    if not room() then return false end
    local ok, img = pcall(function() return make(build()) end)
    SP.close()
    if not ok or not img then
      -- one failure may be a full heap: use the vector portrait and try again next time
      P.fails = P.fails + 1
      SP.why = SP.why or ('portrait: ' .. tostring(img):gsub('^.-:%d+: ', ''))
      if P.fails >= 3 then P.off = true end
      return false
    end
    P.fails = 0
    e = { img = img }
    cache[key] = e
    order[#order + 1] = key
    P.made = P.made + 1
  end
  e.frame = P.frame
  return (pcall(function() gg:image(e.img, x, y) end))
end

-- draw the portrait with its top left at x, y. False if it could not be drawn this way.
-- plain: a white backdrop instead of the hatch (the ID card); flip: facing left instead of right
function P.draw(gg, x, y, size, look, plain, flip)
  if not DATA[size] then return false end
  return show(gg, x, y, key_of(look, size, plain, flip), function()
    local step = plain and 0 or 6
    return compose(look, size, step), size, size, step, flip
  end)
end

function P.label()
  if P.mode == 'none' then return 'Portraits: drawn, host would not show pictures'
  elseif P.ok == 'bmp8' then return 'Portraits: models'
  elseif P.ok == 'bmp1' then return 'Portraits: models, 1 bit fallback'
  else return 'Portraits: models, not shown yet' end
end

-- for the tests: forget every picture and start in the first mode again
function P._reset()
  for key in pairs(cache) do pcall(function() cache[key].img:release() end) end
  cache, order = {}, {}
  P.mode, P.ok, P.frame, P.off, P.fails = 'bmp8', nil, 0, false, 0
end
P._compose, P._paint = compose, paint
P._bmp8, P._bmp1 = bmp8, bmp1
return P
