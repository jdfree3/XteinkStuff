"""Stacks the layers the way app/src/portrait.lua does, for sheets and checks."""
import pickle,numpy as np
L={}
def lay(k):
    if k not in L: L[k]=pickle.load(open('out/pt_%d.pkl'%k,'rb'))
    return L[k]
def names(face=1,hair=1,beard=1,coat=1,prop=1,eyes=1,mouth=1):
    """back to front; the one place that says what lies over what"""
    if prop in(7,8,9): hair=UNDER.get(hair,hair)
    n=['coat_%d'%coat]+(['prop_%d'%prop] if prop in(5,14) else [])+['face_%d'%face]
    p=prop if prop>1 and prop not in(5,14) else 0
    over=p in OVER or hair in SHORT                     # straps and frames go under long hair, over short hair
    n+=['sh_hair_%d'%hair]*(hair>1)+['sh_beard_%d'%beard]*(beard>1)+['sh_prop_%d'%p]*(p>0)
    n+=['eyes_%d'%eyes]+['prop_15']*(p==15)+['mouth_%d'%mouth]*(p!=3)+['beard_%d'%beard]*(beard>1)
    if p==15: p=0
    a=['prop_%d'%p]*(p>0); b=['hair_%d'%hair]*(hair>1); return n+(b+a if over else a+b)
UNDER={2:15,3:1,6:15,11:4,13:15,16:7}      # tall hair is worn flatter under a hat
OVER=(4,7,8,9,10,12,13); SHORT=(1,2,3,7,9,13,15,16)
def stack(size,step=None,flip=False,**lk):
    y,x=np.mgrid[:size,:size]; step=0 if step is None else step
    cv=np.full((size,size),3,np.uint8)
    for n in names(**lk):
        a=lay(0)[size].get(n); a=lay(lk.get('face',1))[size].get(n) if a is None else a
        if a is not None: cv=np.where(a>0,a,cv)
        if n.startswith('coat'): body=a>0
        else: body=body|((a>0) if a is not None else False)
    if step: cv=np.where(body,cv,np.where((x+y)%step==0,1,3))
    return cv[:,::-1] if flip else cv
rgb=np.array([0,0,124,255],np.uint8)
