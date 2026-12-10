-- Park and Miller minimal standard generator with Schrage's method: every intermediate value
-- stays under 2^31, so it gives the same numbers on the device (possibly 32 bit integers) and the PC.
local R = {}
local M, A, Q, RR = 2147483647, 16807, 127773, 2836

function R.new(seed)
  seed = math.floor(tonumber(seed) or 1) % M
  if seed <= 0 then seed = seed + M - 1 end
  return { s = seed }
end

function R.next(g)
  local s = g.s
  s = A * (s % Q) - RR * (s // Q)
  if s <= 0 then s = s + M end
  g.s = s
  return s
end

-- integer in [lo, hi]
function R.int(g, lo, hi)
  return lo + R.next(g) % (hi - lo + 1)
end

function R.shuffle(g, t)
  for i = #t, 2, -1 do
    local j = R.int(g, 1, i)
    t[i], t[j] = t[j], t[i]
  end
  return t
end

return R
