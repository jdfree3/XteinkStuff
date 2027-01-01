"""Lua steps of the common taps (docs/workflow.md, step 7: at most 150,000 for a tap within a screen).
python3 apps/marginalia/tests/cost.py [other build folder to compare with]"""
import os, sys
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, '..', '..', '..', 'tools'))
from harness import Harness
def run(build):
    R = {}; h = Harness(build); E = h.L.execute
    def settle():
        h.draw(); h.wait(1200 if h.L.eval('__TEST.api.S.fight and __TEST.api.S.fight.res and true')  else 9000); h.L.execute('local f = __TEST.api.U.flush if f then f() end')                   # what is put off runs here: saves, cards painted ahead. No step of a turn
    def c(n, act): R[n] = h.cost(act); settle()
    c('open the menu, first time', None)
    c('Begin a Run', lambda: h.tap(240, 475))
    c('pick a hero, first time', lambda: h.tap(150, 90)); c('pick a hero again', lambda: h.tap(50, 90))
    E("""A=__TEST.api; S=A.S; D=A.D; Run=A.Run; D.AMBUSH=0; S.pick_hero,S.pick_ink='thistle','lamp'; S.screen='run'; A.RU.new_run('thistle','lamp',7)""")
    if h.L.eval('S.run.phase') == 'chapter': c('open a chapter heading', None); E("S.run.phase='map'")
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
    if h.L.eval('A.LB') is None: return R
    # a boss behind its lanes, then the Unwriter on the fourth turn of the page coming undone (0.13.0)
    if h.L.eval('D.BOSS.blot.foes[4]'):
        for nm, un in (('boss', False), ('undone', True)):
            E('''local X=S.run; X.phase='combat'; X.fight=A.C.new({deck=D.starter('verd','lamp'),foes=D.BOSS.%s.foes,seed=5,kind='boss',name='b',hero_key='thistle',vials=X.vials,relics={}}); S.fight=X.fight; S.view=nil; S.sel=nil
              local F=X.fight; F.hero.ink=40; F.hand={}; for l,k in pairs({[1]='kit',[3]='badger'}) do F.hand[1]={id=950+l,key=k,up=false}; A.C.play(F,1,l) end
              F.hand={}; for i,k in ipairs({'strike','parry','hedgehog','warren','hart','wasp','bramble'}) do F.hand[i]={id=900+i,key=k,up=false} end; F.hero.ink=9''' % ('blot' if un else 'reynard'))
            if un: E('''local F=S.fight; F.foes[2]=false; F.foes[4].hp=1; A.C.play(F,1,4); local hand=F.hand; A.C.end_turn(F); F.hand=hand; F.pending=nil; table.insert(F.hand,1,{id=901,key='strike'}); F.hero.ink=9; F.undone=F.turn-4; F.hero.hp=70''')
            c(nm + ': open the fight', None)
            c(nm + ': select a card', lambda: h.tap(60, 580)); c(nm + ': select another', lambda: h.tap(180, 580)); h.tap(60, 580); settle()
            c(nm + ': Strike a minion', lambda: h.tap(80, 190))
            i = h.L.eval("(function() for i,c in ipairs(S.fight.hand) do if c.key=='hart' then return i end end end)()"); h.tap(4 + (i - 1) % 4 * 120 + 50, 510 + (i - 1) // 4 * 148 + 60); settle()
            c(nm + ': place an ally', lambda: h.tap(240, 310)); c(nm + ': End Turn', lambda: h.tap(400, 432)); c(nm + ': next step', lambda: h.tap(400, 432)); c(nm + ': next step again', lambda: h.tap(400, 432))
    E("S.run=nil; S.fight=nil; S.view=nil; S.screen='library'; S.lib=nil; M=A.M; local t=M.get(); for k in pairs(D.CARDS) do t.cards[k]=true end for k in pairs(D.FOES) do t.foes[k]=true end for k in pairs(D.RELICS) do t.relics[k]=true end for k in pairs(M.CHD) do t.ch[k]=true end")
    c('open the Library', None); c('open its cards', lambda: h.tap(240, 340)); c('next page of cards', lambda: h.tap(395, 757)); c('back a page', lambda: h.tap(80, 757))
    E("S.lib={page='foes',n=1}"); c('open the Bestiary', None); c('read a foe', lambda: h.tap(60, 130)); c('close the foe', lambda: h.tap(240, 757))
    E("S.lib={page='heroes',n=1}"); c('open a hero page', None); E("S.lib={page='relics',n=1}"); c('open the relics', None)
    E("S.screen='challenges'"); c('open the challenges', None); c('switch one on', lambda: h.tap(240, 120)); c('switch another on', lambda: h.tap(240, 180))
    E("S.screen='run'; A.RU.new_run('thistle','lamp',7); S.run.phase='event'; S.run.event={key='court',stage='choose'}"); c('open a Marginal Note', None); c('take a choice', lambda: h.tap(240, 380))
    E("S.run.phase='won'; S.endpage='score'"); c('open the results', None)
    E("S.run.phase='reward'; S.run.reward={title='Victory',lines={},leaf=17,vial='gall',cards={'archangel','bramble','hart'},stood={'hedgehog','squire'}}; S.rsel=nil"); c('open a reward', None)
    c('choose a card', lambda: h.tap(240, 330)); c('choose another', lambda: h.tap(80, 330))
    E("Run.fill_pedlar=Run.fill_pedlar; S.rsel=nil; S.run.phase='map'; for id,n in pairs(S.run.map.nodes) do n.t='P' end for id in pairs(Run.reachable(S.run)) do if id~='boss' then Run.enter(S.run,id) break end end"); c('open the shop', None)
    c('choose a ware', lambda: h.tap(75, 240)); c('choose another ware', lambda: h.tap(240, 240)); c('choose a relic', lambda: h.tap(40, 535))
    return R
a = run(os.path.join(H_, '..', 'build')); b = run(sys.argv[1]) if len(sys.argv) > 1 else {}
for k in a: print('%-28s %8d%s' % (k, a[k], '   before %8d' % b[k] if k in b else ''))
