"""Lua steps of the common taps (docs/workflow.md, step 7: at most 150,000 for a tap within a screen).
python3 apps/marginalia/tests/cost.py [other build folder to compare with]"""
import os, sys
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, '..', '..', '..', 'tools'))
from harness import Harness
def run(build):
    R = {}; h = Harness(build); E = h.L.execute
    def settle():
        for _ in range(8): h.draw(); h.run_timers(1)
    def c(n, act): R[n] = h.cost(act); settle()
    c('open the menu, first time', None)
    c('Begin a Run', lambda: h.tap(240, 445))
    c('pick a hero, first time', lambda: h.tap(150, 100)); c('pick a hero again', lambda: h.tap(50, 100))
    E("""A=__TEST.api; S=A.S; D=A.D; Run=A.Run; D.AMBUSH=0; S.pick_hero,S.pick_ink='thistle','lamp'; S.screen='run'; A.RU.new_run('thistle','lamp',7)""")
    c('open the map', None)
    xy = h.L.eval("""(function() local X=S.run; for id in pairs(Run.reachable(X)) do local x,y=A.RU.node_screen(id); return math.floor(x)..','..math.floor(y) end end)()""")
    x, y = map(int, xy.split(',')); c('mark a page on the map', lambda: h.tap(x, y))
    E("""for _,L in ipairs({D.ENCOUNTERS,D.ELITES}) do for _,e in ipairs(L) do e.foes={'margin_snail','pipe_monkey','hooded_hare'} end end
      local X=S.run; for id in pairs(Run.reachable(X)) do X.map.nodes[id].t='S'; Run.enter(X,id); break end; S.fight=X.fight
      local F=X.fight; F.hero.ink=40; F.hand={}; for l,k in pairs({[1]='kit',[3]='badger'}) do F.hand[1]={id=950+l,key=k,up=false}; A.C.play(F,1,l) end
      F.hand={}; for i,k in ipairs({'strike','parry','hedgehog','warren','hart','wasp','bramble'}) do F.hand[i]={id=900+i,key=k,up=false} end; F.hero.ink=9; F.res=nil; S.sel=nil""")
    c('open a fight', None)
    c('select a card', lambda: h.tap(60, 580)); c('select another', lambda: h.tap(180, 580))
    c('read a card, first time', lambda: h.tap(180, 580)); c('close it', lambda: h.tap(240, 300))
    c('read it again', lambda: h.tap(180, 580)); h.tap(240, 300); settle()
    h.tap(60, 580); settle(); c('Strike a foe', lambda: h.tap(80, 120))
    i = h.L.eval("(function() for i,c in ipairs(S.run.fight.hand) do if c.key=='hart' then return i end end end)()"); cx, cy = 4 + (i - 1) % 4 * 120 + 50, 510 + (i - 1) // 4 * 148 + 60
    h.tap(cx, cy); settle(); c('place an ally', lambda: h.tap(240, 290))
    c('End Turn', lambda: h.tap(400, 432)); c('next step', lambda: h.tap(400, 432)); c('next step again', lambda: h.tap(400, 432))
    return R
a = run(os.path.join(H_, '..', 'build')); b = run(sys.argv[1]) if len(sys.argv) > 1 else {}
for k in a: print('%-28s %8d%s' % (k, a[k], '   before %8d' % b[k] if b else ''))
