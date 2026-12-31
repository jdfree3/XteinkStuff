-- Ships from stacked one bit layers. A picture is a table of 24 bit chunks (integers stay small on
-- the device). Layers live in data/art.txt as fixed length hex records and are read by seeking.
local IDX = require('artidx')
local SP = { read = 0, build = 0, decode = 0 }
local function now() return kit.now_ms() or 0 end

local function records(first, n)
  local r = ctx.package:open_text('art.txt', { max_line_bytes = 512 })
  if not r then error('art.txt would not open') end
  local out = {}
  r:seek(first * IDX.stride)
  for k = 1, n do out[k] = r:read_line() end
  pcall(function() r:close() end)
  if #out < n then error('art.txt ended early') end
  for k = 1, n do out[k] = out[k]:sub(1, IDX.stride - 1) end
  return table.concat(out)
end

-- parsed layers are kept only up to this many numbers: the reader's Lua heap is about 1 MB
local KEEP = 9000
local cache, order, held = {}, {}, 0
-- { x, y, w, h, m = masks or nil, b = bits }
function SP.get(name)
  local c = cache[name]
  if c ~= nil then return c end
  local e = IDX[name]
  if not e then cache[name] = false; return false end
  local t0 = now()
  local s = records(e[1], e[2])
  SP.read = SP.read + now() - t0
  t0 = now()
  local n, b, m = e[5] * e[6], {}, nil
  local sub, num = string.sub, tonumber
  if e[7] == 1 then
    m = {}
    local p = 1
    for k = 1, n do m[k] = num(sub(s, p, p + 5), 16); b[k] = num(sub(s, p + 6, p + 11), 16); p = p + 12 end
  else
    local p = 1
    for k = 1, n do b[k] = num(sub(s, p, p + 5), 16); p = p + 6 end
  end
  c = { x = e[3], y = e[4], w = e[5], h = e[6], m = m, b = b }
  cache[name] = c
  c.n = m and 2 * n or n
  order[#order + 1] = name
  held = held + c.n
  while held > KEEP and #order > 1 do
    local old = table.remove(order, 1)
    held = held - cache[old].n
    cache[old] = nil
  end
  SP.build = SP.build + now() - t0
  return c
end

local function stamp(cv, W, s)
  if not s then return end
  local m, b, k = s.m, s.b, 0
  for y = 0, s.h - 1 do
    local at = (s.y + y) * W + s.x
    for x = 1, s.w do
      k = k + 1
      local mk = m[k]
      if mk ~= 0 then cv[at + x] = (cv[at + x] & (0xFFFFFF ~ mk)) | b[k] end
    end
  end
end

local ORDER = { 2, 1, 4, 3, 5, 6 }
-- mods[i] = { model, mark }; model 0 is an empty slot
function SP.ship(size, mods)
  local base = SP.get(size .. '0')
  local cv = table.move(base.b, 1, #base.b, 1, {})
  local W = base.w
  for pass = 1, 2 do
    for _i, s in ipairs(ORDER) do
      local v, m = mods[s][1], mods[s][2]
      if v == 0 then m = 1 end
      local l = SP.get(size .. pass .. '_' .. s .. v .. m)
      if l then
        local t0 = now(); stamp(cv, W, l); SP.build = SP.build + now() - t0
      end
    end
  end
  return cv, W, base.h
end

local function le16(v) return string.pack('<I2', v) end
local function le32(v) return string.pack('<I4', v) end
-- chunks to a 1 bit BMP w pixels wide, then to a host picture
function SP.image(cv, W, h, w)
  local t0 = now()
  local rowlen = (w + 31) // 32 * 4
  local rows, buf, char = {}, {}, string.char
  local pad = string.rep('\0', math.max(0, rowlen - W * 3))
  for y = h - 1, 0, -1 do
    local at = y * W
    for x = 1, W do local v = cv[at + x]; buf[x] = char(v >> 16, (v >> 8) & 255, v & 255) end
    local row = table.concat(buf, '', 1, W) .. pad
    rows[#rows + 1] = #row > rowlen and row:sub(1, rowlen) or row
  end
  local pix = table.concat(rows)
  local bmp = 'BM' .. le32(62 + #pix) .. le32(0) .. le32(62) .. le32(40) .. le32(w) .. le32(h) .. le16(1) .. le16(1)
    .. le32(0) .. le32(#pix) .. le32(2835) .. le32(2835) .. le32(2) .. le32(0) .. char(0, 0, 0, 0, 255, 255, 255, 0) .. pix
  SP.build = SP.build + now() - t0
  t0 = now()
  local img = ctx.image:decode(bmp)
  SP.decode = SP.decode + now() - t0
  if type(img) ~= 'table' and type(img) ~= 'userdata' then error('the host would not take the picture') end
  return img
end
return SP
