"""the change look page: applying, undo, saving, old saves, and the cost of its taps"""
import random
from t import *
S=api.S; R=api.R; C=api.C; G=L.globals(); K=('face','hair','beard','coat','prop','eyes','mouth')
L.execute('COST=0 function hook_on() COST=0 debug.sethook(function() COST=COST+100 end,"",100) end function hook_off() debug.sethook() return COST end')
lk=lambda o: tuple(o.look[k] for k in K)
def mid(r): tap(int(r[1]+r[3]/2),int(r[2]+r[4]/2))
def start(sd,looks=None):
    api.build(sd,looks); S.hired=L.table(1,2); S.starter=1; S.mods=None; R.start(S); S.started=True; S.screen='crew'; S.pop=None; S.story=None; S.ev=None; S.csel=1
bad=0
def ok(name,v):
    global bad
    if not v: bad+=1; print('FAILED',name)
random.seed(4)
for sd in range(1,40):
    start(sd,1 if sd%3==0 else None); T=C.bar(api.SH(),'triple'); P=C.bar(api.SH(),'pair'); draw()
    base=[lk(c) for c in S.cands.values()]; cap=lk(S.cap); seen=[(m.name,tuple(m.stats.values())) for m in R.party(S).values()]
    slot=random.randint(1,3); tap(200,122+(slot-1)*88+30); mid(T.main); ok('open',S.screen=='look'); draw()
    who=S.cap if slot==1 else S.cands[S.hired[slot-1]]; a=lk(who)
    tap(230,280); draw(); ok('one step',sum(x!=y for x,y in zip(a,lk(who)))==1)
    mid(P.main); draw(); ok('undo',lk(who)==a)
    tap(357,430); draw(); tap(460,280); draw(); b=lk(who); ok('changed',b!=a)
    mid(P.back); ok('back',S.screen=='crew')
    api.save(); ok('load',api.load()); who=S.cap if slot==1 else S.cands[S.hired[slot-1]]
    ok('kept after reload',lk(who)==b)
    now=[lk(c) for c in S.cands.values()]; ok('others untouched',all(x==y for i,(x,y) in enumerate(zip(base,now)) if slot==1 or i!=S.hired[slot-1]-1) and (slot==1 or lk(S.cap)==cap))
    ok('nothing else changed',seen==[(m.name,tuple(m.stats.values())) for m in R.party(S).values()])
    api.save(); api.load(); ok('kept again',lk(S.cap if slot==1 else S.cands[S.hired[slot-1]])==b)
start(9); S.csel=2; mid(C.bar(api.SH(),'triple').main); w=[]
who=S.cands[1]
for i in range(400):
    for k,n in zip(K,(6,16,11,11,16,3,3)): who.look[k]=random.randint(1,n)
    draw(); G.hook_on(); G.on_input(G.ctx,L.table(type='pointer',phase='up',gesture='tap',x=200,y=330)); G.on_draw(G.ctx,G.gg); w.append((int(G.hook_off()),lk(who)))
w.sort(); print('steps for a change: median',w[200][0],'worst',w[-2:])
print('problems',bad)
