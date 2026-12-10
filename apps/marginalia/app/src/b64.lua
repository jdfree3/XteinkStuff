-- Base64 decoding and the zero run unpacking used by the generated sprite data.
-- Pure Lua so the PC harness and the device behave the same.
local M = {}
local DEC = {}
do
  local abc = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
  for i = 1, 64 do DEC[abc:byte(i)] = i - 1 end
end

function M.decode(s)
  local out, n = {}, 0
  local acc, bits = 0, 0
  local buf, bn = {}, 0
  for i = 1, #s do
    local v = DEC[s:byte(i)]
    if v then
      acc = (acc << 6) | v
      bits = bits + 6
      if bits >= 8 then
        bits = bits - 8
        bn = bn + 1
        buf[bn] = (acc >> bits) & 0xFF
        acc = acc & ((1 << bits) - 1)
        if bn == 4096 then n = n + 1; out[n] = string.char(table.unpack(buf, 1, bn)); bn = 0 end
      end
    end
  end
  if bn > 0 then n = n + 1; out[n] = string.char(table.unpack(buf, 1, bn)) end
  return table.concat(out)
end

-- 0x00 <count> stands for <count> zero bytes; every other byte is itself
function M.unzero(s)
  local out, n = {}, 0
  local i, len = 1, #s
  local Z = {}
  while i <= len do
    local j = s:find('\0', i, true)
    if not j then n = n + 1; out[n] = s:sub(i); break end
    if j > i then n = n + 1; out[n] = s:sub(i, j - 1) end
    local c = s:byte(j + 1)
    local z = Z[c]
    if not z then z = string.rep('\0', c); Z[c] = z end
    n = n + 1; out[n] = z
    i = j + 2
  end
  return table.concat(out)
end

return M
