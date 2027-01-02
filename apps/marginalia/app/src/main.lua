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

------------------------------------------------------------------ redraws and taps (0.9.2)
-- The host can lose a redraw that is asked for while it is busy with another one: the game moves on, the old
-- page stays up, and the next tap lands on a button nobody saw. So, as in Rim Runner and A Name Given:
--  * the request is repeated from a timer until a frame was drawn after it, and once or twice after that
--  * a tap is not acted on while a frame is owed, nor for GUARD ms after a different page was drawn
--  * the run is saved from a timer once the frame is out, not before it
-- A frame nobody asked for, or asked for again, is the kept one and costs next to nothing (U.again).
local GUARD, OWED_MAX = 400, 3000
local V = { asked = 0, drawn = 0, asked_at = 0, place = nil, place_at = -GUARD, ignored = 0, frames = 0, kept = 0, late = 0 }
U.V = V
local function invalidate() pcall(function() ctx:invalidate() end) end
local function place()     -- what the player is looking at
  local S = U.S
  local X, F, w, lb = S.run, S.fight, S.view, S.lib
  local p = F and F.pending
  return table.concat({ S.screen or '', S.screen == 'run' and X and (X.phase .. (X.event and X.event.stage or '')) or '', w and w.kind or '', S.rv and S.rv.kind or '',
    F and ((F.res and (F.res.summary and 's' or 'r') or '') .. (F.over and 'o' or '') .. (p and tostring(p.kind) or '')) or '',
    S.pad and 'pad' or '', S.gcard and 'card' or '', S.endpage or '',
    lb and tostring(lb.page) .. tostring(lb.card) .. tostring(lb.foe) .. tostring(lb.ink) .. tostring(lb.colo) or '' }, '/')
end
local function flush()
  if not U.dirty then return end
  U.dirty = nil
  local ok, e = pcall(function() U.save() end)
  if not ok then ERR = tostring(e) end
end
U.flush = flush
function U.refresh()
  V.asked = V.asked + 1
  V.asked_at = now() or 0
  local n, tries, extra = V.asked, 0, 0
  invalidate()
  local function again()
    if n ~= V.asked then return end          -- a newer request has its own timer
    if V.drawn >= n then
      extra = extra + 1
      invalidate()                           -- a frame drawn while the panel was busy may not have shown
      if extra == 1 then
        flush()
        if V.moved == n then ctx:after(700, function() pcall(again) end) end
      end
    else
      tries = tries + 1
      if tries == 2 then V.late = V.late + 1 end
      if tries < 40 then
        invalidate()
        ctx:after(tries < 12 and 80 or 250, function() pcall(again) end)
      end
    end
  end
  if not pcall(function() ctx:after(60, function() pcall(again) end) end) then flush() end
end
-- true when a tap now would land on a page the player may not have seen yet
local function too_early()
  local t = now()
  if not t then return false end
  if V.drawn < V.asked then return t - V.asked_at < OWED_MAX and t >= V.asked_at end
  return t >= V.place_at and t - V.place_at < GUARD
end

function on_draw(c, gg)
  if not gg then return end
  local owed = V.asked
  local first = V.drawn < owed or V.frames == 0
  local ok, e = pcall(function()
    gg:clear(0)
    if first or ERR or not U.again(gg) then U.draw(gg) else V.kept = V.kept + 1 end
  end)
  V.frames = V.frames + 1
  V.drawn = owed
  local p = place()
  if p ~= V.place then V.place, V.place_at, V.moved = p, now() or 0, owed end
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
-- the run saved only when something was handled. 0.9.2: and not before the page it lands on was shown (too_early).
function on_input(c, ev)
  if type(ev) ~= 'table' then return false end
  local handled, refused = false, false
  U.light = nil
  local ok, e = pcall(function()
    if ev.type == 'pointer' or ev.type == 'touch' then
      local x, y = ev.x or 0, ev.y or 0
      local ph = ev.phase
      if ph == 'down' then
        down_at = { x = x, y = y, t = now() }; held = false
      elseif ph == 'hold' then
        if not held and not too_early() then held = true; flush(); handled = U.long(x, y) end
      elseif ERR and y >= err_y and (ph == 'up' or ev.gesture) then
        ERR = nil; down_at = nil; held = false; U.light = true; handled = true
      elseif ph == 'up' or ev.gesture then
        local g = ev.gesture
        if held then held = false
        elseif too_early() then
          V.ignored = V.ignored + 1
          if V.drawn < V.asked then invalidate() end
        elseif g == 'long' or g == 'hold' then flush(); handled = U.long(x, y)
        elseif g == 'swipe_down' then handled = U.swipe(1)       -- drag the map down: look ahead
        elseif g == 'swipe_up' then handled = U.swipe(-1)
        elseif g == 'tap' or g == 'double_tap' or g == nil then
          flush()
          local t = now()
          if down_at and t and down_at.t and t - down_at.t > 650 then handled = U.long(x, y) else handled = U.tap(x, y) end
        end
        down_at = nil
      end
    elseif ev.type == 'key' and ev.key == 'back' then
      if key_ok(ev) then
        if too_early() then return end
        flush()
        handled = U.back()
        refused = not handled
      end
    end
  end)
  if not ok then ERR = tostring(e); handled = true end
  -- the touch itself is always taken (0.3.4: answering false to pointer down left the menu needing a
  -- second tap on the device); only the redraw and the save wait for something handled
  if handled then
    U.inputs = U.inputs + 1
    -- picking a card or reading one changes nothing in the run: no save (0.5.0)
    if not U.light then
      U.dirty = true
      local ok2, e2 = pcall(U.RU.check)
      if not ok2 then ERR = tostring(e2) end
    end
    U.light = nil
    U.refresh()
  end
  if ev.type == 'pointer' or ev.type == 'touch' then return true end
  return not refused and ev.key == 'back'
end

function on_load(c)
  local ok, e = pcall(function() U.S.seed = (U.clock() % 99991) + 1; U.load_settings() end)
  if not ok then ERR = tostring(e) end
end

function on_leave() pcall(function() U.save() end); pcall(function() require('layer').close() end) end

-- test hook: only the PC harness sets __TEST, never the device
if rawget(_G, '__TEST') then
  __TEST.poked = function() U.whole = false end        -- a test that changed the state by hand gets a new frame
  __TEST.api = { err = function() return ERR end, U = U, S = U.S, C = require('combat'), D = require('data'), L = require('layer'), Run = require('run'), RU = U.RU, M = require('meta'), LB = require('library'), UW = require('unwriter') }
end
