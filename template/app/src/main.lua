-- Template app: one screen with a counter and two buttons. Copy this folder to start a new app.
-- Device entry points: on_load(ctx), on_draw(ctx, gg), on_input(ctx, ev), on_leave().
-- `kit` (vendor gamekit.lua) and `ctx` are globals provided by the bundle and the host.
-- Other files in src/ are modules: `local M = require('name')` loads src/name.lua.

local W, H = kit.W, kit.H

local S = { count = 0 }            -- all game state lives in one table so it is easy to save and test
local ERR = nil                     -- the last error, drawn at the bottom so device crashes are readable

local function save() kit.write('state.txt', 'count=' .. S.count) end
local function load()
  local kv = kit.kv(kit.read('state.txt') or '')
  S.count = tonumber(kv.count) or 0
end

-- every tappable area is a plain rectangle; draw and tap code share these numbers
local PLUS = { 40, 600, 180, 80 }
local RESET = { 260, 600, 180, 80 }
local function hit(r, x, y) return x >= r[1] and x < r[1] + r[3] and y >= r[2] and y < r[2] + r[4] end

local function draw(gg)
  gg:text(24, 24, 'My App', { font = kit.font('large') })
  gg:line(24, 70, W - 24, 70, { line_width = 2 })
  local s = tostring(S.count)
  local f = kit.font('large')
  gg:text((W - kit.width(f, s)) // 2, 300, s, { font = f })
  kit.button(gg, PLUS[1], PLUS[2], PLUS[3], PLUS[4], 'Add one')
  kit.button(gg, RESET[1], RESET[2], RESET[3], RESET[4], 'Reset')
end

local function tap(x, y)
  if hit(PLUS, x, y) then S.count = S.count + 1
  elseif hit(RESET, x, y) then S.count = 0 end
  save()
end

function on_draw(c, gg)
  if not gg then return end
  local ok, e = pcall(function()
    gg:clear(0)
    draw(gg)
    if kit.modal() then kit.draw_modal(gg) end
  end)
  if not ok then ERR = tostring(e) end
  if ERR then pcall(function() gg:text(8, H - 30, kit.short('ERR ' .. ERR, 48), { font = kit.font('small') }) end) end
end

function on_input(c, ev)
  if type(ev) ~= 'table' then return false end
  local handled = true
  local ok, e = pcall(function()
    if ev.type == 'pointer' and ev.phase == 'up' then
      if not kit.tap_modal(ev.x or 0, ev.y or 0) then tap(ev.x or 0, ev.y or 0) end
    elseif ev.type == 'key' and ev.key == 'back' then
      handled = false                -- let the host close the app
    end
  end)
  if not ok then ERR = tostring(e) end
  kit.refresh()
  return handled
end

function on_load(c)
  local ok, e = pcall(load)
  if not ok then ERR = tostring(e) end
end

function on_leave() pcall(save) end

-- test hook: only the PC harness sets __TEST, never the device
if rawget(_G, '__TEST') then
  __TEST.api = { S = S, tap = tap }
end
