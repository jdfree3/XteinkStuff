-- Base64 decoding and the packing of the generated pictures. Pure Lua so the PC harness and the device
-- behave the same. 0.5.0: four letters at a time, about three times fewer steps.
local M = {}
local DEC = {}
do
  local abc = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
  for i = 1, 64 do DEC[abc:byte(i)] = i - 1 end
end
local byte, pack, unpack = string.byte, string.pack, string.unpack
local tunpack = table.unpack
local N = 60                                   -- numbers handed to string.pack at once
local PK = '>' .. string.rep('I3', N)

-- anything that is not a base64 letter (record markers, padding) is skipped
function M.decode(s)
  s = s:gsub('[^%w+/]+', '')
  local out, n, buf, k = {}, 0, {}, 0
  local len = #s
  local whole = len - len % 4
  for i = 1, whole, 4 do
    local a, b, c, d = byte(s, i, i + 3)
    k = k + 1
    buf[k] = DEC[a] << 18 | DEC[b] << 12 | DEC[c] << 6 | DEC[d]
    if k == N then n = n + 1; out[n] = pack(PK, tunpack(buf, 1, N)); k = 0 end
  end
  if k > 0 then n = n + 1; out[n] = pack('>' .. string.rep('I3', k), tunpack(buf, 1, k)) end
  local r = len - whole
  if r >= 2 then
    local a, b, c = byte(s, whole + 1, len)
    local v = DEC[a] << 10 | DEC[b] << 4 | (c and DEC[c] >> 2 or 0)
    n = n + 1; out[n] = r == 2 and string.char(v >> 8) or string.char(v >> 8, v & 255)
  end
  return table.concat(out)
end

-- 0x00 <count> stands for <count> zero bytes; every other byte is itself
local Z = {}
function M.unzero(s)
  local out, n = {}, 0
  local i, len = 1, #s
  while i <= len do
    local j = s:find('\0', i, true)
    if not j then n = n + 1; out[n] = s:sub(i); break end
    if j > i then n = n + 1; out[n] = s:sub(i, j - 1) end
    local c = byte(s, j + 1)
    local z = Z[c]
    if not z then z = string.rep('\0', c); Z[c] = z end
    n = n + 1; out[n] = z
    i = j + 2
  end
  return table.concat(out)
end

-- rows stored as the change from the row above (kind 1 in the sprite index) -> plain rows
function M.unrow(s, bw, h)
  -- four bytes at a time: the device's integers have 32 bits
  local words, rest = bw // 4, bw % 4
  local fmt = '>' .. string.rep('I4', words) .. (rest > 0 and 'I' .. rest or '')
  local nv = words + (rest > 0 and 1 or 0)
  local prev = { unpack(fmt, s, 1) }
  local out = { s:sub(1, bw) }
  for y = 1, h - 1 do
    local cur = { unpack(fmt, s, y * bw + 1) }
    for j = 1, nv do cur[j] = cur[j] ~ prev[j] end
    out[y + 1] = pack(fmt, tunpack(cur, 1, nv))
    prev = cur
  end
  return table.concat(out)
end

return M
