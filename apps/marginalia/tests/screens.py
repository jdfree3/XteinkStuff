"""Stages the main screens on the real build and saves them as PNG:
python3 apps/marginalia/tests/screens.py [OUTDIR]. Fails on any error drawn, a picture that could not be read,
or a frame over 1000 draw commands."""
import os, sys
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, '..', '..', '..', 'tools'))
from harness import Harness
B = os.path.join(H_, '..', 'build'); O = (sys.argv[1] if len(sys.argv) > 1 else '/tmp/mscreens').rstrip('/') + '/'; os.makedirs(O, exist_ok=True)
bad=[]; N=0
def shot(h,n):
    c=h.render(O+n+'.png')
    e=h.L.eval('tostring(__TEST.api.err())'); f=h.L.eval('__TEST.api.L.read_fail')
    if e!='nil' or f or c>1000: bad.append((n,c,e,f))
    global N; N+=1
def new(hero='thistle',ink='lamp',seed=7):
    h=Harness(B); h.draw(); h.L.execute("""A=__TEST.api; S=A.S; D=A.D; Run=A.Run; D.AMBUSH=0; S.pick_hero,S.pick_ink='%s','%s'; S.screen='run'; A.RU.new_run('%s','%s',%d); S.run.phase='map'
    function deck(...) local X=S.run; X.deck={} for i,k in ipairs({...}) do local up=k:sub(-1)=='+'; if up then k=k:sub(1,-2) end X.deck[i]={key=k,up=up} end end
    function go(t,floor) local X=S.run; if floor then for _,id in ipairs(X.map.order) do if X.map.nodes[id].f==floor then X.at=id end end X.floor=floor end
      local ids={} for id in pairs(Run.reachable(X)) do ids[#ids+1]=id end table.sort(ids,function(a,b) return tostring(a)<tostring(b) end)
      if ids[1]~='boss' then X.map.nodes[ids[1]].t=t end Run.enter(X,ids[1]); S.fight=X.phase=='combat' and X.fight or nil end
    function fight(foes,hand,allies,ink) for _,L in ipairs({D.ENCOUNTERS,D.ELITES}) do for _,e in ipairs(L) do e.foes=foes end end end
    function table_(hand,allies,ink) local F=S.run.fight; F.hand={} F.hero.ink=40; local n=0
      for l=1,3 do local k=allies[l]; if k then n=n+1; F.hand[#F.hand+1]={id=950+l,key=k,up=false}; A.C.play(F,#F.hand,l) end end
      F.hand={} for i,k in ipairs(hand) do F.hand[i]={id=900+i,key=k,up=false} end F.hero.ink=ink or 4; F.res=nil; S.sel=nil end"""%(hero,ink,hero,ink,seed)); return h
h=Harness(B); h.draw(); shot(h,'title')
h.L.execute("__TEST.api.S.screen='heroes'; __TEST.api.S.pick_hero='gloss'"); shot(h,'heroes')
h=new(seed=5); h.L.execute("S.run.phase='cleared'; S.run.second=false; S.rv={kind='inks',ink=__TEST.api.Run.ink_offer(S.run)[1]}"); shot(h,'inks')
for i,(k,v) in enumerate((('pulpit',1),('toll',1),('pulpit',3),('toll',2))):
    h=new(seed=5); h.L.execute("local X=S.run; X.second=false; D.set_hero(X.hero,false); X.volume=%d; X.phase='event'; X.event={key='%s',stage='choose'}"%(v,k)); shot(h,'note_%s_%d'%(k,v))
    h.L.execute("Run.choose(S.run,D.EVENTS[S.run.event.key].choices[2][3]); S.fight=S.run.fight"); shot(h,'note_%s_%d_fight'%(k,v))
    h.L.execute("S.view={kind='foe',lane=%d}"%(2 if k=='pulpit' else 1)); shot(h,'note_%s_%d_foe'%(k,v))
h=new(seed=5); h.L.execute("S.run.phase='chest'; S.run.chest={relic='wyrm_tooth'}"); shot(h,'chest'); h.L.execute("S.run.chest.taken=true"); shot(h,'chest_taken')
h=new(seed=11); h.L.execute("S.run.boss='gryphon'"); shot(h,'map')
h.L.execute("fight({'margin_snail','pipe_monkey','hooded_hare'}); go('S',2); table_({'strike','parry','hedgehog','warren','hart','wasp'},{'kit',false,'badger'},4); S.run.fight.vials={'vermilion','gall'}"); shot(h,'fight')
h.L.execute("S.view={kind='card',card={id=1,key='hart',up=false}}"); shot(h,'card')
h.L.execute("S.view=nil; S.run.fight=nil; S.fight=nil; S.run.phase='map'; fight({'snail_squire','hedge_knight',false}); go('E',4); table_({'strike','raven','parry','old_oak','wasp'},{'hedgehog','great_stag',false},3)"); shot(h,'elite')
h.L.execute("local F=S.run.fight; for l=1,3 do F.foes[l]=false end F.over='win'"); h.draw(); h.draw(); h.L.execute("S.run.reward.cards={'great_stag','raven','drake'}"); shot(h,'reward')
h=new(seed=5); h.L.execute("S.run.hp=52; go('C',3)"); shot(h,'candle')
h=new(seed=5); h.L.execute("""S.run.leaf=310; go('P',3); local c=S.run.shop.cards; for i,k in ipairs({'old_oak','warren','raven','long_night','lantern'}) do c[i].key=k end"""); shot(h,'pedlar')
h=new(seed=5); h.L.execute("deck('strike','strike','strike','strike+','parry','parry','parry+','hedgehog','wasp','hart','warren','badger','raven','long_night','great_stag','candle'); S.rv=nil"); h.draw(); h.tap(460,16); h.draw(); h.tap(240,281); shot(h,'deck')
h=new(seed=5); h.L.execute("S.run.boss='gryphon'; go('B',S.run.map.floors); S.view={kind='foe',lane=2}"); shot(h,'boss_intro')
h.L.execute("S.view=nil; table_({'strike','warren','parry','hart','long_night'},{'badger','old_oak','raven'},4)"); shot(h,'boss')
h.L.execute("S.view={kind='hero'}"); shot(h,'hero')
h=new('cinnabar','gall',9); h.L.execute("S.run.volume=2; fight({'manticore_cub','blemmye','cloister_shade'}); go('S',2); table_({'bonfire','strike','rat_clerk','lectern','red_imp'},{'hart',false,'ash_wyrm'},5)"); shot(h,'vol2')
h=new('scraper','gilt',9); h.L.execute("""S.run.volume=3; S.run.boss='blot'; go('B',S.run.map.floors); S.view=nil; table_({'long_night','cathedral','raven','strike','reliquary_guard'},{'squire','reliquary_guard','raven'},5)"""); shot(h,'blot')
h=new('gloss','verm',4); h.L.execute("S.run.volume=2; fight({'corrector',false,'ink_hound'}); go('E',4); table_({'unwrite','rubric','quill_jab','riddle','codex'},{'owl_scribe','phoenix','scholar'},2); local F=S.run.fight; F.fallen={foe={[2]=1},ally={}}"); shot(h,'fallen')
h=new('escargot','verd',4); h.L.execute("S.run.volume=3; S.run.boss='wyvern_twins'; go('B',S.run.map.floors); S.view=nil; table_({'gilt_edge','halo','moss','oath'},{'fox_cub','boar','gilt_lion'},3)"); shot(h,'wyvern')
h.L.execute("S.view={kind='foe',lane=1}"); shot(h,'wyvern_view')
h=new('escargot','verd',4); h.L.execute("S.run.volume=2; S.run.boss='leviathan'; go('B',S.run.map.floors); S.view=nil; table_({'heraldry','sun_disk','bloom','nettle','stampede','wild_hunt','burrow','bastion'},{'briar_hedge',false,'gargoyle'},3)"); shot(h,'leviathan')
h=Harness(B); h.draw(); A_="local S=__TEST.api.S; "
h.L.execute(A_+"S.screen='test'"); h.draw(); shot(h,'test')
h.L.execute(A_+"S.screen='settings'"); shot(h,'settings')
h.L.execute(A_+"S.screen='encounters'"); shot(h,'encounters')
h.L.execute(A_+"S.screen='gallery'"); 
for i in range(1,60):
    h.L.execute(A_+'S.gpage=%d'%i); h.draw()
    if h.L.eval('__TEST.api.S.gpage')!=i: break
    shot(h,'gallery_%02d'%i)
h.L.execute(A_+"S.gcard='phoenix'"); shot(h,'gallery_card')
print('%d screens, ' % N, 'all ok' if not bad else bad[:6]); sys.exit(bool(bad))
