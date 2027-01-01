"""Milestone 3 checks: every Volume II and III fight (skirmishes, elites, bosses) played by the bot
in the engine for many seeds, then each one drawn turn by turn in the harness with the stepped end
of turn. python3 apps/marginalia/tests/m3fights.py OUTDIR"""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'tools'))
from lua32 import lua55
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/m3fights'
os.makedirs(out, exist_ok=True)
bad = []
L = lua55.LuaRuntime(unpack_returned_tuples=True)
L.execute("package.path='%s/../app/src/?.lua;'..package.path" % HERE)
BOT = open(os.path.join(HERE, 'bot.lua')).read()
print(L.execute(BOT + r'''
local C = require('combat'); local D = require('data')
local fights = {}
for v = 2, 3 do
  for _, k in ipairs(D.BOSSES[v]) do fights[#fights + 1] = { D.BOSS[k].name, D.BOSS[k].foes, 'boss' } end
  for _, e in ipairs(D.ELITES) do if e.vol == v then fights[#fights + 1] = { e.name, e.foes, 'elite' } end end
  for _, e in ipairs(D.ENCOUNTERS) do if e.vol == v then fights[#fights + 1] = { e.name, e.foes, 'skirmish' } end end
end
for v = 1, 3 do for _, e in ipairs(D.BRAWLS) do local f = {} for l = 1, 3 do f[l] = D.brawl_foe(e.foes[l], v) end fights[#fights + 1] = { e.name .. ' ' .. v, f, 'skirmish' } end end
local deck = { 'strike', 'strike', 'strike', 'strike', 'parry', 'parry', 'parry', 'parry', 'squire', 'hedgehog',
  'gilt_lion', 'paladin', 'bulwark', 'old_oak', 'redraft', 'candle', 'warren', 'hart' }
local lines = {}
for _, fd in ipairs(fights) do
  local win, turns = 0, 0
  for seed = 1, 30 do
    local S = C.new({ deck = deck, foes = fd[2], seed = seed * 7, kind = fd[3], name = fd[1], slain = { 'margin_snail', 'sciapod', 'drip' } })
    S.hero.hp, S.hero.max = 90, 90
    local g = 0
    while not S.over and S.turn < 60 do
      g = g + 1
      if S.pending then if S.pending.kind == 'redraft' then C.resolve(S, 1) else C.resolve(S) end end
      bot_turn(S)
    end
    if S.over == 'win' then win = win + 1 end
    turns = turns + S.turn
  end
  lines[#lines + 1] = string.format('%-28s %-8s won %2d of 30, avg turns %.1f', fd[1], fd[3], win, turns / 30)
end
return table.concat(lines, '\n')
'''))
from harness import Harness
h = Harness(os.path.join(HERE, '..', 'build'))
n = h.L.eval('#__TEST.api.U.fight_list()') if h.L.eval('__TEST.api.U.fight_list') else 0
for i in range(1, n + 1):
    if h.L.eval('__TEST.api.U.fight_list()[%d].vol' % i) == 1: continue
    name = h.L.eval('__TEST.api.U.fight_list()[%d].name' % i)
    h.L.execute('__TEST.api.U.start_fight(%d); __TEST.api.S.view = nil; __TEST.api.U.cfg.manual = true' % i)
    for t in range(4):
        h.L.execute('local F = __TEST.api.S.fight; if not F.over then __TEST.api.C.end_turn(F) end')
        h.render(os.path.join(out, 'f%02d_t%d.png' % (i, t)))
        err = h.L.eval('tostring(__TEST.api.err())')
        if err != 'nil': bad.append('%s: %s' % (name, err)); break
print('FAILED: ' + '; '.join(bad) if bad else 'all ok')
sys.exit(1 if bad else 0)
