"""No words over other words, over an edge of the page or under a button, on every page with text that varies: all heroes, every
relic as a reward, in the chest and in the shop, every Marginal Note, every chapter and ending, the Library. Looks at the
ink of each line in the layer's queue. python3 apps/marginalia/tests/layout.py"""
import os, sys
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, '..', '..', '..', 'tools'))
from harness import Harness
h = Harness(os.path.join(H_, '..', 'build')); h.draw(); E, ev = h.L.execute, h.L.eval
E("""A=__TEST.api; S=A.S; D=A.D; Run=A.Run; M=A.M; L=A.L; D.AMBUSH=0; M.open_all()
local function up(f,n) for i=1,80 do local k,v=debug.getupvalue(f,i) if k==n then return v end if not k then return end end end
RUNS={}; local text=L.text; local stamp=L.stamp; local depth=0
L.stamp=function(n,x,y,w,hh,fn) depth=depth+1; stamp(n,x,y,w,hh,fn); depth=depth-1
  if n:sub(1,1)=='b' or n:sub(1,3)=='tag' or n:sub(1,4)=='card' or n:sub(1,5)=='large' then
    local o=tonumber(n:match('/(%d+)$')) or 0; RUNS[#RUNS+1]={x+o,y+3,w-o-7,hh-6,'['..n..']',true} end end
L.text=function(x,y,s,size,o) local w=text(x,y,s,size,o)
  if depth==0 and s~='' then local a,b,t,u=L.ink(s,size,o and o.bold,o and o.tight)
    if o and o.align=='center' then x=x+((o.w or 0)-w)//2 elseif o and o.align=='right' then x=x+(o.w or 0)-w end
    RUNS[#RUNS+1]={x+a,y+t,b-a+1,u-t+1,s} end return w end
function CHECK() local out={}
  for i,r in ipairs(RUNS) do if not r[6] then
    if r[1]<2 or r[1]+r[3]>478 or r[2]<0 or r[2]+r[4]>798 then out[#out+1]='off the page: '..r[5] end
    for j,q in ipairs(RUNS) do if j~=i and (q[6] or j>i) then
      local ox=math.min(r[1]+r[3],q[1]+q[3])-math.max(r[1],q[1]); local oy=math.min(r[2]+r[4],q[2]+q[4])-math.max(r[2],q[2])
      if ox>1 and oy>(q[6] and 1 or 2) and (q[6] or ox*oy>12) then out[#out+1]=r[5]..' / '..q[5]..' '..ox..'x'..oy end end end
  end end
  return table.concat(out,' ; ') end""")
bad, n = {}, 0
def look(name):
    global n
    E('RUNS={}'); h.draw(); n += 1; e = ev('tostring(A.err())'); r = ev('CHECK()')
    if e != 'nil' or r: bad[name] = e if e != 'nil' else r
def keys(t): return sorted(ev('(function() local o={} for k in pairs(%s) do o[#o+1]=tostring(k) end return o end)()' % t).values())
heroes, relics, events, cards, vials = keys('D.HEROES'), keys('D.RELICS'), keys('D.EVENTS'), keys('D.CARDS'), keys('D.VIALS')
look('title'); E("S.screen='heroes'")
for k in heroes: E("S.pick_hero='%s'" % k); look('hero ' + k)
E("S.screen='run'; A.RU.new_run('thistle','lamp',7); X=S.run")
for k in heroes:
    for seed in range(1, 9):
        for sel in (1, 2): E("X.hero='%s'; X.second=false; D.set_hero(X.hero,false); X.seed=%d; X.phase='cleared'; S.rv={kind='inks',ink=%s}" % (k, seed, 'nil' if seed == 1 else 'Run.ink_offer(X)[%d]' % sel)); look('inks %s %d %d' % (k, seed, sel))
    E("S.rv=nil"); look('cleared ' + k)
for k in heroes:
    for v in (1, 2, 3): E("X.hero='%s'; X.second=D.HEROES['%s'].ink=='verd' and 'gilt' or 'verd'; D.set_hero(X.hero,X.second); X.volume=%d; X.phase='chapter'" % (k, k, v)); look('chapter %s %d' % (k, v))
E("X.volume=1; X.hero='thistle'; X.second='lamp'; D.set_hero('thistle','lamp')")
boss = [k for k in relics if ev("D.RELICS['%s'].rar" % k) == 'b']; other = [k for k in relics if k not in boss]
pool = [k for k in cards if ev("D.CARDS['%s'].rar" % k) in 'cur' and ev("D.CARDS['%s'].type" % k) != 'curse']
for i, k in enumerate(other):
    c = [pool[(i * 5 + j * 37) % len(pool)] for j in range(4)]
    for sel in ('nil', '1'):
        E("X.phase='reward'; X.vials={}; X.reward={title='Victory',lines={'The Pressed Flower heals 5.','Found in the fight: 12 leaf.'},leaf=17,vial='%s',relic='%s',cards={'%s'}}; S.rsel=%s" % (vials[i % len(vials)], k, "','".join(c[:3]), sel)); look('reward %s %s' % (k, sel))
    E("X.reward={title='Victory',lines={},leaf=17,vial='%s',cards={'%s'},redraw=true,stood={'hedgehog','squire','banner_bearer'}}; S.rsel=2" % (vials[i % len(vials)], "','".join(c))); look('redraw %s' % c)
    E("X.reward={title='Victory',lines={},leaf=17,vial='%s',cards={'%s'},stood={'hedgehog','squire','banner_bearer'}}; S.rsel=2" % (vials[i % len(vials)], "','".join(c[:3]))); look('large %s' % c[:3])
    E("X.phase='chest'; X.chest={relic='%s'}" % k); look('chest ' + k); E("X.chest.taken=true"); look('chest taken ' + k)
for i in range(0, len(boss)): E("X.phase='reward'; X.reward={title='The boss is beaten',lines={'The Pressed Flower heals 5.'},leaf=80,boss_relics={'%s'},cards={'archangel','bramble','hart'}}; S.rsel=1" % "','".join(boss[(i + j) % len(boss)] for j in range(3))); look('boss relics %d' % i)
E("X.phase='map'; for id,nn in pairs(X.map.nodes) do nn.t='P' end for id in pairs(Run.reachable(X)) do if id~='boss' then Run.enter(X,id) break end end")
for i, k in enumerate(pool + other):
    E("X.leaf=%d" % (30 if i % 3 == 0 else 900))
    if k in pool: E("X.shop.cards[%d].key='%s'; S.psel='c%d'" % (i % 5 + 1, k, i % 5 + 1))
    else: E("X.shop.relics[%d].key='%s'; S.psel='r%d'" % (i % 3 + 1, k, i % 3 + 1))
    look('shop ' + k)
for i, k in enumerate(vials): E("X.shop.vials[%d].key='%s'; S.psel='v%d'" % (i % 3 + 1, k, i % 3 + 1)); look('shop vial ' + k)
E("S.psel='remove'"); look('shop remove')
E("X.relics={'%s'}; X.vials={'%s'}" % ("','".join(relics), "','".join(vials[:3])))
for p in range(1, 9): E("S.rv={kind='relics',page=%d}" % p); look('own relics %d' % p)
E("S.rv=nil; X.relics={}; X.leaf=60")
for k in events:
    E("X.phase='event'; X.event={key='%s',stage='choose'}" % k); look('note ' + k)
E("X.ch={short_candles=true}; X.phase='candle'; X.candle={}"); look('candle'); E("X.candle={did={rest=true}}"); look('candle twin'); E("X.no_rest=true; X.candle={}"); look('candle black')
E("X.phase='won'; X.stats.elites=5")
for k in heroes:
    for v in ('gilt', 'verm', 'gall', 'verd', 'lamp'):
        if ev("D.HEROES['%s'].ink" % k) != v: E("X.hero='%s'; X.second='%s'; D.set_hero(X.hero,X.second); X.volume=3; X.floor=15; X.phase='won'; X.result=nil; S.endpage=nil; M.reset({v=1,pages={}}) M.finish(X)" % (k, v)); look('ending %s %s' % (k, v)); E("S.endpage='score'"); look('score %s %s' % (k, v))
E("M.open_all(); M.news={}; X.phase='map'; local t=M.get(); for k in pairs(D.CARDS) do t.cards[k]=true end for k in pairs(D.FOES) do t.foes[k]=true end for k in pairs(D.RELICS) do t.relics[k]=true end for k in pairs(M.CHD) do t.ch[k]=true end")
for p, c in (('relics', 8), ('foes', 3), ('heroes', 5), ('inks', 1), ('cards', 13)):
    for i in range(1, c + 1): E("S.screen='library'; S.lib={page='%s',n=%d}" % (p, i)); look('library %s %d' % (p, i))
for k in keys('D.FOES'): E("S.lib={page='foes',n=1,foe='%s'}" % k); look('bestiary ' + k)
for k in cards:
    E("S.lib={page='cards',n=1,card='%s'}" % k); look('card ' + k)
E("S.screen='challenges'"); look('challenges'); E("S.screen='settings'"); look('settings')
# fights: every practice encounter with each hero in turn, allies and foes full of effects, three digit numbers
allies = [k for k in cards if ev("D.CARDS['%s'].type" % k) == 'ally']
E("S.run=nil; S.rv=nil; S.screen='encounters'; A.U.start_fight(1)"); i = 0
while True:
    i += 1; k = heroes[i % len(heroes)]
    if not ev("(function() D.set_hero('%s', D.HEROES['%s'].ink=='verd' and 'gilt' or 'verd'); local ok=pcall(A.U.start_fight,%d) S.view=nil return ok and S.fight~=nil end)()" % (k, k, i)) or i > 80: break
    look('fight %d' % i)
    E("""local F=S.fight; F.hero.ink=40; F.hand={}; for l=1,3 do F.hand[1]={id=950+l,key=({'%s'})[l],up=false}; pcall(A.C.play,F,1,l) end F.pending=nil
      F.hand={}; for j,q in ipairs({'strike','archangel','bleed_through'}) do F.hand[j]={id=900+j,key=q} end
      F.hero.ward=45; F.hero.faded=12; F.hero.blot=11; F.hero.max=120; F.hero.hp=104; F.hero.ink=10; F.hero.inkmax=10; F.res=nil
      for l=1,3 do local a=F.allies[l]; if a then a.wet=l~=2; a.blot=12; a.atk=12; a.hp=23; a.max=23 end local f=F.foes[l]; if f then f.block=24; f.blot=11; f.faded=2; f.burn=3 end end""" % "','".join(allies[(i * 3 + j) % len(allies)] for j in range(3)))
    look('full fight %d' % i); E("S.sel=2"); look('full fight sel %d' % i); E("S.sel=nil; S.view={kind='hero'}"); look('hero view %d' % i); E("S.view={kind='foe',lane=2}"); look('foe view %d' % i); E("S.view=nil")
for k, v in list(bad.items())[:60]: print('%-34s %s' % (k, v[:260]))
print('%d pages, ' % n, 'all ok' if not bad else '%d FAILED' % len(bad)); sys.exit(bool(bad))
