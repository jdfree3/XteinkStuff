"""Every card, played by every hero: puts the card (and its upgrade) in hand with plenty of ink,
plays it on each target, resolves any choice and ends a few turns. Reports engine errors.
python3 tests/cards.py"""
import os
import sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'tools'))
from lua32 import lua55
HERE = os.path.dirname(os.path.abspath(__file__))
L = lua55.LuaRuntime(unpack_returned_tuples=True)
L.execute("package.path='%s/../app/src/?.lua;'..package.path" % HERE)
BOT = open(os.path.join(HERE, 'bot.lua')).read()
print(L.execute(BOT + r'''
local C = require('combat'); local D = require('data')
local keys = {}
for k in pairs(D.CARDS) do keys[#keys + 1] = k end
table.sort(keys)
local errs, plays = {}, 0
for _, hk in ipairs(D.HERO_ORDER) do
  for _, k in ipairs(keys) do
    for up = 0, 1 do
      for lane = 1, 3 do
        D.set_hero(hk, 'gilt')
        local ok, e = pcall(function()
          local F = C.new({ deck = D.starter(D.HEROES[hk].ink, 'gilt'), foes = { 'margin_snail', 'pipe_monkey', 'hooded_hare' },
                            seed = lane * 7 + up, hero_key = hk, kind = 'skirmish' })
          if lane == 2 then F.hero.hp = 20 end                          -- Fervor
          F.hero.ink = 9
          table.insert(F.hand, 1, { key = k, up = up == 1 })
          local tg = C.targets(F, 1)
          local l = lane
          if tg and not tg[l] then l = nil for m = 1, 3 do if tg[m] then l = m end end end
          if C.playable(F, 1) then C.play(F, 1, l); plays = plays + 1 end
          for _ = 1, 4 do if not F.over then bot_turn(F) end end
        end)
        if not ok then errs[#errs + 1] = hk .. ' ' .. k .. (up == 1 and '+' or '') .. ' lane ' .. lane .. ': ' .. tostring(e) end
      end
    end
  end
end
if #errs == 0 then return 'cards ' .. #keys .. ' plays ' .. plays .. '\nall ok' end
return table.concat(errs, '\n', 1, math.min(#errs, 30)) .. '\n' .. #errs .. ' errors'
'''))
