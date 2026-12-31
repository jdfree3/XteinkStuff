"""preview of the change look page: python3 restyleshots.py OUT.png"""
import sys, os
from t import *
from PIL import Image
S=api.S; R=api.R; C=api.C; F=[]; os.makedirs('/tmp/shots',exist_ok=True)
K7=('face','hair','beard','coat','prop','eyes','mouth')
def shot(n): render('/tmp/shots/r_%s.png'%n,draw()); F.append('/tmp/shots/r_%s.png'%n)
def look(o,*v):
    for k,x in zip(K7,v): o.look[k]=x
def mid(r): tap(int(r[1]+r[3]/2),int(r[2]+r[4]/2))
def start(sd):
    api.PG._reset(); api.build(sd); S.hired=L.table(1,2); S.starter=1; S.mods=None; R.start(S); S.started=True; S.screen='crew'; S.csel=1; S.pop=None
    look(S.cap,5,15,6,7,1,2,1); look(S.cands[1],1,4,1,6,1,1,1); look(S.cands[2],3,8,1,1,2,1,2)
T=lambda k: C.bar(api.SH(),k)
start(33); S.csel=1; draw(); S.csel=2; shot('1'); mid(T('triple').main); shot('2'); look(S.cands[1],1,12,9,9,10,1,1); S.restyled[1]=True; shot('3')
mid(T('pair').back); S.csel=1; shot('4')
S.csel=1; mid(T('triple').main); shot('5')
start(21); S.csel=3; mid(T('triple').main); shot('6')
im=Image.new('L',(3*500+20,2*820+20),150)
for i,f in enumerate(F): im.paste(Image.open(f).convert('L'),(20+i%3*500,20+i//3*820))
im.save(sys.argv[1]); print(im.size,api.A.SP.why)
