"""0.3.2 input checks: pointer down and finger movement neither redraw nor save; a tap on nothing
does not redraw; a tap on a button redraws once; the run is written only when it changed.
python3 apps/marginalia/tests/input.py"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
from harness import Harness
h = Harness(os.path.join(HERE, '..', 'build'))
G, L = h.G, h.L
L.execute('''
INV, WR = 0, 0
ctx.invalidate = function() INV = INV + 1 end
local w = ctx.storage.write
ctx.storage.write = function(a, b, c) WR = WR + 1; return w(a, b, c) end
__TEST.api.RU.new_run(); __TEST.api.S.run.phase = 'map'; __TEST.api.RU.save()
''')
h.draw()
bad = []
def ev(**k): return G.on_input(G.ctx, L.table(**k))
def counts(): return L.eval('INV'), L.eval('WR')
c0 = counts()
ev(type='pointer', phase='down', x=240, y=400)
for i in range(30): ev(type='pointer', phase='move', x=240 + i, y=400 + i)
if counts() != c0: bad.append('down or move redrew or saved %s -> %s' % (c0, counts()))
ev(type='pointer', phase='up', gesture='tap', x=5, y=790)      # nothing there on the map
if counts() != c0: bad.append('a tap on nothing redrew or saved')
xy = L.eval('''(function() local X = __TEST.api.S.run; for id in pairs(__TEST.api.Run.reachable(X)) do
  if id ~= 'boss' then local x, y = __TEST.api.RU.node_screen(id); if x then return math.floor(x) .. ',' .. math.floor(y) end end end end)()''')
x, y = map(int, xy.split(','))
h.tap(x, y)                                                     # select a page: redraw, nothing to save
i1, w1 = counts()
if i1 != c0[0] + 1: bad.append('select did not redraw once (%d)' % (i1 - c0[0]))
if w1 != c0[1]: bad.append('select wrote the save')
h.draw(); h.tap(x, y)                                           # enter it: the run changed
i2, w2 = counts()
if w2 != w1 + 1: bad.append('entering a page did not save')
print('invalidates', counts()[0] - c0[0], 'writes', counts()[1] - c0[1])
print('FAILED: ' + '; '.join(bad) if bad else 'all ok')
sys.exit(1 if bad else 0)
