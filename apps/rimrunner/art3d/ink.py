import numpy as np, cv2
def load(p): return dict(np.load(p if p.endswith('.npz') else p+'.npz'))
def down(a,ss): h,w=a.shape[:2]; return a[:h//ss*ss,:w//ss*ss].reshape(h//ss,ss,w//ss,ss,*a.shape[2:]).mean((1,3))
def prep(d,ss=3):
    a=d['a']; tone=np.where(a>.01,d['rgb']/np.maximum(a,.01),0)
    tone=np.clip(tone,0,None); A=down(a,ss); T=down(np.minimum(tone,1.2)*a,ss)/np.maximum(A,1e-3)
    mask=A>.45
    id_=np.where(a>.5,np.rint(d['id']),0).astype(int); n=d['n']; z=d['z']
    E=np.zeros(a.shape,bool); C=np.zeros(a.shape,bool)
    zz=np.where(id_>0,z,1e3)
    for ax in(0,1):
        s1=[slice(None)]*2; s2=[slice(None)]*2; s1[ax]=slice(0,-1); s2[ax]=slice(1,None); s1,s2=tuple(s1),tuple(s2)
        both=(id_[s1]>0)&(id_[s2]>0)
        dz=np.abs(zz[s1]-zz[s2])*d['ppu']/ss*3   # depth step in final pixels
        occ=both&(id_[s1]!=id_[s2])&(dz>1.6)
        cr=both&((n[s1]*n[s2]).sum(-1)<.80)&(dz<=6)
        # occlusion line lands on the farther side, so near shapes keep their size
        near1=zz[s1]<zz[s2]
        E[s2]|=occ&near1; E[s1]|=occ&~near1
        C[s1]|=cr
    N=down(n,ss)
    return dict(tone=T,mask=mask,occ=down(E.astype(float),ss),crease=down(C.astype(float),ss),n=N,mat=np.rint(d['mat'])[ss//2::ss,ss//2::ss][:A.shape[0],:A.shape[1]])
def screen(h,w,kx,ky,per):
    y,x=np.mgrid[:h,:w]; p=((x*kx+y*ky)%per)/per; return np.abs(2*p-1)  # 1 at line centre
def engrave(q,per=4,gam=.8,lo=.05,hi=.74,edges=True,rim=True,L=(.70,.40,.15)):
    """1 bit, black 0 / white 255: line weight follows light, line angle follows the face"""
    T=q['tone']; h,w=T.shape; t=np.clip((T**gam-lo)/(hi-lo),0,1)
    n=q['n']; top=n[...,2]>.62; end=np.abs(n[...,0])>.62
    # integer slopes give clean steps: 45, minus 45 and a shallow 27 degrees
    a=screen(h,w,1,1,per); b=screen(h,w,1,-1,per); c=screen(h,w,1,2,per+1)
    s=np.where(top,c,np.where(end,b,a))
    t=cv2.GaussianBlur(t.astype(np.float32),(0,0),.5)
    # four steps only: paper, light hatch, heavy hatch, ink. Keeps small parts clean.
    y,x=np.mgrid[:h,:w]
    ph=np.where(top,x+2*y,np.where(end,x-y,x+y)); P=np.where(top,5,4); r=ph%P
    img=np.where(t>L[0],1,np.where(t>L[1],r!=0,np.where(t>L[2],r>1,0))).astype(np.uint8)
    # drop stray one and two pixel specks left where light just touches a hatch line
    k,lab,st,_=cv2.connectedComponentsWithStats((1-img).astype(np.uint8),connectivity=8); img[(st[lab,4]<=2)]=1
    if edges:
        ed=(q['occ']>=.30)|(q['crease']>=.30)
        darkside=cv2.blur(t.astype(np.float32),(5,5))<.30
        img[ed&~darkside]=0; img[ed&darkside&(q['crease']>=.30)]=1
    m=q['mask']
    if rim:
        er=cv2.erode(m.astype(np.uint8),np.array([[0,1,0],[1,1,1],[0,1,0]],np.uint8),borderValue=0)>0
        img[m&~er]=1
    return np.where(m,img*255,0).astype(np.uint8),m
def three(q,edges=True):
    """three flat tones: black, grey 124, white"""
    T=cv2.GaussianBlur(q['tone'].astype(np.float32),(0,0),.6); out=np.where(T>.50,255,np.where(T>.16,124,0)).astype(np.uint8)
    if edges:
        ed=(q['occ']>=.30)|(q['crease']>=.30); out[ed]=np.where(T[ed]>.30,0,124)
    m=q['mask']; er=cv2.erode(m.astype(np.uint8),np.array([[0,1,0],[1,1,1],[0,1,0]],np.uint8),borderValue=0)>0
    out[m&~er]=255; return np.where(m,out,0).astype(np.uint8),m
def photo(q):
    """error diffusion of the plain render"""
    T=np.clip(q['tone']**.72*1.12,0,1).astype(float).copy(); h,w=T.shape; m=q['mask']; T[~m]=0; o=np.zeros((h,w),np.uint8)
    for y in range(h):
        for x in range(w):
            v=T[y,x]; k=1. if v>.5 else 0.; o[y,x]=k*255; e=v-k
            if not m[y,x]: continue
            for dx,dy,f in((1,0,1/8),(2,0,1/8),(-1,1,1/8),(0,1,1/8),(1,1,1/8),(0,2,1/8)):
                if 0<=x+dx<w and y+dy<h and m[y+dy,x+dx]: T[y+dy,x+dx]+=e*f
    return o,m
