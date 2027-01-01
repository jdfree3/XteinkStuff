-- Marginalia: runs through three Volumes (map, fights, rewards, Candle, Pedlar, events, saves) and practice fights.
-- Entry points for the host: on_load, on_draw, on_input, on_leave. All drawing goes through
-- src/ui.lua; errors are drawn at the bottom of the screen so a photo of the device shows them.
local U = require('ui')

local ERR = nil
local err_y = 760       -- top of the error box while there is one
local down_at = nil     -- time and place of the last pointer down, to tell a hold from a tap
local held = false

local function now()
  local ok, t = pcall(function() return ctx.clock:millis() end)
  return ok and tonumber(t) or nil
end

function on_draw(c, gg)
  if not gg then return end
  local ok, e = pcall(function()
    gg:clear(0)
    U.draw(gg)
  end)
  if not ok then ERR = tostring(e) end
  if U.err then ERR = U.err; U.err = nil end
  local L = require('layer')
  if L.err then ERR = L.err; L.err = nil end
  if ERR then
    -- the whole message in short lines, so a photo shows all of it; a tap on the box puts it away
    pcall(function()
      local s = (U.VERSION and ('v' .. U.VERSION .. ' ') or '') .. ERR:gsub('%[string "index%.lua"%]', 'index.lua')
      local lines = {}
      for i = 1, math.min(#s, 176), 44 do lines[#lines + 1] = s:sub(i, i + 43) end
      local h = #lines * 24 + 12
      err_y = 800 - h
      gg:rect(0, err_y, 480, h, { fill = true, color = 0 })
      gg:rect(0, err_y, 480, h, { line_width = 1 })
      for i, l in ipairs(lines) do gg:text(6, err_y + 6 + (i - 1) * 24, l, { font = ctx.fonts.small }) end
    end)
  end
end

local KEY_GAP = 250
local last_key, last_key_t = nil, nil
local function key_ok(ev)
  local ph = ev.phase or ev.action or ev.state
  if ph == 'up' or ph == 'release' or ph == 'released' then return false end
  local t = tonumber(ev.time_ms) or now()
  if t and last_key == ev.key and last_key_t and t - last_key_t >= 0 and t - last_key_t < KEY_GAP then return false end
  last_key, last_key_t = ev.key, t
  return true
end

-- 0.3.2: only a finished tap, a hold or the back key can change anything. Pointer down and finger
-- movement do nothing (each used to save the run and redraw the screen, and movement streams many
-- events, which queued redraws behind the panel and made taps seem lost). The screen is redrawn and
-- the run saved only when something was handled.
function on_input(c, ev)
  if type(ev) ~= 'table' then return false end
  local handled = false
  U.light = nil
  local ok, e = pcall(function()
    if ev.type == 'pointer' or ev.type == 'touch' then
      local x, y = ev.x or 0, ev.y or 0
      local ph = ev.phase
      if ph == 'down' then
        down_at = { x = x, y = y, t = now() }; held = false
      elseif ph == 'hold' then
        if not held then held = true; handled = U.long(x, y) end
      elseif ERR and y >= err_y and (ph == 'up' or ev.gesture) then
        ERR = nil; down_at = nil; held = false; U.light = true; handled = true
      elseif ph == 'up' or ev.gesture then
        local g = ev.gesture
        if held then held = false
        elseif g == 'long' or g == 'hold' then handled = U.long(x, y)
        elseif g == 'swipe_down' then handled = U.swipe(1)       -- drag the map down: look ahead
        elseif g == 'swipe_up' then handled = U.swipe(-1)
        elseif g == 'tap' or g == 'double_tap' or g == nil then
          local t = now()
          if down_at and t and down_at.t and t - down_at.t > 650 then handled = U.long(x, y) else handled = U.tap(x, y) end
        end
        down_at = nil
      end
    elseif ev.type == 'key' and ev.key == 'back' then
      if key_ok(ev) then handled = U.back() end
    end
  end)
  if not ok then ERR = tostring(e); handled = true end
  -- the touch itself is always taken (0.3.4: answering false to pointer down left the menu needing a
  -- second tap on the device); only the redraw and the save wait for something handled
  if handled then
    U.inputs = U.inputs + 1
    -- picking a card or reading one changes nothing in the run: no save (0.5.0)
    if U.light then U.light = nil
    else
      local ok2, e2 = pcall(function() U.save() end)
      if not ok2 then ERR = tostring(e2) end
    end
    pcall(function() ctx:invalidate() end)
  end
  if ev.type == 'pointer' or ev.type == 'touch' then return true end
  return handled
end

function on_load(c)
  local ok, e = pcall(function() U.S.seed = (U.clock() % 99991) + 1; U.load_settings() end)
  if not ok then ERR = tostring(e) end
end

function on_leave() pcall(function() U.save() end); pcall(function() require('layer').close() end) end

-- test hook: only the PC harness sets __TEST, never the device
if rawget(_G, '__TEST') then
  __TEST.api = { err = function() return ERR end, U = U, S = U.S, C = require('combat'), D = require('data'), L = require('layer'), Run = require('run'), RU = U.RU, M = require('meta'), LB = require('library') }
end
