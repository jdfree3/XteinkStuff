"""every screen that shows rendered art, in one contact sheet: python3 artshots.py OUT.png"""
import sys
from t import *
from PIL import Image
S=api.S; R=api.R; K=api.K; A=api.A; F=[]
def V(*ms):
    for i,(v,m) in enumerate(ms,1): S.mods[i]=L.table(v,m)
def shot(n): o=draw(); render('/tmp/shots/a_%s.png'%n,o); F.append('/tmp/shots/a_%s.png'%n); assert not A.SP.off,(n,A.SP.why)
def start(seed,shape,starter=1):
    api.PG._reset(); api.build(seed); S.ship=[s for s in S.ships.values() if s.shape==shape][0]; S.hired=L.table(1,2); S.starter=starter; S.mods=None; R.start(S); S.started=True; S.parts=4; S.note=None; S.pop=None
MK2=[(1,2)]*6; TOP=[(2,3),(2,2),(2,3),(2,3),(2,2),(2,3)]
api.build(7); S.screen='ship'; S.hired=L.table(1,2); S.mods=None; shot('launch')
S.screen='home'; shot('home')
def port(kind,fac,extra,shape,ms,n):
    start(11,shape); V(*ms); p=S.map.sys[S.loc]; p.kind=kind; p.faction=fac; p.extra=extra; S.screen='port'; S.cr=640; shot(n)
k=0
LO=[[(1,1)]+[(0,1)]*5, MK2, TOP, [(1,2),(1,1),(1,1),(0,1),(0,1),(0,1)]]
for kind in('hub','town','rock'):
    for fac in(1,2,3): port(kind,fac,None,1+k%3,LO[k%4],'%s%d'%(kind,fac)); k+=1
port('rock',2,1,1,TOP,'gate'); port('town',2,2,2,MK2,'settle'); port('rock',3,3,3,LO[3],'cache')
start(7,1); V(*TOP); S.screen='status'; S.ysel=1; shot('status')
start(7,2); V(*MK2); S.screen='status'; S.ysel=2; shot('status2')
def ev(kind,shape,ms):
    start(9,shape); V(*ms); S.cargo[3]=8; S.fl=L.eval("{from=1,to=2,dep=1,jumps=2,pos=50,risk=3,cost=5,lane='plain'}"); S.ev=L.eval("{stage='choose'}"); S.ev.ev=R.make_event(S,kind,1,5); S.screen='event'; shot('ev_'+kind)
for i,q in enumerate(('raid','patrol','wreck','storm')): ev(q,1+i%3,[MK2,TOP,LO[3],MK2][i])
start(9,3); V(*TOP); S.fl=L.eval("{from=1,to=2,dep=1,jumps=2,pos=100,risk=3,cost=5,lane='plain'}"); S.screen='flight'; shot('flight')
def fight(en,shape,ms,fx,done=None):
    start(7,shape); V(*ms); K.start(S,L.table(kind='raid',diff=8)); cb=S.cb; cb.en=en; cb.eh=K.ENEMIES[en].hull-8; cb.es=K.ENEMIES[en].sh; cb.sh=4; cb.round=3; cb.fx=L.table(**fx) if fx else None; S.screen='combat'
    if done: cb.done=done
    shot('c%d%s'%(en,done or ''))
fight(1,1,MK2,dict(s=1,k=1,h=1,d=5,a=0,c=1)); fight(2,2,MK2,None); fight(3,3,TOP,dict(s=2,k=1,h=1,d=3,a=0,c=0)); fight(4,1,TOP,None)
start(7,1); S.cb=None; V(*MK2); S.screen='cantina'; shot('cantina')
for art,n in(('cantina','ep_cantina'),('gate','ep_gate'),('settlement','ep_settle'),('port','ep_port')):
    e=[e for e in R.EP.values() if e.art==art][0]; start(9,1); V(*TOP); S.ep=L.table(id=e.id,stage='choose',page=1,who=1); S.screen='episode'; shot(n)
W=480; n=len(F); c=8; im=Image.new('L',(c*(W+10),((n+c-1)//c)*810),128)
for i,f in enumerate(F): im.paste(Image.open(f).convert('L'),(i%c*(W+10),i//c*810))
im.save(sys.argv[1] if len(sys.argv)>1 else '/tmp/shots/art.png'); print(n,'screens')
