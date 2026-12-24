"""screens with portraits, as a preview sheet: python3 faceshots.py OUT.png"""
import sys, os
from t import *
from PIL import Image
S=api.S; R=api.R; F=[]; os.makedirs('/tmp/shots',exist_ok=True)
def shot(n): render('/tmp/shots/f_%s.png'%n,draw()); F.append('/tmp/shots/f_%s.png'%n)
K7=('face','hair','beard','coat','prop','eyes','mouth')
def look(o,*v):
    for k,x in zip(K7,v): o.look[k]=x
def start(sd):
    api.PG._reset(); api.build(sd); S.hired=L.table(1,2); S.starter=1; S.mods=None; R.start(S); S.started=True
    look(S.cap,5,15,11,7,7,2,1); 
    ms=[m for m in S.crew.values()] if S.crew is not None else []
    return ms
api.build(7); look(S.cap,5,15,11,7,7,2,1); S.screen='creator'; shot('creator')
CR=[(3,8,1,8,7,1,1),(4,5,10,7,10,2,1),(6,11,1,10,11,1,2),(2,3,9,9,12,3,1),(5,10,1,4,13,1,1),(1,16,7,11,15,2,3)]
for q,(sd,a,b,c) in enumerate(((7,2,3,4),(33,3,4,2))):
    start(sd)
    for i,m in enumerate(S.cands.values()): look(m,*CR[(i+q)%6])
    S.fl=L.eval("{from=1,to=2,dep=1,jumps=2,pos=50,risk=3,cost=5,lane='plain'}"); S.story=L.table(kind='vignette',a=a,b=b,c=c,jumps=2,lane='plain',page=1,ret='port'); S.screen='story'; shot('story%d'%sd)
api.build(7)
for i,m in enumerate(S.cands.values()): look(m,*CR[i%6])
S.hired=L.table(1); S.screen='pick'; shot('pick'); start(33)
for i,m in enumerate(S.cands.values()): look(m,*CR[(i+1)%6])
S.story=None; S.fl=None; S.screen='crew'; shot('crew'); S.screen='cantina'; shot('cantina')
im=Image.new('L',(3*500+20,2*820+20),150)
for i,f in enumerate(F): im.paste(Image.open(f).convert('L'),(20+i%3*500,20+i//3*820))
im.save(sys.argv[1] if len(sys.argv)>1 else '/tmp/shots/faces.png'); print(im.size,api.A.SP.why)
