"""Stacks the layers the way app/src/portrait.lua does, for sheets and checks."""
import pickle,numpy as np
L={}
def lay(k):
    if k not in L: L[k]=pickle.load(open('out/pt_%d.pkl'%k,'rb'))
    return L[k]
def names(face=1,hair=1,beard=1,coat=1,prop=1,eyes=1,mouth=1):
    """back to front; the one place that says what lies over what"""
    n=['coat_%d'%coat]+(['prop_5'] if prop==5 else [])+['face_%d'%face]
    p=prop if prop in(2,3,4,6) else 0
    over=p==4 or (hair in(1,2,3))                       # straps and frames go under long hair, over short hair
    n+=['sh_hair_%d'%hair]*(hair>1)+['sh_beard_%d'%beard]*(beard>1)+['sh_prop_%d'%p]*(p>0)
    n+=['eyes_%d'%eyes]+['mouth_%d'%mouth]*(p!=3)+['beard_%d'%beard]*(beard>1)
    a=['prop_%d'%p]*(p>0); b=['hair_%d'%hair]*(hair>1); return n+(b+a if over else a+b)
def stack(size,step=None,flip=False,**lk):
    y,x=np.mgrid[:size,:size]; step=6 if step is None else step
    cv=np.full((size,size),3,np.uint8)
    for n in names(**lk):
        a=lay(0)[size].get(n); a=lay(lk.get('face',1))[size].get(n) if a is None else a
        if a is not None: cv=np.where(a>0,a,cv)
        if n.startswith('coat'): body=a>0
        else: body=body|((a>0) if a is not None else False)
    if step: cv=np.where(body,cv,np.where((x+y)%step==0,1,3))
    return cv[:,::-1] if flip else cv
rgb=np.array([0,0,124,255],np.uint8)
