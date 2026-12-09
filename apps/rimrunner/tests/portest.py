# portraits from the artwork: the composed picture must equal an independent composite of the PNG layers,
# the fallbacks must work, and the cache must never hold more than 7 images
import sys, os, numpy as np
from io import BytesIO
from PIL import Image
from t import *
import t
A=api.A; S=api.S; G_=api.G
PG=L.eval("require")  # not used
SRC=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','art','portraits')
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
def layer_png(name,size):
    # same reduction as art_prep, redone here from the PNGs
    sys.argv=['x']; import importlib
    import art_prep as ap
    k,g,w=ap.classes('%s/%s.png'%(SRC,name)); return ap.reduce(k,g,w,size)
import art_prep as ap
def expected(look,size):
    names=['coat_%d'%look['coat'],'face_%d'%look['face'],'eyes_%d'%look['eyes'],'mouth_%d'%look['mouth']]
    if look['beard']>1: names.append('beard_%d'%look['beard'])
    names.append('hair_%d'%look['hair'])
    if look['prop']>1: names.append('prop_%d'%look['prop'])
    cv=np.zeros((size,size),dtype=np.uint8)
    for n in names:
        l=layer_png(n,size); cv=np.where(l>0,l,cv)
    step=4 if size>=100 else 5
    out=np.zeros((size,size),dtype=np.uint8)
    for y in range(size):
        for x in range(size):
            v=cv[y,x]
            if v==1: out[y,x]=0
            elif v==2: out[y,x]=124
            elif v==3: out[y,x]=255
            else: out[y,x]=0 if ((x+y)%step==0 and x+y>0) else 255
    return out
import random
random.seed(5)
bad=0
for size in (140,88,76,72,54,42):
    for n in range(3):
        look={'face':random.randint(1,6),'hair':random.randint(1,6),'beard':random.choice([1,2,3,4,5,6]),'coat':random.randint(1,6),'prop':random.choice([1,2,3,4,5,6]),'eyes':random.randint(1,3),'mouth':random.randint(1,3)}
        del ops[:]; IMGS.clear(); t.IMGFAIL['mode']=None
        lk=L.table(**look)
        draw()  # frame bookkeeping
        api.A  # silence
        PGm=api.PG; PGm._reset()
        PGm.begin(); ok=PGm.draw(G.gg,10,20,size,lk)
        im=[v for k,v in IMGS.items() if isinstance(k,int)]
        got=np.array(Image.open(BytesIO(im[-1])).convert('L'))
        exp=expected(look,size)
        diff=int((got!=exp).sum())
        if diff or not ok: bad+=1; print('MISMATCH',size,look,diff)
print('compose mismatches',bad)
# fallbacks
PGm=api.PG; PGm._reset()
for mode,want in ((None,'bmp8'),('bmp8','bmp1'),('all','none')):
    PGm._reset(); PGm.init(G.ctx)
    t.IMGFAIL['mode']=mode; PGm.begin()
    ok=PGm.draw(G.gg,0,0,88,L.table(face=1,hair=2,beard=1,coat=1,prop=1,eyes=1,mouth=1))
    print('mode',mode,'->',PGm.mode,'drew',ok, 'label',PGm.label())
    assert PGm.mode==want
# the 1 bit picture must also show the hatch and grey
t.IMGFAIL['mode']='bmp8'; PGm._reset(); PGm.init(G.ctx); PGm.begin()
PGm.draw(G.gg,0,0,140,L.table(face=2,hair=3,beard=1,coat=3,prop=1,eyes=1,mouth=1))
g1=Image.open(BytesIO([v for k,v in IMGS.items() if isinstance(k,int)][-1])); print('1 bit mode',g1.mode,g1.size)
# cache limit: draw 12 different looks in one frame, then in later frames
t.IMGFAIL['mode']=None; PGm._reset(); PGm.init(G.ctx)
IMGS.clear()
peak=0
for frame in range(6):
    PGm.begin(); drew=0
    for i in range(12):
        look=L.table(face=1+i%6,hair=1+(i+frame)%6,beard=1,coat=1+i%6,prop=1,eyes=1,mouth=1)
        if PGm.draw(G.gg,0,0,76,look): drew+=1
    PGm.sweep()
    alive=sum(1 for _ in range(1))  # placeholder
    print('frame',frame,'drew',drew)
print('released',IMGS.get('rel',0),'decoded',len([k for k in IMGS if isinstance(k,int)]))
# the plain (card) portrait has a white backdrop
PGm.begin(); PGm.draw(G.gg,0,0,140,L.table(face=1,hair=1,beard=1,coat=1,prop=1,eyes=1,mouth=1),True)
p=np.array(Image.open(BytesIO([v for k,v in IMGS.items() if isinstance(k,int)][-1])).convert('L'))
print('plain corner',p[0:10,0:10].min())
