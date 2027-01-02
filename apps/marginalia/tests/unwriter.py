"""The Unwriter over the page (0.15.0): every part draws, it moves with every change of the page and only then, what is painted
ahead is what would have been painted, and no tap pays for it.
python3 apps/marginalia/tests/unwriter.py"""
import os, re, sys
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, '..', '..', '..', 'tools'))
from harness import Harness
h = Harness(os.path.join(H_, '..', 'build')); L = h.L; E = L.execute; ev = L.eval; bad = []
def ok(what, c):
    if not c: bad.append(what)
def err(): return ev('tostring(__TEST.api.err())')
E("""A=__TEST.api; S=A.S; D=A.D; A.RU.new_run('escargot','lamp',7); S.screen='run'; local X=S.run; X.phase='combat'; X.volume=3
  X.fight=A.C.new({deck=D.starter('gilt','lamp'),foes=D.BOSS.blot.foes,seed=9,kind='boss',name='b',hero_key='escargot',vials={},relics={}}); S.fight=X.fight; S.view=nil; S.sel=nil; F=S.fight
  function NOW() local a,b=A.UW.now(); return (a and a.name or '-')..' '..(b and b.name or '-') end""")
h.draw(); h.wait(3000)
ok('the first picture waits while the Blot is still there', ev('NOW()') != '- -')
E("F.foes[2]=false; F.foes[4].hp=1; F.hand={{id=901,key='strike'}}; F.hero.ink=9; F.hero.max=999; F.hero.hp=999; A.C.play(F,1,4)"); h.draw(); h.wait(3000)
h.tap(400, 432); up = [0]
while not ev('F.undone'):                                        # the step in which it gets up
    h.wait(200); up.append(h.cost(lambda: h.tap(400, 432)))
ok('it rises in %d steps' % up[-1], up[-1] <= 150000); print('  it rises in', up[-1], 'steps'); ok('with the picture that was waiting', ev('NOW()').split()[0] != '-')
def through():
    for _ in range(40):
        if ev('F.res==nil'): return
        h.wait(1500); ev('F.res==nil') or h.tap(400, 432)
through()
h.wait(3000); ok('its page opens', ev('S.view and S.view.kind') == 'foe'); h.tap(240, 757); h.draw()
costs = []
seen = set()
for turn in range(7):
    for i in range(6):
        E("F.hero.max=999; F.hero.hp=999; F.hero.ink=9; F.foes[4].hp=100; if #F.hand<4 then for j=#F.hand+1,4 do F.hand[j]={id=950+j,key=({'strike','parry','squire','hedgehog'})[j]} end end")
        h.draw(); h.wait(3000); a = ev('NOW()').split(); h.draw(); ok('it stands still when nothing changes', ev('NOW()').split()[0] == a[0])
        h.wait(3000); nxt = ev('NOW()').split()[1]
        x = (60, 180, 300, 420)[i % 4]
        k = h.cost(lambda: h.tap(x, 580)); costs.append(k); b = ev('NOW()').split()[0]; ok('it moves with a tap', b != a[0] and b == nxt); seen.add(b)
        one = ev('__TEST.bytes'); E('A.L.reset()'); h.draw(); ok('painted ahead and painted now are the same (turn %d, tap %d)' % (turn, i), one == ev('__TEST.bytes')); ok('no fault: ' + err(), err() == 'nil')
    E("S.sel=nil; F.hand={}"); h.draw(); h.wait(2000)
    costs.append(h.cost(lambda: h.tap(400, 432))); h.wait(600); through(); h.draw(); h.wait(3000)
ok('%d poses seen' % len(seen), len(seen) > 30); ok('a tap costs %d at most' % max(costs), max(costs) <= 150000)
# a view over the page and back: it has moved meanwhile. And a second tap at once finds it as it was
h.wait(3000); a = ev('NOW()').split()[0]; E("S.view={kind='hero'}"); h.draw(); h.wait(3000); E("S.view=nil"); h.draw(); ok('it has moved when you look again', ev('NOW()').split()[0] != a)
E("S.sel=1"); h.draw(); a = ev('NOW()').split(); E("S.sel=2"); h.draw(); ok('a quick second tap', ev('NOW()').split()[0] == a[0] and err() == 'nil')
# every part once
miss0 = ev('A.L.missed')
for n in re.findall(r'^(unw_\w+)=', open(os.path.join(H_, '..', 'app', 'src', 'spriteindex.lua')).read(), re.M): ok('reads ' + n, ev("A.L.ready('%s')" % n))
ok('no picture missed', ev('A.L.missed') == miss0)
print('unwriter: %d poses, a tap at most %d steps: %s' % (len(seen), max(costs), 'ok' if not bad else 'FAILED')); [print('  ', b) for b in dict.fromkeys(bad)]; sys.exit(bool(bad))
