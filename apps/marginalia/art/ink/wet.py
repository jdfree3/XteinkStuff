"""Marginalia runes as if just written with a broad nib in wet ink: thick and thin, pools, runs, spatter and shine."""
import numpy as np,cv2,sys
from rune import S,G,rng,noise
import glyphs
NIB=np.deg2rad(38) # the angle the nib is held at: strokes along it come out thin
def down(I,cut=.5):
    h,w=I.shape;return (cv2.resize(I.astype(np.float32),(w//S,h//S),interpolation=cv2.INTER_AREA)>cut).astype(np.uint8)*255
def dab(M,x,y,rad): cv2.circle(M,(int(x*S*16),int(y*S*16)),max(1,int(rad*S*16)),255,-1,cv2.LINE_8,4)
def smooth(P,n=14):
    P=np.array(P,float);Q=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]);o=[]
    for i in range(1,len(Q)-2):
        t=np.linspace(0,1,n,endpoint=False)[:,None];a,b,c,d=Q[i-1],Q[i],Q[i+1],Q[i+2];o.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t**2+(3*b-a-3*c+d)*t**3))
    return np.vstack(o+[P[-1:]])
def wet(key,W,H,r,fat=1.25,cy=None,cx=None,wild=1.0,runs=None,spat=None,seed='',fade=None):
    R=rng(key+'wet'+seed);h,w=H*S,W*S;cx=W/2 if cx is None else cx;cy=H/2 if cy is None else cy;big=r>=50;tiny=r<17
    M=np.zeros((h,w),np.uint8);T=lambda x,y:(cx+x*r,cy+y*r);ends=[]
    def stroke(P,w0,w1,joined=False):
        P=np.array(P);seg=np.hypot(*(P[1:]-P[:-1]).T);L=seg.sum()
        if L<.4: return
        u=np.concatenate([[0],np.cumsum(seg)])/L;m=max(6,int(L*2.2));t=np.linspace(0,1,m);x=np.interp(t,u,P[:,0]);y=np.interp(t,u,P[:,1])
        dx,dy=np.gradient(x),np.gradient(y);th=np.arctan2(dy,dx);cal=.58+.62*np.abs(np.sin(th+NIB)) # thick down strokes, thin up strokes
        wd=(w0+(w1-w0)*t);flick=w1<.55*w0;press=.04*np.exp(-(t*L/(.12*r))**2)+(0 if flick else .13*np.exp(-((1-t)*L/(.13*r))**2))
        wd=wd*fat*(cal+press)*r;n=np.interp(t,np.linspace(0,1,7),R.randn(7))*.012;wd=np.maximum(wd*(1+n),1.35 if not flick else .6)
        for a,b,c in zip(x,y,wd): dab(M,a,b,c/2)
        ends.append((x[-1],y[-1],wd[-1]));ends.append((x[0],y[0],wd[0]))
    for q in G[key]:
        k=q[0]
        if k=='s':
            x0,y0,x1,y1=q[1:5];w0,w1=(list(q[5:])+[.13,.13])[:2] if len(q)>6 else (.13,.13);p,e=np.array(T(x0,y0)),np.array(T(x1,y1));L=np.hypot(*(e-p));nn=np.array([-(e-p)[1],(e-p)[0]])/max(L,1e-6);bow=R.randn()*.008*L+.012*L
            t=np.linspace(0,1,9);stroke([p+(e-p)*a+nn*bow*np.sin(np.pi*a) for a in t],w0,w1)
        elif k=='l':
            v=q[2:];P=smooth([T(v[i],v[i+1]) for i in range(0,len(v),2)]);stroke(P,q[1]*.45,q[1]*1.2)
        elif k=='o':
            x,y,a,b=q[1:];t=np.linspace(-.35,2*np.pi-.15,40);stroke([T(x+np.cos(z)*a*.92,y+np.sin(z)*b*.92) for z in t],min(.12,.40*min(a,b)),min(.10,.34*min(a,b)))
        elif k=='d':
            x,y,a,b=q[1:];a*=(1+fat)/2.2;b*=(1+fat)/2.2;X,Y=T(x,y) # a touch of the nib
            cv2.fillPoly(M,[np.array([[(X)*S*16,(Y-b*r)*S*16],[(X+a*r)*S*16,(Y+.1*b*r)*S*16],[X*S*16,(Y+b*r)*S*16],[(X-a*r)*S*16,(Y-.1*b*r)*S*16]],np.int32)],255,cv2.LINE_8,4);dab(M,X,Y+.18*b*r,a*r*.86)
        elif k=='p': v=q[1:];cv2.fillPoly(M,[np.array([[c*S*16 for c in T(v[i],v[i+1])] for i in range(0,len(v),2)],np.int32)],255,cv2.LINE_8,4)
        elif k=='h2': v=q[1:]; cv2.fillPoly(M,[np.array([[int(c*S) for c in T(v[i],v[i+1])] for i in range(0,len(v),2)],np.int32)],0)
        elif k=='h': x,y,a,b=q[1:];X,Y=T(x,y);cv2.ellipse(M,(int(X*S),int(Y*S)),(max(1,int(a*r*S*1.05)),max(1,int(b*r*S*1.05))),0,0,360,0,-1)
    # surface tension: corners round off and strokes run together where they meet
    sg=(.021 if big else .017)*r*S;g=cv2.GaussianBlur(M.astype(np.float32)/255.,(0,0),max(sg,1.2));rag=noise(R,h,w,(1.6 if big else 1.2)*S)-.5
    A=((g>.47)|(cv2.GaussianBlur(M.astype(np.float32)/255.,(0,0),1.6)>.5)).astype(np.uint8) # fine lines are kept as they were drawn
    B=np.zeros((h,w),np.uint8)
    # runs: ink that has not dried finds its way down from the heavy ends
    nr=(2 if big else 0 if tiny else 1) if runs is None else runs;low=sorted(ends,key=lambda e:-(e[2]*1.2+R.rand()*r*.10+(.10*e[1])));used=[]
    for x,y,c in low:
        if len(used)>=nr: break
        if any(abs(x-u)<.5*r or abs(y-v)<.35*r for u,v in used) or y>H-.16*r-3 or c<.05*r: continue
        L=min(r*(.12+.46*R.rand()**1.5)*wild,H-3-y-.06*r)
        if L<2.2: continue
        # only where the way down is clear, so that no run crosses the drawing
        y0=y+c*.5+1.2;col=A[int(y0*S):int(min(H-1,y+L+.10*r+2)*S),int(max(0,x-.045*r-1.2)*S):int((x+.045*r+1.2)*S)]
        if col.size==0 or col.any() or y<cy+.05*r: continue
        used.append((x,y));wt=max(.020*r,.55);n=int(L*3)+2
        for i in range(n):
            t=i/(n-1);dab(B,x,y+L*t,max(c*.36*(1-t)**5,wt*(1-.25*np.sin(np.pi*t))))
        dab(B,x,y+L,wt*1.75);dab(B,x,y+L+wt*.7,wt*1.5)
    A|=(cv2.GaussianBlur(np.maximum(B,A*255).astype(np.float32)/255.,(0,0),max(.010*r*S,1.))>.5).astype(np.uint8)
    # spatter: drops thrown from the nib, small ones far out
    ns=0 if spat is None else spat;C=np.zeros((h,w),np.uint8);far=cv2.distanceTransform(1-A,cv2.DIST_L2,5)/S
    ax,ay=R.rand()*2*np.pi,0
    for i in range(ns):
        for _ in range(12):
            a=ax+R.randn()*.55+(np.pi if R.rand()<.25 else 0);q=r*(.55+.75*R.rand());x,y=cx+np.cos(a)*q*1.15,cy+np.sin(a)*q
            if 2<x<W-2 and 2<y<H-2 and 1.6<far[int(y*S),int(x*S)]<r*.62: break
        else: continue
        z=r*(.018+.022*R.rand());dab(C,x,y,z)
        if False: # a drop that landed at a slant leaves a tail
            for j in range(8): dab(C,x+np.cos(a)*z*j*.42,y+np.sin(a)*z*j*.42,z*(1-.115*j))
            dab(C,x+np.cos(a)*z*4.6,y+np.sin(a)*z*4.6,z*.3)
    A|=(C>0).astype(np.uint8)
    # paper drinks a little at the edges: short hairs of ink
    if False:
        E=cv2.morphologyEx(A,cv2.MORPH_GRADIENT,np.ones((3,3),np.uint8));ys,xs=np.nonzero(E);dt=cv2.distanceTransform(A,cv2.DIST_L2,5);gx=cv2.Sobel(cv2.GaussianBlur(A.astype(np.float32),(0,0),S),cv2.CV_32F,1,0);gy=cv2.Sobel(cv2.GaussianBlur(A.astype(np.float32),(0,0),S),cv2.CV_32F,0,1)
        for i in R.choice(len(ys),min(len(ys),int(r*.45)),replace=False):
            v=np.array([-gx[ys[i],xs[i]],-gy[ys[i],xs[i]]]);v/=max(np.hypot(*v),1e-6);v=v+R.randn(2)*.5;L=S*(1.0+2.2*R.rand()**2);cv2.line(A,(int(xs[i]),int(ys[i])),(int(xs[i]+v[0]*L),int(ys[i]+v[1]*L)),1,max(1,int(S*.55)))
    # shine: light from the upper left lies along the thick parts, broken where the surface dips
    D=cv2.distanceTransform(A,cv2.DIST_L2,5)/S;k=int((.10 if big else .13)*r*S)|1;th=cv2.dilate(D,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(k,k)));sm=cv2.GaussianBlur(D,(0,0),S*.5)
    gx=cv2.Sobel(sm,cv2.CV_32F,1,0);gy=cv2.Sobel(sm,cv2.CV_32F,0,1);mg=np.hypot(gx,gy)+1e-6;lit=(gx*.62+gy*.78)/mg;br=noise(R,h,w,(5.5 if big else 3.2)*S)
    I=np.where(A>0,0.,1.) # one clean glint along the light side of each thick stroke, lifted here and there
    lit=cv2.GaussianBlur(lit*(A>0),(0,0),S*(.9 if big else .6));br=noise(R,h,w,(17 if big else 9)*S)
    if big: g=(th>3.3)&(np.abs(D-np.minimum(.40*th+.2,2.9))<.55)&(lit>.60)&(br>.40)
    elif not tiny: g=(th>2.9)&(np.abs(D-np.minimum(.42*th+.2,2.2))<.52)&(lit>.62)&(br>.42)
    else: g=np.zeros_like(A,bool)
    n,lab,st,_=cv2.connectedComponentsWithStats(g.astype(np.uint8),connectivity=8);keep=st[:,4]>=(7 if big else 4.5)*S*S;keep[0]=False;I[keep[lab]]=1
    return down(I,.5)
