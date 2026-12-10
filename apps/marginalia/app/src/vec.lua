-- Vector pieces drawn on top of the paper layer: frames, pills, buttons. Black only; nothing is
-- filled except where noted, since large black areas ghost on e-ink.
local V = {}

function V.rect(gg, x, y, w, h, lw)
  gg:rect(math.floor(x), math.floor(y), math.floor(w), math.floor(h), { line_width = lw or 1 })
end

-- heavy outer rule and a thin inner one: selection, and the main button of a screen
function V.double(gg, x, y, w, h)
  V.rect(gg, x, y, w, h, 2)
  V.rect(gg, x + 4, y + 4, w - 8, h - 8, 1)
end

function V.line(gg, x1, y1, x2, y2, lw)
  gg:line(math.floor(x1), math.floor(y1), math.floor(x2), math.floor(y2), { line_width = lw or 1 })
end

-- a pill with round ends (intent and strike badges), one polygon
function V.pill(gg, x, y, w, h, lw)
  local r = h / 2
  local pts = {}
  for i = 0, 8 do
    local a = math.pi / 2 + math.pi * i / 8
    pts[#pts + 1] = math.floor(x + r + r * math.cos(a) + 0.5); pts[#pts + 1] = math.floor(y + r - r * math.sin(a) + 0.5)
  end
  for i = 0, 8 do
    local a = -math.pi / 2 + math.pi * i / 8
    pts[#pts + 1] = math.floor(x + w - r + r * math.cos(a) + 0.5); pts[#pts + 1] = math.floor(y + r - r * math.sin(a) + 0.5)
  end
  gg:polygon(pts, { line_width = lw or 1 })
end

-- attack badge (leaf shape) and health badge (shield shape) on cards
function V.atk(gg, x, y, s)
  local q = s // 3
  gg:polygon({ x + q, y, x + s, y, x + s, y + s - q, x + s - q, y + s, x, y + s, x, y + q }, { line_width = 1 })
end
function V.hp(gg, x, y, s)
  local q = s // 3
  gg:polygon({ x, y, x + s, y, x + s, y + s - q, x + s // 2, y + s, x, y + s - q }, { line_width = 1 })
end

-- a foe's block: a shield outline the number sits in
function V.shield(gg, x, y, w, h)
  local q = h // 3
  gg:polygon({ x, y, x + w, y, x + w, y + h - q, x + w // 2, y + h, x, y + h - q }, { line_width = 2 })
end

return V
