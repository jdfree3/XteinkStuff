"""The Unwriter over the page (0.15.0): every part draws, it moves with every card played and every step of a turn and only then, what is painted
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
now = lambda: ev('NOW()').split()
for turn in range(7):
    for i in range(6):
        E("F.hero.max=999; F.hero.hp=999; F.hero.ink=9; F.hero.power_used=false; F.foes[4].hp=100; for j=1,5 do F.hand[j]=F.hand[j] or {id=950+j,key='parry'} end for _,c in ipairs(F.hand) do c.key='parry' end")
        h.draw(); h.wait(3000); a = now(); k = h.cost(lambda: h.tap((60, 180, 300, 420)[i % 4], 580)); costs.append(k)
        ok('it stands still while a card is picked', now()[0] == a[0] and ev('S.sel') is not None); h.wait(3000); nxt = now()[1]
        k = h.cost(lambda: h.press('Play')); costs.append(k); b = now()[0]; ok('it moves when a card is played', b != a[0] and b == nxt); seen.add(b)
        one = ev('__TEST.bytes'); E('A.L.reset()'); h.draw(); ok('painted ahead and painted now are the same (turn %d, card %d)' % (turn, i), one == ev('__TEST.bytes')); ok('no fault: ' + err(), err() == 'nil')
    h.wait(3000); a = now()[0]; costs.append(h.cost(lambda: h.tap(400, 432))); ok('it moves as your turn ends', now()[0] != a); h.wait(600); through(); h.draw(); h.wait(3000)
ok('%d poses seen' % len(seen), len(seen) > 30); ok('a tap costs %d at most' % max(costs), max(costs) <= 150000)
# a view over the page and back, the hero power and a Vial: it holds still. And two cards at once: the second finds it as it was
h.wait(3000); a = now()[0]; E("S.view={kind='hero'}"); h.draw(); h.wait(3000); E("S.view=nil"); h.draw(); ok('it waits behind a page', now()[0] == a)
E("F.hero.ink=9; A.C.power(F)"); h.draw(); ok('the hero power leaves it be', now()[0] == a)
E("F.hero.hp=900; F.vials={'gold_leaf'}; A.C.use_vial(F,1)"); h.draw(); ok('so does a Vial', now()[0] == a)
h.wait(3000); E("F.hero.ink=9; for _,c in ipairs(F.hand) do c.key='parry' end A.C.play(F,1)"); h.draw(); a = now(); E("A.C.play(F,1)"); h.draw(); ok('a quick second card', now()[0] == a[0] and err() == 'nil')
# every part once
miss0 = ev('A.L.missed')
for n in re.findall(r'^(unw_\w+)=', open(os.path.join(H_, '..', 'app', 'src', 'spriteindex.lua')).read(), re.M): ok('reads ' + n, ev("A.L.ready('%s')" % n))
ok('no picture missed', ev('A.L.missed') == miss0)
print('unwriter: %d poses, a tap at most %d steps: %s' % (len(seen), max(costs), 'ok' if not bad else 'FAILED')); [print('  ', b) for b in dict.fromkeys(bad)]; sys.exit(bool(bad))
