# portraits from the rendered layers: the composed picture must equal an independent stack of the layers
# (art3d/ptstack.py, needs art3d/out/pt_*.pkl), mirrored pictures must be the exact mirror, and the
# fallbacks must work.  python3 portest.py
import sys, os, random, numpy as np
from io import BytesIO
from PIL import Image
from t import *
import t
H=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','art3d'); sys.path.insert(0,H); os.chdir(H)
import ptstack as T
PG=api.PG; random.seed(5); bad=0; worst=0
def pic(lk,size,flip=False):
    IMGS.clear(); PG._reset(); PG.init(G.ctx); PG.begin(); s0=[0]
    L.execute('STEPS=0 debug.sethook(function() STEPS=STEPS+100 end,"",100)'); ok=PG.draw(G.gg,0,0,size,L.table(**lk),False,flip); L.execute('debug.sethook()')
    im=[v for k,v in IMGS.items() if isinstance(k,int)]; return ok,np.array(Image.open(BytesIO(im[-1])).convert('L')),L.eval('STEPS')
top={}
for size in (140,88,76,72,54,42):
    for n in range(40):
        lk=dict(face=random.randint(1,6),hair=random.randint(1,16),beard=random.randint(1,11),coat=random.randint(1,11),prop=random.randint(1,16),eyes=random.randint(1,3),mouth=random.randint(1,3))
        for fl in (False,True):
            ok,got,st=pic(lk,size,fl); top[size]=max(top.get(size,0),st); exp=T.rgb[T.stack(size,step=6,flip=fl,**lk)].copy(); exp[0,-1 if fl else 0]=got[0,-1 if fl else 0]
            if not ok or (got!=exp).any(): bad+=1; print('MISMATCH',size,lk,fl,int((got!=exp).sum()))
print('compose mismatches',bad,'| most steps to build one',top)
for mode in (None,'bmp8','all'):
    PG._reset(); PG.init(G.ctx); t.IMGFAIL['mode']=mode; PG.begin()
    print('mode',mode,'->','drew',PG.draw(G.gg,0,0,88,L.table(face=1,hair=2,beard=1,coat=1,prop=1,eyes=1,mouth=1)),PG.mode,PG.label())
t.IMGFAIL['mode']=None
