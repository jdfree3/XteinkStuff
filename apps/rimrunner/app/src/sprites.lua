-- Rendered art. Ships are stacked from one bit layers (hull, then modules), places are whole scenes,
-- and the player's ship is stamped onto them. Everything is in data/artNN.txt as hex records, drawn straight into the picture being built: nothing is kept but the finished pictures,
-- because the game already fills most of the Lua heap. If the host will not play along, art.lua
-- draws its old vector art, SP.why holds the reason and the title screen shows it.
local IDX = require('artidx')
local SP = { off = false, made = 0, fails = 0 }
SP.ext = IDX.ext
local function entry(name)
  local a, b, c, d, e, f, g = IDX.idx:match(';' .. name .. '=(%d+),(%d+),(%d+),(%d+),(%d+),(%d+),(%d+);')
  if a then return { tonumber(a), tonumber(b), tonumber(c), tonumber(d), tonumber(e), tonumber(f), tonumber(g) } end
end

-- hex pairs to bytes, done inside gsub. The table only lives while a picture is built.
local HEX
local FMT = {} -- a pack format for n groups of 24 bits
local function fmt(n) if not FMT[n] then FMT[n] = '>' .. string.rep('I3', n) end return FMT[n] end

------------------------------------------------------------------ reading

-- The records are cut into files of IDX.per records (art00.txt, art01.txt, ...), about 30 KB each: the
-- reader showed no art when they were one file of 1.2 MB (0.18.0). Records are fetched by seeking, or by
-- reading from the top of the file, or from the whole file as one string, whichever works first.
local rd, rfile
SP.stage = 'start'
local function close() if rd then local r = rd; pcall(function() r:close() end) end; rd, rfile = nil, nil end
local function start() HEX = {}; for i = 0, 255 do HEX[string.format('%02x', i)] = string.char(i) end end
local function finish() close(); HEX = nil end

local OPTS = { { max_bytes = 2000000, max_line_bytes = 512 }, { max_line_bytes = 512 }, false }
local optn = 1
local function reader(name)
  if rd and rfile == name then return rd end
  close()
  local err
  for k = 0, #OPTS - 1 do
    local n = (optn - 1 + k) % #OPTS + 1
    local ok, r, e = pcall(function()
      if OPTS[n] then return ctx.package:open_text(name, OPTS[n]) end
      return ctx.package:open_text(name)
    end)
    if ok and r and type(r) ~= 'string' then rd, rfile, optn = r, name, n; return r end
    err = err or tostring(ok and e or r)
  end
  error('open ' .. name .. ': ' .. tostring(err))
end

local function good(l, rec) return type(l) == 'string' and #l >= IDX.stride - 1 and tonumber(l:sub(1, 5), 16) == rec end
local WAYS = {
  { 'seek', function(name, at, rec, n, out)
    local r = reader(name)
    r:seek(at * IDX.stride)
    for k = 0, n - 1 do
      local l = r:read_line()
      if not good(l, rec + k) then error('got ' .. tostring(l):sub(1, 12)) end
      out[#out + 1] = l:sub(6, IDX.stride - 1)
    end
  end },
  { 'scan', function(name, at, rec, n, out)
    close()
    local r = reader(name)
    for _k = 1, at do r:read_line() end
    for k = 0, n - 1 do
      local l = r:read_line()
      if not good(l, rec + k) then error('got ' .. tostring(l):sub(1, 12)) end
      out[#out + 1] = l:sub(6, IDX.stride - 1)
    end
    close()
  end },
  { 'text', function(name, at, rec, n, out)
    close()
    local t, e = ctx.package:read_text(name)
    if type(t) ~= 'string' then error('read ' .. tostring(e)) end
    for k = 0, n - 1 do
      local a = (at + k) * IDX.stride
      local l = t:sub(a + 1, a + IDX.stride - 1)
      if not good(l, rec + k) then error('got ' .. l:sub(1, 12)) end
      out[#out + 1] = l:sub(6)
    end
  end },
}
local way = 1
local function fetch(name, at, rec, n, out)
  local have, errs = #out, {}
  for k = 0, #WAYS - 1 do
    local w = (way - 1 + k) % #WAYS + 1
    local ok, e = pcall(WAYS[w][2], name, at, rec, n, out)
    if ok then way = w; SP.way = WAYS[w][1]; return end
    for q = #out, have + 1, -1 do out[q] = nil end
    close()
    errs[#errs + 1] = WAYS[w][1] .. ' ' .. tostring(e):gsub('^.-:%d+: ', '')
  end
  error(table.concat(errs, '; '))
end

-- the bytes of a sprite, from its record from (0 based) for n records
local function bytes(e, from, n)
  local rec, out = e[1] + from, {}
  SP.stage = 'files'
  while n > 0 do
    local f, at = rec // IDX.per, rec % IDX.per
    local k = math.min(n, IDX.per - at)
    fetch(string.format('art%02d.txt', f), at, rec, k, out)
    rec, n = rec + k, n - k
  end
  SP.stage = 'unpack'
  return (table.concat(out):gsub('%x%x', HEX))
end

-- the text of n records from rec in another set of files with the same layout (portraits use this)
function SP.text(set, rec, n)
  local out = {}
  while n > 0 do
    local f, at = rec // IDX.per, rec % IDX.per
    local k = math.min(n, IDX.per - at)
    fetch(string.format('%s%02d.txt', set, f), at, rec, k, out)
    rec, n = rec + k, n - k
  end
  return table.concat(out)
end
SP.close = close

------------------------------------------------------------------ a canvas: rows of 24 bit groups, 1 is white

local unpack, pack = string.unpack, string.pack

-- rows y0 to y0 + h - 1 of a plain picture
local function plain(name, y0, h)
  local e = entry(name)
  local W = e[5]
  local rowb = W * 3
  local per = (IDX.stride - 6) // 2
  local b0 = y0 * rowb
  local r0 = b0 // per
  local n = math.min(e[2] - r0, (b0 + h * rowb + per - 1) // per - r0)
  local s = bytes(e, r0, n)
  local at = b0 - r0 * per + 1
  local f, cv = fmt(W), { W = W, h = h }
  for y = 1, h do cv[y] = { unpack(f, s, at) }; at = at + rowb end
  return cv
end

local function blank(W, h)
  local cv = { W = W, h = h }
  for y = 1, h do local r = {}; for x = 1, W do r[x] = 0 end; cv[y] = r end
  return cv
end
SP.blank = blank

-- stamp a masked sprite with its top left at group gx and row y
local function stamp(cv, name, gx, y)
  local e = entry(name)
  if not e then return end
  local s = bytes(e, 0, e[2])
  local w, f = e[5], fmt(e[5] * 2)
  local step = w * 6
  local x0 = gx + e[3]
  for k = 0, e[6] - 1 do
    local row = cv[y + e[4] + k + 1]
    if row then
      local v = { unpack(f, s, k * step + 1) }
      for x = 1, w do
        local m = v[x + x - 1]
        if m ~= 0 then
          local at = x0 + x
          local o = row[at]
          if o then row[at] = (o & (0xFFFFFF ~ m)) | v[x + x] end
        end
      end
    end
  end
end

local ORDER = { 2, 1, 4, 3, 5, 6 }
local function ship(cv, size, hull, have, gx, y)
  local p = 'H' .. hull .. size
  stamp(cv, p .. '0', gx, y)
  for pass = 1, 2 do
    for _i, s in ipairs(ORDER) do
      local h = have and have[s]
      local v, m = 0, 1
      if h == true then v = 1 elseif h then v, m = h[1], h[2] end
      if v > 0 or s < 3 then stamp(cv, p .. pass .. '_' .. s .. v .. m, gx, y) end
    end
  end
end

local function stars(cv, seed, n, w)
  local v = (seed % 30000) + 29
  local function rnd(m) v = (v * 171 + 11) % 30269; return v % m end
  for _i = 1, n do
    local x, y = 4 + rnd(w - 8), 4 + rnd(cv.h - 8)
    local bit = 3 << (22 - math.min(22, x % 24))
    for k = 1, 2 do local r = cv[y + k]; if r and r[x // 24 + 1] then r[x // 24 + 1] = r[x // 24 + 1] | bit end end
  end
end

------------------------------------------------------------------ pictures

local function le16(v) return pack('<I2', v) end
local function le32(v) return pack('<I4', v) end

local function decode(cv, w)
  local rowlen = (w + 31) // 32 * 4
  local have = cv.W * 3
  local pad = have < rowlen and string.rep('\0', rowlen - have) or nil
  local rows, f, n = {}, fmt(cv.W), 0
  for y = cv.h, 1, -1 do
    local s = pack(f, table.unpack(cv[y], 1, cv.W))
    n = n + 1
    rows[n] = pad and (s .. pad) or (have > rowlen and s:sub(1, rowlen) or s)
  end
  local pix = table.concat(rows)
  local img, e = ctx.image:decode('BM' .. le32(62 + #pix) .. le32(0) .. le32(62) .. le32(40) .. le32(w) .. le32(cv.h) .. le16(1) .. le16(1)
    .. le32(0) .. le32(#pix) .. le32(2835) .. le32(2835) .. le32(2) .. le32(0) .. string.char(0, 0, 0, 0, 255, 255, 255, 0) .. pix)
  if type(img) ~= 'table' and type(img) ~= 'userdata' then error('not taken ' .. tostring(img) .. ' ' .. tostring(e)) end
  return img
end

local pics, frame = {}, 0
function SP.begin() frame = frame + 1 end
local function drop(slot) local p = pics[slot]; if p then pcall(function() p.img:release() end); pics[slot] = nil end end
-- release what this frame did not draw (it was drawn in earlier frames only)
function SP.sweep()
  local old = {}
  for slot, p in pairs(pics) do if p.frame ~= frame then old[#old + 1] = slot end end
  for _i, slot in ipairs(old) do drop(slot) end
end

-- draw the picture for a slot, building it when its key changed. False when art is not available.
local function show(gg, slot, key, x, y, w, build, opt)
  if SP.off then return false end
  local p = pics[slot]
  if not p or p.key ~= key then
    pcall(function() ctx.budget:extend() end)
    -- the old picture was drawn in an earlier frame, so its memory can go before the new one is built
    drop(slot)
    local ok, img = pcall(function()
      start(); SP.stage = 'build'
      local cv = build()
      SP.stage = 'picture'
      return decode(cv, w)
    end)
    finish()
    if not ok then
      -- one failure may be a full heap: use the old art for this picture and try again next time
      SP.fails = SP.fails + 1
      SP.why = SP.stage .. ': ' .. tostring(img):gsub('^.-:%d+: ', '')
      if SP.fails >= 3 then SP.off = true end
      return false
    end
    SP.fails = 0
    p = { key = key, img = img }
    pics[slot] = p
    SP.made = SP.made + 1
  end
  p.frame = frame
  if opt then gg:image(p.img, x, y, opt) else gg:image(p.img, x, y) end
  return true
end

local function hkey(have)
  local t = {}
  for i = 1, 6 do local h = have and have[i]; t[i] = h == true and '11' or (h and (h[1] .. h[2]) or '0') end
  return table.concat(t, '.')
end

------------------------------------------------------------------ what the game asks for

-- the big ship on black, 300 wide, rows y0 to y0 + h - 1 of 146
function SP.ship_big(gg, x, y, hull, have, y0, h, seed)
  return show(gg, 'big', hull .. hkey(have) .. y0 .. ':' .. h, x, y, 300, function()
    local cv = blank(13, h)
    if seed then stars(cv, seed, 12, 300) end
    ship(cv, 'L', hull, have, 0, -y0)
    return cv
  end)
end

-- the small ship on black with its left edge at x. Returns the width it covers.
function SP.ship_small(gg, x, y, hull, have, opt)
  local e = IDX.ext[hull]
  local w = e[2] + 2
  local k = opt and opt.w and opt.w / w or 1
  if not show(gg, 'small', hull .. hkey(have), x - math.floor(e[1] * k), y, w, function()
    local cv = blank(10, 120)
    ship(cv, 'S', hull, have, 0, 0)
    return cv
  end, opt) then return nil end
  return math.floor((e[2] - e[1]) * k)
end

function SP.module(gg, x, y, slot, v, m)
  local name = v == 0 and 'M000' or ('M' .. slot .. v .. m)
  return show(gg, 'module', name, x, y, 126, function() return plain(name, 0, 126) end)
end

function SP.enemy(gg, x, y, i, opt)
  return show(gg, 'enemy', i, x, y, 182, function() return plain('E' .. i, 0, 120) end, opt)
end

-- a place, 456 wide and h rows high (up to 180), with the player's ship on the pad when hull is given.
-- top: the row of the scene to start from, else the middle of it
function SP.place(gg, x, y, name, h, hull, have)
  local top = name == 'cantina' and math.min(12, 180 - h) or math.min(math.max(0, (182 - h) // 2), 180 - h)
  return show(gg, 'place', name .. h .. ':' .. (hull or 0) .. (hull and hkey(have) or ''), x, y, 456, function()
    local cv = plain('P_' .. name, top, h)
    if hull then ship(cv, 'S', hull, have, 9, 30 - top) end
    return cv
  end)
end

-- your ship on the left and trouble on the right: a storm, a wreck, or an enemy
function SP.meeting(gg, x, y, h, kind, en, hull, have, seed)
  return show(gg, 'place', kind .. en .. h .. ':' .. hull .. hkey(have), x, y, 456, function()
    local cv
    local dy = (h - 120) // 2
    if kind == 'storm' or kind == 'wreck' then cv = plain('P_' .. kind, math.max(0, 86 - h // 2), h)
    else
      cv = blank(19, h)
      stars(cv, seed or 7, 22, 456)
      local e = plain('E' .. en, 0, 120)
      for k = 1, 120 do
        local row = cv[k + dy]
        if row then for q = 1, e.W do local v = e[k][q]; if v ~= 0 then row[11 + q] = v end end end
      end
    end
    ship(cv, 'S', hull, have, 0, dy)
    return cv
  end)
end

function SP._reset() for slot in pairs(pics) do pcall(function() pics[slot].img:release() end) end; pics = {}; SP.off, SP.why, SP.fails = false, nil, 0 end
return SP
