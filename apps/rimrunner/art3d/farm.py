from models import *; from shoot import shoot
import os,sys
A={i:(1,2) for i in range(1,7)}; B={1:(2,3),2:(2,2),3:(2,3),4:(2,3),5:(2,2),6:(2,3)}; START={1:(1,1)}
FULL1={i:(1,3) for i in range(1,7)}
only=sys.argv[1] if len(sys.argv)>1 else ''
def go(n,f,*a,**k):
    if only and only not in n: return
    reset(); f(); shoot('out/'+n,*a,**k)
FR=(32,20)
for h in(1,2,3) if only.startswith("mock") else ():
    for nm,ld in(('bare',{}),('a',A),('b',B)): go('ship%d_%s'%(h,nm),lambda:ship(h,ld),*FR,fit=(300,150))
    go('big%d'%h,lambda:ship(h,{1:A,2:FULL1,3:B}[h]),*FR,fit=(456,232),pad=10)
# growth story on one hull
steps=[{1:(1,1)},{1:(1,1),2:(1,1)},{1:(1,2),2:(1,1),3:(1,1)},{1:(1,2),2:(1,2),3:(1,2),4:(1,1),5:(1,1)},{i:(1,3) for i in range(1,7)}]
for i,s in enumerate(steps): go('grow%d'%i,lambda:ship(1,s),*FR,ppu=5.2)
for nm,ld in(('a',A),('b',B)): go('cmb_%s'%nm,lambda:ship(1,ld),*FR,fit=(190,124),pad=3)
go('cmb_bul',lambda:ship(2,A),*FR,fit=(190,124),pad=3); go('cmb_run',lambda:ship(3,B),*FR,fit=(190,124),pad=3)
for i,e in enumerate(ENEMY):
    go('enemy%d'%(i+1),e,32,20,fit=(182,120),pad=3,light=(.35,-.75,1.0)); go('enemybig%d'%(i+1),e,32,20,fit=(226,160),pad=6,light=(.35,-.75,1.0))
for s in range(1,7):
    for v in(1,2):
        for m in(1,2,3): go('mod%d%d%d'%(s,v,m),lambda:closeup(s,v,m),(28 if s not in(1,) else -34),22,fit=(126,126),pad=4)
go('mod000',lambda:closeup(1,0,1),28,22,fit=(126,126),pad=4)
for h in(1,2,3): go('launch%d'%h,lambda:ship(h,{1:(1,1)} if h!=2 else {3:(1,1)}),*FR,fit=(440,134),pad=3)
