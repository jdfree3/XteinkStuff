-- Base64 decoding and the packing of the generated pictures. Pure Lua so the PC harness and the device
-- behave the same. 0.5.0: four letters at a time. 0.10.0: 32 letters at a time with the letters already shifted in
-- four tables, zero runs put back by one gsub, rows four at a time: about a third of the steps.
local M = {}
local D1, D2, D3, D4 = {}, {}, {}, {}
do
  local abc = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
  for i = 1, 64 do
    local c = abc:byte(i)
    D1[c], D2[c], D3[c], D4[c] = (i - 1) << 18, (i - 1) << 12, (i - 1) << 6, i - 1
  end
end
local byte, pack, unpack = string.byte, string.pack, string.unpack
local tunpack = table.unpack
local P8 = '>' .. string.rep('I3', 8)

-- anything that is not a base64 letter (record markers, padding) is skipped
function M.decode(s)
  s = s:gsub('[^%w+/]+', '')
  local A, B, C, D, byte, pack, P8 = D1, D2, D3, D4, byte, pack, P8
  local out, n = {}, 0
  local len = #s
  local most = len - len % 32
  for i = 1, most, 32 do
    local a1, b1, c1, d1, a2, b2, c2, d2, a3, b3, c3, d3, a4, b4, c4, d4,
      a5, b5, c5, d5, a6, b6, c6, d6, a7, b7, c7, d7, a8, b8, c8, d8 = byte(s, i, i + 31)
    n = n + 1
    out[n] = pack(P8, A[a1] | B[b1] | C[c1] | D[d1], A[a2] | B[b2] | C[c2] | D[d2], A[a3] | B[b3] | C[c3] | D[d3],
      A[a4] | B[b4] | C[c4] | D[d4], A[a5] | B[b5] | C[c5] | D[d5], A[a6] | B[b6] | C[c6] | D[d6],
      A[a7] | B[b7] | C[c7] | D[d7], A[a8] | B[b8] | C[c8] | D[d8])
  end
  local whole = len - len % 4
  for i = most + 1, whole, 4 do
    local a, b, c, d = byte(s, i, i + 3)
    n = n + 1; out[n] = pack('>I3', A[a] | B[b] | C[c] | D[d])
  end
  local r = len - whole
  if r >= 2 then
    local a, b, c = byte(s, whole + 1, len)
    local v = (A[a] | B[b] | (c and C[c] or 0)) >> 8
    n = n + 1; out[n] = r == 2 and string.char(v >> 8) or string.char(v >> 8, v & 255)
  end
  return table.concat(out)
end

-- 0x00 <count> stands for <count> zero bytes; every other byte is itself
local Z = setmetatable({}, { __index = function(t, c) local z = string.rep('\0', byte(c)); t[c] = z; return z end })
function M.unzero(s) return (s:gsub('\0(.)', Z)) end

-- rows stored as the change from the row above (kind 1 in the sprite index) -> plain rows, four bytes at a time: the
-- device's integers have 32 bits. Pictures up to 128 dots wide go four rows at a time
local function row4(s, bw, h, one)
  local f4, out, n = '>' .. one:rep(4), {}, 0
  local nv = (bw + 3) // 4
  local p1, p2, p3, p4 = 0, 0, 0, 0
  local whole = h - h % 4
  for o = 1, (whole - 1) * bw + 1, bw * 4 do
    n = n + 1
    if nv == 1 then
      local a, b, c, d = unpack(f4, s, o)
      a = a ~ p1; b = b ~ a; c = c ~ b; p1 = d ~ c
      out[n] = pack(f4, a, b, c, p1)
    elseif nv == 2 then
      local a1, a2, b1, b2, c1, c2, d1, d2 = unpack(f4, s, o)
      a1 = a1 ~ p1; a2 = a2 ~ p2; b1 = b1 ~ a1; b2 = b2 ~ a2; c1 = c1 ~ b1; c2 = c2 ~ b2; p1 = d1 ~ c1; p2 = d2 ~ c2
      out[n] = pack(f4, a1, a2, b1, b2, c1, c2, p1, p2)
    elseif nv == 3 then
      local a1, a2, a3, b1, b2, b3, c1, c2, c3, d1, d2, d3 = unpack(f4, s, o)
      a1 = a1 ~ p1; a2 = a2 ~ p2; a3 = a3 ~ p3; b1 = b1 ~ a1; b2 = b2 ~ a2; b3 = b3 ~ a3
      c1 = c1 ~ b1; c2 = c2 ~ b2; c3 = c3 ~ b3; p1 = d1 ~ c1; p2 = d2 ~ c2; p3 = d3 ~ c3
      out[n] = pack(f4, a1, a2, a3, b1, b2, b3, c1, c2, c3, p1, p2, p3)
    else
      local a1, a2, a3, a4, b1, b2, b3, b4, c1, c2, c3, c4, d1, d2, d3, d4 = unpack(f4, s, o)
      a1 = a1 ~ p1; a2 = a2 ~ p2; a3 = a3 ~ p3; a4 = a4 ~ p4; b1 = b1 ~ a1; b2 = b2 ~ a2; b3 = b3 ~ a3; b4 = b4 ~ a4
      c1 = c1 ~ b1; c2 = c2 ~ b2; c3 = c3 ~ b3; c4 = c4 ~ b4; p1 = d1 ~ c1; p2 = d2 ~ c2; p3 = d3 ~ c3; p4 = d4 ~ c4
      out[n] = pack(f4, a1, a2, a3, a4, b1, b2, b3, b4, c1, c2, c3, c4, p1, p2, p3, p4)
    end
  end
  return out, whole, { p1, p2, p3, p4 }
end
function M.unrow(s, bw, h)
  local words, rest = bw // 4, bw % 4
  local one = string.rep('I4', words) .. (rest > 0 and 'I' .. rest or '')
  local fmt = '>' .. one
  local nv = words + (rest > 0 and 1 or 0)
  local out, y0, prev
  if nv <= 4 and h >= 4 then out, y0, prev = row4(s, bw, h, one)
  else out, y0, prev = { s:sub(1, bw) }, 1, { unpack(fmt, s, 1) } end
  for y = y0, h - 1 do
    local cur = { unpack(fmt, s, y * bw + 1) }
    for j = 1, nv do cur[j] = cur[j] ~ prev[j] end
    out[#out + 1] = pack(fmt, tunpack(cur, 1, nv))
    prev = cur
  end
  return table.concat(out)
end

return M
