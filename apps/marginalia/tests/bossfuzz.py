"""Boss fights under random taps (0.13.0): every boss, the Unwriter and the Editor too, with random cards, allies, Vials and powers,
the turns played out step by step, and each fight saved and read back. Fails on any error, a lane out of place or a frame over
900 draw commands. python3 apps/marginalia/tests/bossfuzz.py [fights] [seed]"""
import os, random, sys
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, '..', '..', '..', 'tools'))
from harness import Harness
N = int(sys.argv[1]) if len(sys.argv) > 1 else 40; rnd = random.Random(int(sys.argv[2]) if len(sys.argv) > 2 else 1)
h = Harness(os.path.join(H_, '..', 'build')); E, ev = h.L.execute, h.L.eval; h.draw()
E("""A=__TEST.api; S=A.S; D=A.D; C=A.C; A.M.open_all(); A.U.cfg.manual=true; ser=nil
POOL={}; for k,d in pairs(D.CARDS) do if d.type~='curse' then POOL[#POOL+1]=k end end table.sort(POOL)
function GO(boss,hero,seed,hp) S.view=nil; S.rv=nil; A.RU.new_run(hero,D.HEROES[hero].ink=='lamp' and 'gall' or 'lamp',seed); X=S.run; X.phase='combat'; X.volume=3; X.floor=15; X.vials={'vermilion','green','black'}
  local deck={}; for i=1,24 do deck[i]={key=POOL[(seed*31+i*47)%#POOL+1],up=i%3==0} end
  X.fight=C.new({deck=deck,foes=D.BOSS[boss].foes,seed=seed,kind='boss',name=boss,hero_key=hero,vials=X.vials,relics={},ch=seed%2==0 and {second_author=true} or nil})
  S.fight=X.fight; F=S.fight; F.hero.hp=hp; F.hero.max=hp; for l=1,5 do local f=F.foes[l]; if f then f.hp=math.max(1,f.hp//8) end end end
function CHECKF() if S.fight then F=S.fight end if not F then return end if #F.foes~=5 then return 'foes '..#F.foes end
  for l=1,3 do if F.foes[l] and F.foes[l].boss then return 'a boss in a lane' end end for l=4,5 do if F.foes[l] and not F.foes[l].boss then return 'a minion behind' end end
  if F.over and not (F.over=='win' or F.over=='lose' or F.over=='escape') then return 'over '..tostring(F.over) end end""")
B = ['gryphon', 'reynard', 'questing_beast', 'bestiarist', 'leviathan', 'wyvern_twins', 'blot', 'blot', 'blot']; HE = ['escargot', 'thistle', 'cinnabar', 'gloss', 'scraper']
ends, most, seen = {}, 0, set()
for i in range(N):
    E("GO('%s','%s',%d,%d)" % (B[i % 9], HE[rnd.randrange(5)], i + 11, rnd.choice((90, 900, 900))))
    if i % 9 >= 7: E("F.foes[4].hp=0; F.foes[4].down=true; F.foes[4].intent={k='down'}; F.hero.hp=2000; F.hero.max=2000; F.lost={{key='boar',name='Boar',atk=5,hp=9}}")      # the Unwriter rises on the first turn
    for step in range(320):
        ops = h.draw(); most = max(most, len(ops)); e = ev('tostring(A.err())'); c = ev('CHECKF()')
        if e != 'nil' or c: print('FAILED', B[i % 9], i, step, e, c); sys.exit(1)
        if ev("S.screen ~= 'run' or not S.fight or S.run.phase ~= 'combat'"): break
        k = ev('F.foes[4] and F.foes[4].key'); seen.add(k)
        if i % 9 == 8 and k == 'unwriter' and step > 120 and not ev('F.res and true'): E('for l=1,3 do F.foes[l]=false end if not F.foes[4].down then F.foes[4].hp=1 end')
        if step % 60 == 59 and not ev('F.res and true'): E("A.RU.save(); S.run=nil; S.fight=nil; assert(A.RU.resume()); F=S.fight")
        T = [t for t in ev('A.U.hits()').values() if t.tap and t.y > 37]; r = rnd.random()
        if r < .18: h.press('Next') if ev('F.res and not F.res.summary and true') and any(t.label == 'Next' for t in T) else h.tap(400, 432)
        elif r < .85 and T: t = rnd.choice(T); h.tap(t.x + rnd.randrange(max(1, t.w)), t.y + rnd.randrange(max(1, t.h)))
        else: h.tap(rnd.randrange(480), rnd.randrange(38, 800))
        h.wait(450, draw=False)
    o = ev('F and F.over') or 'still on'; ends[o] = ends.get(o, 0) + 1
print('%d fights' % N, ends, 'bosses seen', sorted(x for x in seen if x), 'most draw commands', most)
print('all ok' if most < 900 else 'FAILED limits'); sys.exit(most >= 900)
