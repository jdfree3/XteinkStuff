"""Inked renders -> app/data/artNN.txt and app/src/artidx.lua. Run after layers.py, farm.py and locales.py.
Every line is 5 hex digits (its own number, a check that seeking works) and REC digits of data.
Pixels are 24 bit groups: plain pictures hold bits (1 white), masked ones hold mask and bits in turn."""
import pickle,numpy as np,ink,random,os
from locsheet import scene
HERE=os.path.dirname(os.path.abspath(__file__)); REC=240; data=[]; idx=[]; seen={}
def ch(a):
    h,w=a.shape; W=(w+23)//24*24; p=np.zeros((h,W),bool); p[:,:w]=a; b=np.packbits(p,axis=1).astype(int); return (b[:,0::3]<<16)|(b[:,1::3]<<8)|b[:,2::3]
def add(name,I,M=None):
    h,w=I.shape
    if M is None: c=ch(I); s=''.join('%06x'%v for v in c.ravel()); e=(0,0,c.shape[1],h,0)
    else:
        if not M.any(): return
        m=ch(M); b=ch(I&M); ys=np.where(m.any(1))[0]; xs=np.where(m.any(0))[0]; y0,y1,x0,x1=ys[0],ys[-1]+1,xs[0],xs[-1]+1
        s=''.join('%06x%06x'%(p,q) for p,q in zip(m[y0:y1,x0:x1].ravel(),b[y0:y1,x0:x1].ravel())); e=(x0,y0,x1-x0,y1-y0,1)
    if s in seen: r,n=seen[s]
    else:
        r=len(data)
        for k in range(0,len(s),REC): data.append('%05x'%len(data)+s[k:k+REC].ljust(REC,'0'))
        n=len(data)-r; seen[s]=(r,n)
    idx.append("%s=%d,%d,%d,%d,%d,%d,%d"%((name,r,n)+tuple(int(v) for v in e)))
PER=120    # records a file: about 30 KB, a size the reader is known to open
def write(data):
    d=HERE+'/../app/data'; os.makedirs(d,exist_ok=True)
    for f in range(0,len(data),PER): open(d+'/art%02d.txt'%(f//PER),'w').write('\n'.join(data[f:f+PER])+'\n')
ext=[]
for H in(1,2,3):
    o=pickle.load(open(HERE+'/lay/hull%d.pkl'%H,'rb')); b=o['bbox']
    for k,v in o.items():
        if k=='bbox': continue
        if k[1]==0: add('H%d%s0'%(H,k[0]),v[0]&v[1],v[1] )
        else: add('H%d%s%d_%d%d%d'%((H,k[0],k[1])+k[2]),*v)
    vis=np.zeros((120,240),bool)
    for k,v in o.items():
        if k[0]=='S': vis|=v[1]
    xs=np.where(vis.any(0))[0]; ys=np.where(vis.any(1))[0]; ext.append((int(xs[0]),int(xs[-1])+1,int(ys[0]),int(ys[-1])+1))
for i in(1,2,3,4):
    im,m=ink.engrave(ink.prep(ink.load(HERE+'/out/enemy%d'%i))); add('E%d'%i,im[:,::-1]>0)
for s in range(1,7):
    for v in(1,2):
        for m in(1,2,3): im,_=ink.engrave(ink.prep(ink.load(HERE+'/out/mod%d%d%d'%(s,v,m)))); add('M%d%d%d'%(s,v,m),im>0)
im,_=ink.engrave(ink.prep(ink.load(HERE+'/out/mod000'))); add('M000',im>0)
for n in 'hub_1 hub_2 hub_3 town_1 town_2 town_3 rock_1 rock_2 rock_3 gate settlement cache wreck storm cantina'.split(): add('P_'+n,scene(n)[0]>0)
write(data)
open(HERE+'/../app/src/artidx.lua','w').write("-- made by art3d/pack.py. idx: name=first record,records,group x,y,groups wide,rows,masked; one string, to save memory\n-- ext: the pixels a hull with any modules can cover in its small picture: x0, x1, y0, y1\nreturn {\nstride = %d, per = 120, ext = { %s },\nidx = ';"%(REC+6,', '.join('{ %d, %d, %d, %d }'%e for e in ext))+';'.join(idx)+";',\n}\n")
print('records',len(data),'bytes',len(data)*(REC+6),'sprites',len(idx),'ext',ext)
