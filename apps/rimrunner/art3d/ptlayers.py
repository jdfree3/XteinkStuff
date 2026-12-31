"""Cuts the 3D busts into the layers the game stacks. Hair, eyes, mouths, beards and extras are rendered on
each of the six faces, coats once. Usage: python3 ptlayers.py [face ...] [only=beard]   (writes out/pt_<face>.pkl, coats in out/pt_0.pkl)
The same render is inked twice: hatched (pt_*, used by the game) and in three tones (ptg_*, used by 0.19.0).
A layer is an array of 0 nothing, 1 black, 2 grey, 3 white. sh_* is the shadow a part throws on the face."""
import sys,pickle,time,cv2,numpy as np,people as P
from lib import *
SIZES=(140,88,76,72,54,42)
def show(on):
    for n,l in PARTS.items():
        for o in l: o.hide_render=n not in on
PARTS={}
def part(name,fn):
    g=G('g'); fn(g); PARTS[name]=g.o; return g.o
def ink(size):
    d=P.view('pl',size,save=False,**({} if size>=100 else dict(box=P.TIGHT))); o=[]
    for grey in(False,True):
        i,m,g,hid,z=P.ink_face(d,grey=grey,raw=True); o.append((np.where(g,np.where(m,np.where(i==0,1,np.where(i==2,2,3)),1),0).astype(np.uint8),m,hid))
    return o
def cover(hid,objs,ss=3):
    import ink as INK
    return INK.down(np.isin(hid,[o.pass_index for o in objs]).astype(float),ss)
D3=np.ones((3,3),np.uint8)
def hat(a):
    """a hat clears what sticks out above it: hair is drawn first"""
    ys,xs=np.nonzero(a); o=a.copy()
    for x in range(a.shape[1]):
        q=min(max(x,xs.min()),xs.max()); c=np.flatnonzero(a[:,q])
        if len(c): b=c.max() if x==q else c.min(); o[:b,x][a[:b,x]==0]=3
    return o
def cut(base,comp,objs,rim=1,head=None):
    """what a part adds over the bare head: its own pixels with the outline round it, and its shadow"""
    v0,m0,_=base; v,m,hid=comp; c=cover(hid,objs); own=c>.45; near=cv2.dilate((c>.02).astype(np.uint8),D3)>0
    lay=np.where(own|(near&(v!=v0)&(v>0)),v,0).astype(np.uint8); ring=(v>0)&~m&near
    if rim==3: lay[ring&(v0==0)]=3
    r=lambda q:np.where(q==1,0,np.where(q==2,1,2)); sh=np.where((lay==0)&m0&(r(v)<r(v0)),v,0).astype(np.uint8)
    if head is not None: sh[cover(hid,head)<.5]=0
    k,lab,st,_=cv2.connectedComponentsWithStats((sh>0).astype(np.uint8),connectivity=8); sh[st[lab,4]<6]=0
    return lay,sh
def face(k,only=''):
    P.reset(); P.mats(); PARTS.clear(); P.bust.__globals__['HG']=P.HG or P.Grid(-1.35,1.35,-1.5,1.35,-2.05,2.15,.026); g=P.HG=P.bust.__globals__['HG']
    P.BG=P.BG or P.Grid(-2.05,2.05,-1.10,1.4,-3.75,-.80,.029); hd=P.lips(g,P.head(g,k),k); f=hd
    for s in(-1,1): f=P.smin(f,P.ear(g,k,s),.03)
    globals()['part']('head',lambda G_:P.mesh(G_,g,f,'skin','head'))
    if only: part=lambda n,fn: globals()['part'](n,fn) if n.startswith(only) else None
    else: part=globals()['part']
    for v in(1,2,3): part('eyes_%d'%v,lambda G_:P.eyes(G_,g,k,v)); part('mouth_%d'%v,lambda G_:P.mouth(G_,g,hd,k,v))
    for v in range(2,17): part('hair_%d'%v,lambda G_:P.hair(G_,g,k,v))
    for v in range(2,12): part('beard_%d'%v,lambda G_:P.beard(G_,g,hd,k,v))
    B_=P.BG; globals()['part']('body',lambda G_:P.mesh(G_,B_,np.minimum(P.body(B_,.14),P.neck(B_)),'skin','body'))      # hair falls in front of the shoulders or behind them
    for o in PARTS['body']: o.location.z+=P.LIFT
    for v in(2,3,4)+tuple(v for v in range(6,17) if v!=14): part('prop_%d'%v,lambda G_:P.extra(G_,g,P.BG,hd,k,v))
    out=({},{})
    for s in SIZES:
        show({'head'}); b=ink(s); show({'head','body'}); bb=ink(s)
        for q in(0,1): out[q][s]={'face_%d'%k:b[q][0]}
        for n in PARTS:
            if n in('head','body') or not n.startswith(only): continue
            fall=n.startswith('hair_') and int(n[5:])>7
            show({'head',n}|({'body'} if fall else set())); w=ink(s)
            for q in(0,1):
                a,sh=cut((bb if fall else b)[q],w[q],PARTS[n],3 if n in('beard_2','beard_3','beard_8') else 1,PARTS['head'])
                if n in('prop_7','prop_8','prop_9'): a=hat(a)
                out[q][s][n]=a
                if n[:4] in('hair','bear','prop') and sh.any(): out[q][s]['sh_'+n]=sh
    for q in(0,1):
        fn='out/%s_%d.pkl'%(('pt','ptg')[q],k); L=out[q]
        if only:      # keep the other parts of the last full run
            L=pickle.load(open(fn,'rb'))
            for s in SIZES:
                for n in [n for n in L[s] if n.startswith(only) or n.startswith('sh_'+only)]: del L[s][n]
                L[s].update(out[q][s])
        pickle.dump(L,open(fn,'wb'))
def coats():
    P.reset(); P.mats(); PARTS.clear(); g=P.HG=P.Grid(-1.35,1.35,-1.5,1.35,-2.05,2.15,.026); P.BG=P.Grid(-2.05,2.05,-1.10,1.4,-3.75,-.80,.029)
    hd=P.head(g,1); part('head',lambda G_:P.mesh(G_,g,hd,'skin','head'))
    for o in PARTS['head']: o.visible_camera=False
    for v in range(1,12): part('coat_%d'%v,lambda G_:P.coat(G_,P.BG,v))
    for v in(5,14): part('prop_%d'%v,lambda G_:P.extra(G_,g,P.BG,hd,1,v))
    for n,l in PARTS.items():
        if n!='head':
            for o in l: o.location.z+=P.LIFT
    out=({},{})
    for s in SIZES:
        for q in(0,1): out[q][s]={}
        for v in range(1,12):
            show({'head','coat_%d'%v}); b=ink(s)
            for q in(0,1): out[q][s]['coat_%d'%v]=b[q][0]
            if v==2: b2=b
        for n in('prop_5','prop_14'):
            show({'head','coat_2',n}); w=ink(s)
            for q in(0,1): out[q][s][n],_=cut(b2[q],w[q],PARTS[n])
    for q in(0,1): pickle.dump(out[q],open('out/%s_0.pkl'%('pt','ptg')[q],'wb'))
if __name__=='__main__':
    only=''.join(a[5:] for a in sys.argv if a.startswith('only='))
    for k in [int(a) for a in sys.argv[1:] if a.isdigit()] or range(7):
        t=time.time(); face(k,only) if k else (only or coats()); print('part',k,round(time.time()-t),'s',flush=True)
