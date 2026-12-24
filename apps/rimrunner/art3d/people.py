"""3D busts for the crew: every face, hair, eyes, mouth, beard, coat and extra the portraits have.
Shapes are distance fields (soft unions of simple solids) turned into meshes. x is the viewer's right,
y goes away from the viewer, z is up; the face looks towards -y. A head is about 2.4 tall."""
import sys, math, random
import numpy as np
from skimage.measure import marching_cubes
from lib import *
from shoot import shoot
E_=lambda *a: np.array(a,float)
class Grid:
    def __init__(s,x0,x1,y0,y1,z0,z1,h):
        s.o=E_(x0,y0,z0); s.h=h; ax=[np.arange(a,b+h,h,dtype=np.float32) for a,b in((x0,x1),(y0,y1),(z0,z1))]
        s.X,s.Y,s.Z=np.meshgrid(*ax,indexing='ij')
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b+(a-b)*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
def ell(g,c,r):
    x,y,z=(g.X-c[0])/r[0],(g.Y-c[1])/r[1],(g.Z-c[2])/r[2]; k0=np.sqrt(x*x+y*y+z*z)+1e-6
    k1=np.sqrt((x/r[0])**2+(y/r[1])**2+(z/r[2])**2)+1e-6; return k0*(k0-1)/k1
def ball(g,c,r): return np.sqrt((g.X-c[0])**2+(g.Y-c[1])**2+(g.Z-c[2])**2)-r
def cap(g,a,b,ra,rb=None,flat=None):
    rb=ra if rb is None else rb; a=E_(*a); b=E_(*b); d=b-a; L=float(d@d)+1e-9
    px,py,pz=g.X-a[0],g.Y-a[1],g.Z-a[2]; t=np.clip((px*d[0]+py*d[1]+pz*d[2])/L,0,1)
    return np.sqrt((px-t*d[0])**2+(py-t*d[1])**2+(pz-t*d[2])**2)-(ra+(rb-ra)*t)
def chain(g,P,R_,k=.04):
    o=None
    for (a,b),(ra,rb) in zip(zip(P,P[1:]),zip(R_,R_[1:])): c=cap(g,a,b,ra,rb); o=c if o is None else np.minimum(o,c)
    return o
def box(g,c,r,e=.04):
    x,y,z=np.abs(g.X-c[0])-r[0]+e,np.abs(g.Y-c[1])-r[1]+e,np.abs(g.Z-c[2])-r[2]+e
    return np.sqrt(np.maximum(x,0)**2+np.maximum(y,0)**2+np.maximum(z,0)**2)+np.minimum(np.maximum(x,np.maximum(y,z)),0)-e
def poly(u,v,P):
    d=np.full(u.shape,1e9,np.float32); s=np.ones(u.shape,np.float32); n=len(P)
    for i in range(n):
        a,b=P[i],P[i-1]; ex,ey=b[0]-a[0],b[1]-a[1]; wx,wy=u-a[0],v-a[1]; t=np.clip((wx*ex+wy*ey)/(ex*ex+ey*ey+1e-9),0,1)
        d=np.minimum(d,(wx-ex*t)**2+(wy-ey*t)**2); c1=v>=a[1]; c2=v<b[1]; c3=ex*wy>ey*wx
        s=np.where((c1&c2&c3)|(~c1&~c2&~c3),-s,s)
    return s*np.sqrt(d)
def mesh(G_,g,f,mat,name):
    if f.min()>=0: return
    f=np.pad(f,1,constant_values=1.); v,F,n,_=marching_cubes(f,0.); v=(v-1)*g.h+g.o
    o=G_.add([],[],mat,name=name) if 0 else None
    me=bpy.data.meshes.new(name); me.from_pydata(v.tolist(),[],F[:,::-1].tolist()); me.update()
    for p in me.polygons: p.use_smooth=True
    me.materials.append(M[mat]); ob=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(ob); G_.o.append(ob)
def mats():
    for n,a in(('skin',.80),('hair',.24),('beard',.05),('cloth',.80),('grey',.27),('leather',.07),('band',.30),('fur',.24),('stub',.80),('crop',.60)):
        m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); o=nt.nodes.new('ShaderNodeOutputMaterial'); s=nt.nodes.new('ShaderNodeBsdfDiffuse'); s.inputs[0].default_value=(a,a,a,1); nt.links.new(s.outputs[0],o.inputs[0]); M[n]=m
# ------------------------------------------------------------------ heads: Oval, Round, Square, Long, Broad, Heart
#        skull w, h   cheek w  jaw w  jaw z   chin w  chin z  square
FACE={1:(.76,.88,.60,.50,-.52,.17,-1.05,.0),2:(.86,.84,.74,.66,-.46,.24,-.90,.0),3:(.78,.86,.66,.68,-.62,.34,-1.02,.6),
      4:(.72,.94,.58,.52,-.66,.22,-1.26,.2),5:(.90,.82,.76,.74,-.52,.34,-.94,.4),6:(.82,.88,.70,.42,-.50,.10,-1.10,.0)}
def head(g,k):
    sw,sh,cw,jw,jz,cn,cz,sq=FACE[k]
    f=ell(g,(0,.12,.36),(sw,.94,sh))
    f=smin(f,ell(g,(0,-.10,-.18),(cw+.04,.74,.62)),.22)
    f=smin(f,ell(g,(0,-.20,jz),(jw,.60,.40+.05*sq)),.20)
    for s in(-1,1):
        if sq: f=smin(f,ball(g,(s*(jw-.16),-.10,jz-.10),.20),.22)
        f=smin(f,ball(g,(s*(cw-.16),-.50,-.12),.18),.22)                    # cheekbone
        f=smin(f,ball(g,(s*cn*.6,-.52,cz+.20),.17+cn*.16),.30)              # chin
    f=smin(f,cap(g,(-.36,-.74,.27),(.36,-.74,.27),.12),.14)                   # brow
    for s in(-1,1): f=smax(f,-ell(g,(s*.31,-.93,.07),(.21,.17,.13)),.09)      # sockets
    f=smin(f,ell(g,(0,-.74,cz*.40-.12),(.27,.13,.17)),.12)                    # muzzle
    n=np.minimum(cap(g,(0,-.80,.18),(0,-1.04,-.20),.055,.085),99)             # nose
    n=smin(n,ball(g,(0,-1.05,-.22),.10),.05)
    for s in(-1,1): n=smin(n,ball(g,(s*.105,-.92,-.25),.075),.05)
    f=smin(f,n,.07)
    return f
def ear(g,k,s):
    x=FACE[k][0]+.01
    e=ell(g,(s*(x+.05),.10,.0),(.10,.17,.25)); return smax(e,-ell(g,(s*(x+.16),.02,.02),(.07,.09,.15)),.03)
def neck(g): return smin(cap(g,(0,.20,-.5),(0,.34,-2.0),.40,.46),cap(g,(0,.36,-1.75),(0,.42,-2.2),.55,.7),.2)
def body(g,off=0,bulk=0):
    b=cap(g,(-1.12-bulk,.42,-2.42),(1.12+bulk,.42,-2.42),.40+bulk*.6)
    b=smin(b,cap(g,(-.55,.38,-2.12),(.55,.38,-2.12),.34),.35)
    b=smin(b,ell(g,(0,.35,-3.1),(1.38,.78,1.05)),.3)
    for s in(-1,1): b=smin(b,cap(g,(s*(1.30+bulk),.42,-2.55),(s*(1.52+bulk),.42,-3.6),.40+bulk,.36+bulk),.14)
    return b-off
def mouthz(k): return FACE[k][6]*.40-.16
def front(g,P): return np.maximum(poly(g.X,g.Z,P),g.Y-.35)
def eyes(G_,g,k,v):
    drop={1:.0,2:.0,3:.0}[v]
    for s in(-1,1):
        c=(s*.31,-.66,.055); eb=ball(g,c,.165)
        mesh(G_,g,eb,'glow','eyeball')
        open_={1:.075,2:.035,3:.07}[v]; tilt={1:.0,2:-.22,3:.18}[v]
        mesh(G_,g,ell(g,(s*.31,-.815,.055),(.080,.035,.088)),'black','iris')
        u=(g.X-c[0])*s                                                    # outwards
        up=ball(g,c,.195); lid=np.maximum(up,(c[2]+open_+tilt*u*-1*(1 if v!=2 else 1))-g.Z)
        mesh(G_,g,lid,'skin','lid'); 
        low=np.maximum(ball(g,c,.186),g.Z-(c[2]-.085-(0 if v!=2 else -.03))); mesh(G_,g,low,'skin','lowlid')
        edge=np.maximum(np.abs(ball(g,c,.197))-.026,np.abs(g.Z-(c[2]+open_-tilt*u))-.030); edge=np.maximum(edge,g.Y-c[1]+.03); mesh(G_,g,edge,'black','lash')
        # brows
        z={1:(.30,.33,.27),2:(.21,.31,.33),3:(.34,.34,.24)}[v]
        P=[(s*.14,-.875,z[0]),(s*.33,-.855,z[1]),(s*.53,-.70,z[2])]
        mesh(G_,g,chain(g,P,(.044,.056,.024)),'beard','brow')
        if v==3: b=np.maximum(np.abs(ball(g,(s*.31,-.68,-.0),.20))-.014,np.abs(g.Z+.115+.25*(g.X-s*.31)**2*-6)-.016); mesh(G_,g,np.maximum(b,g.Y+.72),'black','bag')
def mouth(G_,g,hd,k,v):
    """1 level, 2 curved (a broad closed smile), 3 smirk (open at the viewer's right, teeth showing)"""
    z=mouthz(k); w={1:.20,2:.29,3:.25}[v]; X=g.X[:,0,0]
    q={1:np.interp(X,[-w,0,w],[z,z+.005,z]),2:z-.05+.13*np.clip(np.abs(X)/w,0,1.2)**2,3:z-.035+.17*np.clip((X+.12)/(w+.12),0,1.2)**1.5}[v][:,None,None]
    t={1:np.full(X.shape,.024),2:.030-.010*np.clip(np.abs(X)/w,0,1),3:.024+.030*np.clip((X+.10)/(w+.10),0,1)}[v][:,None,None]
    line=np.maximum(np.maximum(np.abs(g.Z-q)-t,np.abs(g.X)-w),np.abs(hd)-.03); mesh(G_,g,np.maximum(line,g.Y+.4),'black','mouth')
    c=[cap(g,(s*w,-.80,z+(.08 if v==2 else .13)-.03),(s*(w+.02),-.78,z+(.08 if v==2 else .13)+.05),.020) for s in((-1,1) if v==2 else (1,) if v==3 else ())]
    for f in c: mesh(G_,g,np.maximum(np.maximum(f-.012,np.abs(hd)-.025),g.Y+.3),'black','corner')
def lips(g,f,k):
    z=mouthz(k); f=smin(f,ell(g,(0,-.845,z-.065),(.15,.06,.045)),.05); return smin(f,ell(g,(0,-.845,z+.05),(.17,.05,.035)),.05)
# ------------------------------------------------------------------ hair
def scalp(k,az,el,o=0):
    """a point on the skull: az 0 is the face, 90 the viewer's right; el up"""
    sw,sh=FACE[k][:2]; a,e=math.radians(az),math.radians(el); return (math.sin(a)*math.cos(e)*(sw+o),.12-math.cos(a)*math.cos(e)*(.94+o),.36+math.sin(e)*(sh+o))
def skull(g,k,o): sw,sh=FACE[k][:2]; return ell(g,(0,.12,.36),(sw+o,.94+o,sh+o))
def hairline(g,z=.62,back=.35,side=.25):
    """negative where hair grows: above the forehead line in front, lower behind the ears"""
    t=np.clip((g.Y+.70)/.75,0,1); return (z-(z-side)*t-(side+back)*np.clip((g.Y-.10)/.25,0,1))-g.Z
AF=None
def hair(G_,g,k,v):
    r=random.Random(v*7+1); f=None
    if v==1: return
    if v==2:   # Swept: shaved side, long top thrown over to the left
        mesh(G_,g,smax(skull(g,k,.025),hairline(g,.66),.03),'grey','shaved')
        for i in range(17):
            t=i/16; a=35-70*t; y0=scalp(k,38,58-6*t,.0); e=-48-42*r.random()
            P=[scalp(k,60+90*(t-.3),50+14*r.random(),.03),scalp(k,10+120*(t-.45),74,.20+.05*r.random()),scalp(k,-38-80*t,56,.24),scalp(k,-52-78*t,24-10*r.random(),.17+.1*r.random())]
            c=chain(g,P,(.10,.13,.12,.02)); f=c if f is None else smin(f,c,.025)
        for i in range(6):
            P=[scalp(k,18-i*6,68,.14),scalp(k,-12-i*8,55,.24),scalp(k,-24-i*9,34,.20),scalp(k,-30-i*10,14-4*(i%2),.12)]; f=smin(f,chain(g,P,(.09,.12,.09,.015)),.02)
    if v==3:   # Mohawk
        mesh(G_,g,smax(skull(g,k,.02),hairline(g,.70),.03),'grey','stubble') if 0 else None
        for i in range(13):
            e=30+i*11.5; a=math.radians(e); b=(0,.12-math.cos(a)*.90,.36+math.sin(a)*FACE[k][1]*.98); L=.52+.12*r.random()
            for q in(-1,1):
                t=(q*(.03+.05*r.random()),b[1]-math.cos(a)*L*.8+.06,b[2]+math.sin(a)*L+.05); c=chain(g,[(q*.05,b[1],b[2]),((q*.05+t[0])/2,(b[1]+t[1])/2,(b[2]+t[2])/2),t],(.10,.105,.02)); f=c if f is None else smin(f,c,.02)
    if v==4:   # Curls
        for i in range(150):
            az=r.uniform(-180,180); el=r.uniform(4 if abs(az)>62 else 30,90); o=r.uniform(.06,.26); p=scalp(k,az,el,o); c=ball(g,p,r.uniform(.11,.17)); f=c if f is None else smin(f,c,.022)
        for i in range(16): p=scalp(k,r.uniform(-90,90),r.uniform(55,90),.36); f=smin(f,ball(g,p,.11),.02)
        f=smin(f,smax(skull(g,k,.05),hairline(g,.84,.4,.25),.05),.02)
    if v==5:   # Shaggy
        f=smax(skull(g,k,.09),hairline(g,.70,.5,.1),.05)
        for i in range(30):
            az=-165+330*i/29+r.uniform(-5,5); fr=abs(az)<40
            lo=r.uniform(12,20) if fr else r.uniform(-42,-26); o=.13+.05*r.random(); out=.0 if fr else .16*r.random()+.05
            if abs(az)<9: lo=30
            P=[scalp(k,az*.45,80,.07),scalp(k,az*.85,52,o),scalp(k,az,(52+lo)/2,o+.03),scalp(k,az+r.uniform(-9,9),lo,.08+out)]
            f=smin(f,chain(g,P,(.12,.145,.125,.012)),.02)
    if v==6:   # Topknot: locks drawn back from the hairline into a bun
        f=smax(skull(g,k,.03),hairline(g,.78,.45,.30),.03); top=(0,.26,.36+FACE[k][1]+.02)
        for i in range(24):
            az=-158+316*i/23; e0=42-24*min(1,max(0,(abs(az)-30)/40)); 
            P=[scalp(k,az,e0,.02),scalp(k,az*.92,(e0+70)/2,.055),scalp(k,az*.75,74,.06),top]; f=smin(f,chain(g,P,(.05,.082,.075,.06)),.010)
        c=(0,.24,.36+FACE[k][1]+.20); b=ell(g,c,(.28,.28,.20))
        for i in range(7): a=2*math.pi*i/7; b=smin(b,cap(g,(c[0]+math.cos(a)*.30,c[1]+math.sin(a)*.30,c[2]-.10),(c[0]+math.cos(a+1.3)*.17,c[1]+math.sin(a+1.3)*.17,c[2]+.20),.105,.09),.008)
        f=np.minimum(f,b)
    if v==7:   # Buzz cut
        mesh(G_,g,smax(skull(g,k,.05),hairline(g,.70,.42,.26),.03),'crop','buzz'); return
    if v in(8,10,14,9,15): f=smax(skull(g,k,.055 if v!=10 else .03),hairline(g,.80 if v!=14 else .62,.45,.30),.03)
    if v==8:   # Long: parted in the middle, falling over the shoulders
        for i in range(26):
            sd=(-1,1)[i%2]; t=(i//2)/12; az=sd*(14+128*t); fr=max(0,1-t*1.6); w=.05*math.sin(i*2.3)
            P=[scalp(k,sd*4,84-6*t,.05),scalp(k,az*.62,60,.10),scalp(k,az*.95 if t>.12 else az*1.6,26,.12)]
            x=sd*(FACE[k][0]+.13-.05*t); y=-.10-.38*fr+.62*t; P+=[(x+w,y,-.35),(x*1.02-w,y-.10*fr,-.95),(x*(.98-.16*fr)+w,y-.22*fr,-1.50),(x*(.86-.22*fr),y-.30*fr,-2.02+.10*r.random())]
            f=smin(f,chain(g,P,(.05,.09,.115,.12,.12,.10,.02)),.012)
    if v==9:   # Ponytail: drawn back, tied high, the tail swinging out to the side
        top=(-.10,.86,.92)
        for i in range(24):
            az=-158+316*i/23; e0=44-24*min(1,max(0,(abs(az)-30)/40)); f=smin(f,chain(g,[scalp(k,az,e0,.03),scalp(k,az*.96,(e0+66)/2,.075),scalp(k,az+(180-az if az>0 else -180-az)*.6,62,.08),top],(.05,.08,.08,.06)),.010)
        f=smin(f,ell(g,top,(.17,.17,.17)),.03)
        for i in range(9): a=2*math.pi*i/9; o=(.12*math.cos(a),.12*math.sin(a)); f=smin(f,chain(g,[top,(-.62+o[0],1.02+o[1],1.18+o[1]*.6),(-1.02+o[0]*1.5,.92+o[1],.66),(-1.10+o[0]*1.4,.80+o[1],.02),(-.98+o[0]*.4,.74,-.62-.12*(i%3))],(.08,.11,.12,.10,.015)),.010)
    if v==10:  # Braids: two plaits over the shoulders
        for i in range(16):     # from the hairline back over the head, then down to where the plaits start
            sd=(-1,1)[i%2]; t=(i//2)/7; az=sd*(5+72*t); e0=46-24*max(0,t-.45)/.55; q=(sd*(FACE[k][0]+.10),-.02,-.30)
            f=smin(f,chain(g,[scalp(k,az,e0,.03),scalp(k,sd*(8+82*t),70-22*t,.08),scalp(k,sd*(62+40*t),56-18*t,.10),scalp(k,sd*(96+14*t),20,.09),q],(.05,.088,.095,.085,.045)),.006)
        mesh(G_,g,f,'fur','hair'); f=None       # the head in drawn strands, the plaits as solid knots
        for sd in(-1,1):
            for i in range(11):
                u=i/10; q=(-1)**i; x=sd*(FACE[k][0]+.12-.10*u)+.055*q; y=-.04-.46*min(1,u*1.5); z=-.34-1.52*u; f=smin(f,ell(g,(x,y,z),(.135-.03*u,.13,.115)),.004) if f is not None else ell(g,(x,y,z),(.135,.13,.115))
            x=sd*(FACE[k][0]+.03); mesh(G_,g,cap(g,(x,-.50,-1.93),(x,-.50,-1.98),.085),'black','tie')
    if v==11:  # Afro
        global AF
        if AF is None: AF=Grid(-1.8,1.8,-1.35,1.8,-.62,2.2,.028)
        h=AF; f=ell(h,(0,.24,.64),(1.36,1.14,1.07)); f=smax(f,-ell(h,(0,-1.05,-.06),(FACE[k][0]*1.0,.98,.84)),.10); R_=random.Random(5)
        for i in range(420):
            u=R_.uniform(-.85,1); a=R_.uniform(0,2*math.pi); q=math.sqrt(1-u*u); n=(q*math.cos(a),q*math.sin(a),u); c=(n[0]*1.35,.24+n[1]*1.13,.64+n[2]*1.06)
            if c[1]<-.10 and c[2]<.80 and abs(c[0])<FACE[k][0]*1.02: continue
            f=smin(f,ball(h,c,R_.uniform(.09,.13)),.03)
        mesh(G_,h,f,'hair','hair'); return
    if v==12:  # Dreads
        f=smax(skull(g,k,.07),hairline(g,.74,.45,.25),.04)
        for i in range(34):
            az=-172+344*i/33+r.uniform(-3,3); fr=abs(az)<34; o=.12+.07*r.random(); w=r.uniform(-.06,.06); e0=r.uniform(58,80)
            if fr: P=[scalp(k,az*.5,82,.05),scalp(k,az*.9,58,o+.02),scalp(k,(az if abs(az)>12 else 12*(1 if az>0 else -1))*1.75,34,o+.06),scalp(k,(1 if az>0 else -1)*(62+abs(az)*.3),2,.16)]; L=1.45
            else: P=[scalp(k,az*.6,82,.05),scalp(k,az*.95,52,o),scalp(k,az,14,o+.04)]; L=1.95
            b=P[-1]; P+=[(b[0]*1.03+w,b[1]*.95-.04,b[2]-L*.5),(b[0]*1.0-w,b[1]*.9-.08,b[2]-L*(.85+.2*r.random()))]; f=np.minimum(f,chain(g,P,(.05,)+(.088,)*(len(P)-2)+(.055,))-.012*np.cos(g.Z*30+i))
    if v==13:  # Pompadour
        f=smax(skull(g,k,.05),hairline(g,.74,.42,.26),.03)
        for i in range(15):
            t=i/14*2-1; x=t*.52; h=.50*(1-.45*t*t); P=[(x*1.05,-.66+.18*t*t,.78),(x*1.16,-1.00+.20*t*t,1.02),(x*1.10,-.86+.1*t*t,1.18+h*.55),(x*.95,-.35,1.26+h*.62),(x*.80,.35,1.20+h*.25),(x*.6,.92,.80)]; f=smin(f,chain(g,P,(.07,.13,.15,.15,.12,.05)),.014)
        for i in range(12):
            sd=(-1,1)[i%2]; e=8+9*(i//2); f=smin(f,chain(g,[scalp(k,sd*52,e+16,.04),scalp(k,sd*88,e+8,.07),scalp(k,sd*130,e,.05)],(.04,.07,.04)),.008)
    if v==14:  # Bob: a straight fringe, cut at the jaw
        zb=FACE[k][4]-.10
        for i in range(36):
            az=-170+340*i/35; fr=abs(az)<44; o=.10+.02*(i%2)
            if fr: P=[scalp(k,az*.5,82,.05),scalp(k,az*.9,56,o),scalp(k,az,28,o),scalp(k,az,18,o-.02)]; f=smin(f,chain(g,P,(.07,.10,.10,.06)),.010)
            else: b=scalp(k,az,20,o+.03); P=[scalp(k,az*.7,82,.05),scalp(k,az*.95,54,o),b,(b[0]*1.05,b[1]*1.0,-.25),(b[0]*.98,b[1]*.94,zb+.06)]; f=smin(f,chain(g,P,(.07,.11,.13,.14,.10)),.010)
        f=np.maximum(f,zb-g.Z)
    if v==15:  # Side part
        for i in range(22):
            t=i/21; y0=-.62+1.25*t; hz=math.sqrt(max(.05,1-((y0-.12)/1.0)**2)); a=(-.40,y0,.36+(FACE[k][1]+.04)*hz*.88); P=[a,(-.05,y0-.05*(1-t),.36+(FACE[k][1]+.17)*hz),(.42,y0-.03,.36+(FACE[k][1]+.10)*hz*.86),(FACE[k][0]+.06,y0+.06,.36+.30*hz)]; f=smin(f,chain(g,P,(.05,.11,.11,.04)),.012)
        for i in range(8): e=14+7*i; f=smin(f,chain(g,[scalp(k,-46,e+6,.03),scalp(k,-84,e,.07),scalp(k,-128,e-8,.05)],(.035,.06,.04)),.008)
    if v==16:  # Spikes
        f=smax(skull(g,k,.06),hairline(g,.72,.42,.26),.04)
        for i in range(46):
            u=(i+.5)/46; e=90-72*u**.8; az=(i*137.5)%360-180
            if abs(az)<70 and e<44: e=44+r.uniform(0,8)
            if abs(az)<100 and e<14: e=16
            L=.34+.16*r.random(); a=scalp(k,az,e,.0); b=scalp(k,az+r.uniform(-7,7),min(89,e+4),.10+L); f=smin(f,cap(g,a,b,.17,.012),.02)
    mesh(G_,g,f,'hair','hair')
# ------------------------------------------------------------------ beards
def beard(G_,g,hd,k,v):
    """2 mustache, 3 goatee, 4 short beard, 5 mutton chops, 6 full beard, 7 stubble, 8 handlebar, 9 walrus, 10 braided, 11 forked"""
    if v==1: return
    r=random.Random(3+v); z=mouthz(k); cz=FACE[k][6]; jw=FACE[k][3]; f=None; ax_=np.abs(g.X)
    hole=ell(g,(0,-.95,z-.01),(.17,.5,.060) if v!=3 else (.15,.5,.036)); ym=-.86
    def stache(w=.34,droop=.10,t=.075,up=0):
        o=None
        for s in(-1,1):
            for j in range(3): c=chain(g,[(s*.02,ym-.06,z+.125-j*.02),(s*w*.5,ym-.055,z+.105-j*.035),(s*w,ym+.05,z-droop*(.4+.5*j)+up)],(t,t,.018)); o=c if o is None else smin(o,c,.015)
        return o
    if v==2:
        f=stache(.40,.10,.092)
        for s in(-1,1): f=smin(f,chain(g,[(s*.36,ym+.02,z-.03),(s*.46,ym+.07,z-.03),(s*.50,ym+.09,z+.06)],(.050,.040,.018)),.02)
    if v==3:
        o=ell(g,(0,-.70,(z+cz)/2-.05),(.30,.60,(z-cz)/2+.20)); f=smax(smax(hd-.07,np.maximum(o,g.Y+.35),.04),-hole,.02); f=smin(f,stache(.27,.22,.058),.02)
        for x in(-.12,-.04,.05,.13): f=smin(f,chain(g,[(x,-.78,cz+.10),(x*.8,-.76,cz-.06),(x*.3,-.70,cz-.20)],(.09,.08,.016)),.02)
    if v in(4,6,7,10,11):
        line=np.interp(ax_[:,0,0],[0,.2,.45,.62,.8],[z+.17,z+.15,z+.02,-.06,.12])[:,None,None]
        reg=np.maximum(g.Z-line,g.Y-.12); d={4:.075,6:.13,7:.014,10:.085,11:.10}[v]; f=smax(smax(hd-d,reg,.04),-hole,.02)
    if v in(4,10,11):
        for i in range(46):    # locks, following the jaw down
            t=(i+.5)/46*2-1; a=t*78; x=math.sin(math.radians(a)); y=-math.cos(math.radians(a)); j=jw+.05
            p0=(x*j*.98,-.16+y*.60,(cz+.42-.34*(1-abs(t)))+.16*(i%2)+abs(t)*.32); L=.14*(1-.45*abs(t)); p1=(p0[0]*.90,p0[1]+.04,p0[2]-L*.6); p2=(p0[0]*.72,p0[1]+.10,p0[2]-L-.10-.08*r.random())
            f=smin(f,chain(g,[p0,p1,p2],(.085,.095,.014)),.02)
        f=smin(f,stache(.33,.20,.06) if v==4 else stache(.40,.24,.08),.025)
    if v==5:   # broad whiskers from the ear to the jaw, clean chin
        P=lambda s:[(s*.98,.14),(s*(jw*.80),.04),(s*(jw*.74),-.22),(s*(jw*.42),z+.06),(s*(jw*.40),z-.14),(s*(jw*.66),cz+.06),(s*1.02,cz+.20)]
        reg=np.minimum(poly(g.X,g.Z,P(1)),poly(g.X,g.Z,P(-1))); f=smax(hd-.085,np.maximum(reg,g.Y-.10),.05)
        for s in(-1,1):
            for i in range(24):
                u=i/23; a=math.radians(82-46*u+4*(i%2)); x=s*math.sin(a)*(jw+.07); y=-.12-math.cos(a)*.62; z0=.14-(.36+abs(z)*.55)*u-.13*(i%4)
                f=smin(f,chain(g,[(x,y,z0),(x*1.04,y-.02,z0-.17),(x*1.00,y+.02,z0-.34)],(.05,.075,.015)),.008)
    if v==6:   # a great bush: a broad mass under the jaw and three layers of waving locks down to the chest
        f=smin(f,ell(g,(0,-.34,cz-.06),(jw+.13,.46,.60)),.16); f=smin(f,ell(g,(0,-.40,cz-.44),(jw*.88,.38,.56)),.16); f=smax(f,-hole,.02)
        for i in range(27):     # long strands from the cheek and jaw, all waving the same way, spreading then drawn in
            t=(i+.5)/27*2-1; a=t*88; x,y=math.sin(math.radians(a)),-math.cos(math.radians(a)); R=jw+.09+.05*(i%2); q=abs(t)
            zt=(cz+.42)+q*(.10-cz-.42)*q; zb=(cz-1.02)+q*q*.95+.16*r.random()-.05*(i%3); w=lambda u: .050*math.sin(u*7.5+.5)
            P=[(x*R*(1+.16*math.sin(math.pi*min(1,u*1.15))-.42*u*u)+w(u)*u**.5,-.20+y*(.60+.06*math.sin(math.pi*u)-.10*u),zt+(zb-zt)*u) for u in(0,.17,.34,.5,.66,.82,1)]
            f=smin(f,chain(g,P,(.055,.085,.095,.10,.095,.075,.012)),.006)
        for i in range(9):      # short curls breaking the outline at the sides
            sd=(-1,1)[i%2]; u=i/8; x=sd*(jw+.17-.10*u); z0=cz+.42-.95*u; f=smin(f,chain(g,[(x*.95,-.20,z0),(x*1.10,-.22,z0-.13),(x*1.13+sd*.03,-.22,z0-.27)],(.09,.07,.012)),.015)
        f=smax(f,-ell(g,(0,-1.02,z-.02),(.15,.34,.052)),.015); f=smin(f,stache(.42,.26,.085),.02)
    if v==8:   # waxed tips, curled up
        f=stache(.36,.0,.10,.06)
        for s in(-1,1): f=smin(f,chain(g,[(s*.28,ym+.0,z+.05),(s*.44,ym+.04,z+.0),(s*.58,ym+.10,z+.07),(s*.62,ym+.12,z+.20),(s*.53,ym+.10,z+.26)],(.08,.072,.058,.045,.024)),.02)
    if v==9:   # hangs over the mouth and down past its corners
        for i in range(25):
            t=i/24*2-1; q=abs(t); w=.02*math.sin(i*2.1); P=[(t*.16,ym-.05,z+.17),(t*.36,ym-.10+.08*q,z+.10-.02*q),(t*.48+w,ym-.06+.13*q,z-.08-.12*q),(t*.50,ym-.01+.15*q,z-.17-.30*q*q)]; c=chain(g,P,(.06,.085,.075,.015)); f=c if f is None else smin(f,c,.012)
    if v==10:  # a short beard with one long plait and a ring
        for i in range(10): u=i/9; f=smin(f,ell(g,(.055*(-1)**i,-.72-.10*math.sin(u*2.4),cz-.10-.98*u),(.15-.045*u,.13,.105)),.004)
        mesh(G_,g,cap(g,(0,-.76,cz-1.03),(0,-.76,cz-1.08),.125),'white','ring'); f=smin(f,chain(g,[(0,-.76,cz-1.08),(.02,-.74,cz-1.20),(-.01,-.72,cz-1.34)],(.09,.10,.015)),.01)
    if v==11:  # two points
        for s in(-1,1):
            for i in range(9): a=2*math.pi*i/9; o=(.12*math.cos(a),.09*math.sin(a)); f=smin(f,chain(g,[(s*.26+o[0],-.56+o[1],cz+.10),(s*.32+o[0]*1.1,-.62+o[1],cz-.28),(s*.36+o[0]*.8,-.62+o[1],cz-.62),(s*(.46+.03*(i%2)),-.58,cz-1.00-.06*(i%3))],(.11,.115,.09,.014)),.010)
    mesh(G_,g,f,'stub' if v==7 else 'fur' if v>3 and v!=8 else 'leather','beard')        # beards have the colour of the hair; mustache and goatee are black
# ------------------------------------------------------------------ coats: Uniform, Doctor coat, Tank top, Leather, Flight suit, Work vest
def patch(g,b,o,P,th=.05): return np.maximum(np.maximum(np.abs(b-o)-th,poly(g.X,g.Z,P)),g.Y-.45)
def ring(g,c,R_,r,ry=1,tilt=0): 
    y=(g.Y-c[1])/ry; z=g.Z-c[2]-tilt*(g.Y-c[1]); q=np.sqrt(g.X-c[0])if 0 else np.sqrt((g.X-c[0])**2+y*y)-R_; return np.sqrt(q*q+z*z)-r
def flip(P): return [(-x,z) for x,z in P]
def coat(G_,g,v):
    nk=neck(g); bd=body(g,0,.07 if v==3 else 0)
    V=lambda w,zt,zb: np.maximum(np.abs(g.X)-w*np.clip((g.Z-zb)/(zt-zb),0,1)-.001,g.Y-.3)
    def skinny(): mesh(G_,g,smin(nk,bd-.0,.12) if v==3 else nk,'skin','neck')
    skinny()
    def shell(o,mat,cut,name='coat'): mesh(G_,g,smax(bd-o,-cut,.02) if cut is not None else bd-o,mat,name)
    def collar(R0,h,mat,open_=.2,z=-1.72,t=.05,flare=.12):
        q=np.sqrt(g.X**2+((g.Y-.30)/1.02)**2); rad=R0+flare*(g.Z-z)/h; s=smax(np.abs(q-rad)-t,np.abs(g.Z-z-.35*(g.Y-.3))-h,.05); gap=np.maximum(np.abs(g.X)-open_,g.Y-.1); mesh(G_,g,smax(s,-gap,.03),mat,'collar')
    if v==1:
        shell(.03,'grey',None,'shirt'); shell(.13,'cloth',V(.52,-1.6,-2.95)); collar(.60,.17,'leather',.24)
        for s in(-1,1):
            L=[(s*.18,-1.92),(s*.52,-1.86),(s*.60,-2.12),(s*.03,-2.98),(s*.0,-2.86)]; mesh(G_,g,patch(g,bd,.17,L,.035),'leather','lapel')
            mesh(G_,g,patch(g,bd,.17,[(s*.82,-1.9),(s*1.45,-2.1),(s*1.42,-2.28),(s*.80,-2.08)],.04) if 0 else np.maximum(np.abs(bd-.17)-.04,np.maximum(np.abs(np.abs(g.X)-1.12)-.32,np.abs(g.Y-.40)-.12))*1,'grey','epaulet') if s>0 else None
        mesh(G_,g,np.maximum(np.abs(bd-.15)-.035,np.maximum(poly(g.X,g.Z,[(.95,-3.25),(2.2,-2.72),(2.2,-2.98),(.95,-3.52)]),g.Y-1)),'grey','armband')
        for z in(-3.08,-3.3): mesh(G_,g,ball(g,(.07,-.52,z),.05),'black','button')
    if v==2:
        shell(.03,'grey',None,'shirt'); shell(.14,'cloth',V(.62,-1.6,-3.25)); collar(.56,.12,'cloth',.16,-1.70,.045)
        for s in(-1,1): mesh(G_,g,patch(g,bd,.19,[(s*.30,-1.80),(s*.66,-1.86),(s*.94,-2.22),(s*.70,-2.36),(s*.84,-2.46),(s*.06,-3.26),(s*.02,-3.1)],.035),'cloth','lapel')
        mesh(G_,g,patch(g,bd,.09,[(-.09,-1.98),(.09,-1.98),(.07,-2.12),(.13,-2.9),(0,-3.3),(-.13,-2.9),(-.07,-2.12)],.05),'black','tie')
        mesh(G_,g,patch(g,bd,.18,[(.70,-2.74),(1.16,-2.70),(1.16,-3.02),(.70,-3.06)],.03),'white','badge'); mesh(G_,g,patch(g,bd,.215,[(.76,-2.80),(.90,-2.79),(.90,-2.96),(.76,-2.97)],.02),'black','badgeface')
    if v==3:
        cut=np.minimum(V(.54,-1.7,-2.55),np.maximum(.86-np.abs(g.X)+.35*np.clip(-2.5-g.Z,0,1)*-1,-3.9-g.Z)); mesh(G_,g,smax(bd-.05,-cut,.03),'leather','tank')
    if v==4:
        shell(.03,'cloth',None,'tee'); shell(.16,'leather',V(.74,-1.6,-3.6)); collar(.66,.20,'leather',.34,-1.68,.055,.16)
        for s in(-1,1):
            mesh(G_,g,patch(g,bd,.22,[(s*.36,-1.78),(s*.74,-1.84),(s*1.10,-2.16),(s*.86,-2.36),(s*.96,-2.48),(s*.34,-3.4),(s*.16,-3.3)],.04),'leather','lapel')
            for z in range(4): mesh(G_,g,ball(g,(s*(1.02-.08*z),-.42+.05*(3-z),-2.40-.17*z),.035),'white','stud')
        mesh(G_,g,ring(g,(0,.26,-1.98),.55,.045,1,.42),'white','teeband')
    if v==5:
        shell(.10,'grey',V(.22,-1.6,-2.4)); collar(.58,.16,'grey',.14,-1.72,.06)
        mesh(G_,g,patch(g,bd,.13,[(-.03,-2.2),(.03,-2.2),(.03,-3.7),(-.03,-3.7)],.03),'black','zip')
        for s in(-1,1):
            mesh(G_,g,np.maximum(np.maximum(np.abs(bd-.17)-.05,np.abs(np.abs(g.X)-.80)-.13),-g.X*s),'leather','strap')
            mesh(G_,g,patch(g,bd,.24,[(s*.66,-2.42),(s*.94,-2.42),(s*.94,-2.60),(s*.66,-2.60)],.03),'white','buckle')
        mesh(G_,g,patch(g,bd,.13,[(.36,-2.72),(.98,-2.70),(.98,-2.92),(.36,-2.94)],.03),'black','nametape'); mesh(G_,g,patch(g,bd,.16,[(.42,-2.78),(.90,-2.77),(.90,-2.83),(.42,-2.84)],.02),'white','name')
        mesh(G_,g,np.maximum(np.abs(bd-.13)-.04,np.sqrt((g.X+1.62)**2+(g.Z+2.78)**2)-.20),'white','patch'); mesh(G_,g,np.maximum(np.abs(bd-.17)-.03,np.sqrt((g.X+1.62)**2+(g.Z+2.78)**2)-.11),'black','patch2')
    if v==6:
        shell(.05,'leather',V(.34,-1.6,-2.3),'shirt'); collar(.57,.13,'leather',.16,-1.72,.05)
        ves=np.maximum(np.abs(g.X)-1.10-.10*np.clip(-2.4-g.Z,0,1),.0-1); vv=smax(np.maximum(bd-.15,ves),-V(.60,-1.75,-3.3),.03); mesh(G_,g,vv,'grey','vest')
        for s in(-1,1):
            mesh(G_,g,np.maximum(np.maximum(np.maximum(np.abs(bd-.17)-.035,np.abs(np.abs(g.X)-.84)-.10),-g.X*s),g.Y-.7),'white','stripe')
        mesh(G_,g,patch(g,bd,.23,[(.62,-2.86),(1.06,-2.84),(1.06,-3.08),(.62,-3.10)],.03),'white','tag'); mesh(G_,g,patch(g,bd,.255,[(.68,-2.94),(1.0,-2.93),(1.0,-2.98),(.68,-2.99)],.02),'black','tagline')
    if v==7:   # Duster: a long coat with a storm flap, open over a shirt and braces
        shell(.03,'cloth',None,'shirt'); collar(.55,.12,'cloth',.16,-1.72,.045)
        for s in(-1,1): mesh(G_,g,np.maximum(np.maximum(np.maximum(np.abs(bd-.06)-.035,np.abs(np.abs(g.X)-.40)-.075),-g.X*s),g.Y-.5),'black','brace')
        shell(.19,'grey',V(.80,-1.6,-5.2)); collar(.70,.20,'grey',.40,-1.68,.055,.18)
        for s in(-1,1):
            mesh(G_,g,patch(g,bd,.25,[(s*.44,-1.80),(s*.80,-1.86),(s*1.16,-2.20),(s*.92,-2.42),(s*1.02,-2.54),(s*.66,-3.5),(s*.56,-3.4)],.04),'grey','lapel')
        fl=np.maximum(np.abs(bd-.24)-.045,-(g.Z+2.62-.10*np.cos(g.X*3))); fl=np.maximum(fl,.98-np.abs(g.X)); mesh(G_,g,fl,'grey','flap')
    if v==8:   # Poncho with two woven bands
        q=np.sqrt(g.X**2+((g.Y-.34)/.80)**2); th=np.arctan2(g.X,-(g.Y-.34)); dn=np.clip(-1.72-g.Z,0,3); rad=.50+.98*dn**.62; po=(q-rad)*.62-.028*np.cos(9*th+.5)*np.clip(dn,0,1)
        po=np.maximum(po,g.Z+1.72); mesh(G_,g,po,'cloth','poncho'); m_=dn+.10*np.cos(2*th)
        for a_,b_,mt in((.55,.74,'leather'),(.92,1.02,'leather')): mesh(G_,g,np.maximum(np.abs(po-.02)-.03,np.maximum(a_-m_,m_-b_)),mt,'band')
        collar(.50,.10,'cloth',.0,-1.74,.06,.10); mesh(G_,g,patch(g,po,.03,[(-.03,-1.7),(.03,-1.7),(.0,-2.25)],.03),'black','slit')
    if v==9:   # Bomber with a fleece collar
        shell(.03,'cloth',None,'tee'); shell(.21,'leather',V(.34,-1.6,-2.7)); rr=random.Random(4); fc=None
        for i in range(120):
            a_=rr.uniform(-math.pi*.90,math.pi*.90); u=rr.random(); R_=.60+.30*u; c=(math.sin(a_)*R_,.30-math.cos(a_)*R_*.96,-1.60-.34*u+(-.30*max(0,math.cos(a_))**6)); b_=ball(g,c,rr.uniform(.12,.17)); fc=b_ if fc is None else smin(fc,b_,.02)
        mesh(G_,g,fc,'hair','fleece'); mesh(G_,g,patch(g,bd,.24,[(-.025,-2.6),(.025,-2.6),(.025,-3.7),(-.025,-3.7)],.03),'white','zip')
        for s in(-1,1): mesh(G_,g,patch(g,bd,.23,[(s*.60,-2.96),(s*.98,-2.90),(s*.99,-2.94),(s*.61,-3.0)],.03),'white','pocket')
    if v==10:  # Space suit: ring collar, chest box, hoses
        shell(.24,'cloth',None); ty=lambda R_,r_,z_: np.sqrt((np.sqrt(g.X**2+((g.Y-.30)/1.0)**2)-R_)**2+(g.Z-z_-.12*(g.Y-.3))**2)-r_
        mesh(G_,g,ty(.74,.13,-1.78),'white','ring'); mesh(G_,g,ty(.80,.075,-1.95),'black','seal'); mesh(G_,g,ty(.70,.055,-1.63),'black','lip')
        for s in(-1,1): mesh(G_,g,np.maximum(np.abs(bd-.26)-.05,np.abs(np.abs(g.X)-1.22)-.055)if s>0 else bd+9,'leather','seam')
        mesh(G_,g,box(g,(0,-.72,-2.92),(.46,.14,.26),.05),'white','box'); 
        for i,x in enumerate((-.28,-.10)): mesh(G_,g,ball(g,(x,-.86,-2.84),.062),'black','knob')
        mesh(G_,g,box(g,(.20,-.86,-2.84),(.16,.03,.07),.01),'black','screen'); mesh(G_,g,box(g,(0,-.86,-3.04),(.34,.03,.025),.01),'black','slot')
        for s in(-1,1): h_=chain(g,[(s*.40,-.70,-2.98),(s*.78,-.78,-3.05),(s*1.00,-.56,-2.72),(s*.84,-.40,-2.18)],(.075,.08,.08,.075))-.014*np.cos((g.Z+g.X*s)*46); mesh(G_,g,h_,'grey','hose')
    if v==11:  # Dress suit with a bow tie
        shell(.04,'white',None,'shirt'); collar(.55,.13,'white',.12,-1.72,.045); shell(.15,'leather',V(.60,-1.6,-3.3)); collar(.62,.12,'leather',.40,-1.74,.045)
        for s in(-1,1):
            mesh(G_,g,patch(g,bd,.20,[(s*.32,-1.80),(s*.68,-1.86),(s*.98,-2.24),(s*.74,-2.36),(s*.88,-2.46),(s*.07,-3.30),(s*.02,-3.14)],.035),'leather','lapel')
            mesh(G_,g,cap(g,(s*.05,-.46,-1.96),(s*.24,-.42,-1.96),.035,.115),'black','bow')
        mesh(G_,g,ball(g,(0,-.50,-1.96),.065),'black','knot'); mesh(G_,g,patch(g,bd,.18,[(.84,-2.62),(1.16,-2.58),(1.10,-2.46),(1.00,-2.54),(.92,-2.46)],.03),'white','square')
        for z in(-2.35,-2.62,-2.9): mesh(G_,g,ball(g,(0,-.44-.05*(z<-2.5),z),.035),'black','stud')
# ------------------------------------------------------------------ extras: Shades, Grey beard, Pipe, Bandolier, Eyepatch
def extra(G_,g,gb,hd,k,v):
    sw=FACE[k][0]; z=mouthz(k); cz=FACE[k][6]
    if v==2:
        for s in(-1,1):
            P=[(s*.08,.19),(s*.56,.21),(s*.58,.02),(s*.50,-.14),(s*.18,-.14),(s*.08,-.0)]; y=-.93+.28*np.clip(np.abs(g.X)-.25,0,1)**1.3
            mesh(G_,g,np.maximum(poly(g.X,g.Z,P),np.abs(g.Y-y)-.028),'black','frame'); Q=[(s*.13,.15),(s*.52,.165),(s*.53,.02),(s*.47,-.10),(s*.20,-.10),(s*.13,.0)]; mesh(G_,g,np.maximum(poly(g.X,g.Z,Q),np.abs(g.Y-y+.02)-.026),'black','lens'); mesh(G_,g,np.maximum(np.maximum(poly(g.X,g.Z,Q),np.abs(g.Y-y+.055)-.02),np.abs((g.X-s*.33)-(g.Z-.03)*.9-.02)-.035),'glow','glint')
            mesh(G_,g,chain(g,[(s*.56,-.80,.15),(s*(sw+.03),-.30,.14),(s*(sw+.05),.10,.12)],(.032,.032,.03)),'black','arm')
        mesh(G_,g,cap(g,(-.1,-.96,.12),(.1,-.96,.12),.032),'black','bridge')
    if v==3:   # a bandana over the nose, tied behind, hanging to a ragged point
        X=np.abs(g.X[:,0,0]); top=np.interp(X,[0,.10,.30,.60,.95],[.05,.03,-.15,-.10,-.02])[:,None,None]
        th=np.arctan2(g.X,-(g.Y+.12)); tip=cz-.86
        low=np.clip((-.30-g.Z)/(-.30-tip),0,1)                                   # 0 at the cheeks, 1 at the tip
        rx=(FACE[k][2]+.17)*(1-.52*low**1.5); ry=.80-.22*low
        rip=.045*low*(np.cos(9*th+.6)+.6*np.cos(15*th+1.7))+.012*np.cos(7*th)
        cone=(np.sqrt((g.X/rx)**2+((g.Y+.12)/ry)**2)-1)*.62-rip
        cone=np.maximum(cone,g.Z+.22)
        f=smin(hd-.075,cone,.10); f=smin(f,ell(g,(0,-.93,-.20),(.17,.20,.24)),.08)
        hem=np.interp(g.X[:,0,0],[-.80,-.58,-.47,-.36,-.26,-.17,-.04,.08,.19,.27,.40,.50,.62,.80],[cz+.55,cz+.18,cz+.06,cz-.24,cz-.16,cz-.52,tip+.02,tip-.02,cz-.50,cz-.34,cz-.22,cz+.08,cz+.14,cz+.55])[:,None,None]
        f=smax(f,np.maximum(np.maximum(g.Z-top,hem-g.Z),g.Y-.02),.03); mesh(G_,g,f,'band','bandana')
        strip=np.maximum(np.maximum(np.abs(np.minimum(hd,skull(g,k,0))-.045)-.035,np.abs(g.Z+.20+.10*g.Y)-.12),-g.Y-.05); mesh(G_,g,strip,'band','tie')
        kx=-.34; mesh(G_,g,ell(g,(kx,1.02,-.34),(.17,.14,.13)),'band','knot')
        for q in((-.80,1.10,-.70),(-.62,1.14,-.98)): mesh(G_,g,chain(g,[(kx,1.02,-.34),((kx+q[0])/2-.06,1.08,(q[2]-.34)/2+.05),q],(.05,.09,.06)),'band','tail')
    if v==4:
        P=[(.13,-.88,z),(.34,-1.12,z-.05),(.50,-1.26,z-.16)]; mesh(G_,g,chain(g,P,(.030,.032,.036)),'black','stem')
        b=cap(g,(.53,-1.29,z-.20),(.55,-1.30,z+.05),.085,.105); b=np.maximum(b,g.Z-(z+.08)); mesh(G_,g,smax(b,-cap(g,(.55,-1.30,z+.02),(.55,-1.30,z+.3),.07),.01),'leather','bowl'); mesh(G_,g,ball(g,(.55,-1.30,z+.03),.06),'glow','ember')
        for j in range(5): a=j*1.1; mesh(G_,g,ball(g,(.57+.06*math.sin(a),-1.28,z+.22+j*.125),.030+.012*j),'white','smoke')
    if v==5:
        bd=body(gb); d=((gb.X+1.02)*.66+(gb.Z+2.02)*.75); ax=((gb.X+1.02)*.75-(gb.Z+2.02)*.66)   # band runs down to the right
        band=np.maximum(np.maximum(np.abs(bd-.24)-.045,np.abs(d)-.16),gb.Y-.75); mesh(G_,gb,band,'leather','band')
        for i in range(7):
            t=.12+i*.25; x,zz=-1.02+.75*t,-2.02-.66*t; 
            ln=np.abs(ax-t)-.075; c=np.maximum(np.sqrt((bd-.31)**2+(ax-t)**2)-.075,np.abs(d)-.20); mesh(G_,gb,np.maximum(c,gb.Y-.6),'white','round')
    if v==6:
        s=-1; P=[(s*.12,.20),(s*.50,.22),(s*.56,.05),(s*.42,-.17),(s*.24,-.17),(s*.12,-.0)]; y=-.90+.30*np.clip(np.abs(g.X)-.25,0,1)**1.2
        mesh(G_,g,np.maximum(poly(g.X,g.Z,P),np.abs(g.Y-y)-.05),'leather','patch')
        d=np.abs((g.Z-.13)-.42*(g.X+.35))-.028; mesh(G_,g,np.maximum(np.maximum(np.abs(np.minimum(hd,skull(g,k,.0))-.03)-.035,d),np.where(g.X>-.40,-1,1)*.1-.0),'black','cord'); 
        d=np.abs((g.Z-.10)+.10*(g.X+.35))-.026; mesh(G_,g,np.maximum(np.maximum(np.abs(np.minimum(hd,skull(g,k,.0))-.03)-.035,d),g.X+.42),'black','cord2')
    more(G_,g,gb,hd,k,v)
HAT=None
def more(G_,g,gb,hd,k,v):
    """7 western hat, 8 officer cap, 9 knit cap, 10 goggles, 11 glasses, 12 cigar, 13 headset, 14 scarf, 15 scar, 16 optic"""
    global HAT
    sw,sh=FACE[k][:2]; z=mouthz(k)
    if v in(7,8,9) and HAT is None: HAT=Grid(-2.0,2.0,-1.9,2.0,.0,2.35,.027)
    h=HAT; tilt=lambda a,y0,z0: ((h.Y-y0)*math.cos(a)+(h.Z-z0)*math.sin(a),-(h.Y-y0)*math.sin(a)+(h.Z-z0)*math.cos(a))       # turned hat space: Y back, Z up; a>0 dips the front
    topz=.36+sh
    if v==7:
        Y,Z=tilt(.17,.12,.80); X=h.X; q=np.sqrt((X/1.62)**2+(Y/1.42)**2); curl=.34*(X/1.62)**2*np.abs(X/1.62)-.06*(Y/1.42)**2
        br=np.maximum((q-1)*1.2,np.abs(Z-curl)-.045); top=topz-.80+.46
        t_=np.clip(Z/top,0,1); rx,ry=sw+.17-.16*t_,1.06-.18*t_; cr=(np.sqrt((X/rx)**2+(Y/ry)**2)-1)*.75; roof=top-.30*np.exp(-(X/.20)**2)*np.clip(.8-Y*.3,.4,1.1)-.10*np.clip(Y,0,1)
        cr=smax(smax(cr,Z-roof,.10),-Z,.02); 
        mesh(G_,h,br,'grey','brim'); mesh(G_,h,cr,'grey','crown'); mesh(G_,h,np.maximum(np.abs((np.sqrt((X/rx)**2+(Y/ry)**2)-1)*.75)-.035,np.abs(Z-.13)-.075),'black','hatband')
    if v==8:
        Y,Z=tilt(.13,.12,.72); X=h.X; q=np.sqrt((X/(sw+.13))**2+(Y/1.07)**2); mesh(G_,h,np.maximum((q-1)*.8,np.abs(Z-.17)-.17),'leather','capband')
        c=np.sqrt((X/(sw+.42))**2+((Y+.02)/1.30)**2+((Z-.50)/.27)**2)-1; c=np.maximum(c*.27,.30-Z-.12*Y); mesh(G_,h,c,'cloth','captop')
        vz=np.maximum(np.maximum(np.sqrt((X/(sw+.02))**2+((Y+.86)/.62)**2)-1,np.abs(Z-.02+.34*(-.86-Y)*.8+.10*X**2)-.035),Y+.92); mesh(G_,h,vz,'black','visor')
        mesh(G_,h,np.maximum(np.sqrt((X/.17)**2+((Z-.32)/.20)**2)-1,np.abs(Y+1.12)-.10)*.17,'white','badge'); mesh(G_,h,np.maximum(np.sqrt((X/.07)**2+((Z-.32)/.09)**2)-1,np.abs(Y+1.16)-.10)*.07,'black','star')
    if v==9:
        Y,Z=tilt(-.10,.12,.62); X=h.X; th=np.arctan2(X,-Y); e_=np.sqrt((X/(sw+.17))**2+(Y/1.11)**2+(np.clip(Z,0,9)/(topz-.62+.26))**2)-1
        b=e_*.8-.022*np.cos(34*th)*np.clip(1.1-Z,0,1); mesh(G_,h,np.maximum(b,.10-Z),'band','knit')
        cf=np.abs((np.sqrt((X/(sw+.20))**2+(Y/1.14)**2)-1)*.85-.018*np.cos(34*th))-.075; mesh(G_,h,smax(cf,np.abs(Z-.15)-.18,.05),'band','cuff')
    if v==10:  # pushed up on the forehead
        for s in(-1,1):
            c=E_(s*.32,-.80,.62); ax=E_(s*.22,-.90,.36); ax=ax/np.linalg.norm(ax); d=(g.X-c[0])*ax[0]+(g.Y-c[1])*ax[1]+(g.Z-c[2])*ax[2]; R_=np.sqrt(np.maximum((g.X-c[0])**2+(g.Y-c[1])**2+(g.Z-c[2])**2-d*d,0))
            mesh(G_,g,np.maximum(np.maximum(R_-.29,np.abs(d-.05)-.17),.17-R_),'leather','cup'); mesh(G_,g,np.maximum(R_-.215,np.abs(d-.10)-.03),'white','lens'); mesh(G_,g,np.maximum(np.maximum(R_-.20,np.abs(d-.14)-.02),np.abs((g.X-c[0])-(g.Z-c[2])*.8+.03)-.03),'black','glint')
        mesh(G_,g,cap(g,(-.08,-1.02,.66),(.08,-1.02,.66),.055),'black','bridge')
        mesh(G_,g,np.maximum(np.maximum(np.abs(skull(g,k,.15))-.035,np.abs(g.Z-.60+.16*g.Y)-.10),-.52-g.Y),'leather','strap')
    if v==11:
        for s in(-1,1):
            q=np.sqrt((g.X-s*.32)**2+(g.Z-.03)**2); y=-.93+.24*np.clip(np.abs(g.X)-.25,0,1)**1.3; mesh(G_,g,np.maximum(np.abs(q-.225)-.030,np.abs(g.Y-y)-.03),'black','rim')
            mesh(G_,g,chain(g,[(s*.54,-.82,.08),(s*(sw+.03),-.30,.10),(s*(sw+.05),.10,.10)],(.026,.026,.026)),'black','arm')
        mesh(G_,g,chain(g,[(-.10,-.98,.05),(0,-1.02,.10),(.10,-.98,.05)],(.028,.030,.028)),'black','bridge')
    if v==12:
        A_,B_=E_(.12,-.86,z-.01),E_(.74,-1.34,z-.10); mesh(G_,g,cap(g,A_,B_,.075,.095),'leather','cigar'); C_=A_+(B_-A_)*.36; D_=A_+(B_-A_)*.40; mesh(G_,g,cap(g,C_,D_,.092),'white','label'); mesh(G_,g,cap(g,B_,B_+(B_-A_)*.09,.098),'glow','ash')
        for j in range(6): a=j*1.05; mesh(G_,g,ball(g,(.82+.07*math.sin(a),-1.36,z+.12+j*.13),.030+.012*j),'white','smoke')
    if v==13:
        x=-(sw+.10); mesh(G_,g,ell(g,(x-.02,.08,.02),(.13,.24,.29)),'leather','cup'); mesh(G_,g,ell(g,(x-.13,.06,.02),(.05,.12,.15)),'white','cap')
        mesh(G_,g,chain(g,[(x-.06,-.10,-.14),(x+.06,-.55,z-.06),(-.34,-.98,z-.10),(-.20,-1.03,z-.09)],(.030,.030,.030,.030)),'black','boom'); mesh(G_,g,ell(g,(-.17,-1.04,z-.09),(.10,.07,.075)),'black','mic')
        mesh(G_,g,chain(g,[(x-.04,.10,.28),(x+.0,.14,.62)],(.045,.035)),'black','band'); mesh(G_,g,chain(g,[(x-.05,.16,.26),(x-.12,.20,.95)],(.022,.016)),'black','aerial')
    if v==14:
        q=np.sqrt(gb.X**2+((gb.Y-.26)/1.0)**2); th=np.arctan2(gb.X,-(gb.Y-.26)); f=None
        for zc,R_,r_ in((-1.80,.66,.20),(-2.02,.76,.21)): c=np.sqrt((q-R_)**2+((gb.Z-zc-.10*np.sin(th*1.0+.6)-.10*(gb.Y-.26))*.95)**2)-r_-.020*np.cos(7*th+gb.Z*16); f=c if f is None else smin(f,c,.03)
        mesh(G_,gb,f,'band','scarf'); t_=smax(box(gb,(-.46,-.70,-2.72),(.21,.09,.58),.06),-9+gb.Y*0,.01)-.015*np.cos(gb.X*40); mesh(G_,gb,t_,'band','tail'); mesh(G_,gb,ell(gb,(-.44,-.70,-2.10),(.22,.17,.19)),'band','scarfknot')
        for u in(-3.06,-3.18): mesh(G_,gb,np.maximum(np.abs(box(gb,(-.46,-.70,-2.72),(.21,.09,.58),.06)-.02)-.02,np.abs(gb.Z-u)-.03),'black','stripe')
    if v==15:  # stitched, across the cheek on the near side
        L=[(-.58,-.06),(-.50,-.20),(-.38,-.32),(-.25,-.50)]
        def line(P,w): 
            o=None
            for a,b in zip(P,P[1:]):
                dx,dz=b[0]-a[0],b[1]-a[1]; t=np.clip(((g.X-a[0])*dx+(g.Z-a[1])*dz)/(dx*dx+dz*dz),0,1); q=np.sqrt((g.X-a[0]-t*dx)**2+(g.Z-a[1]-t*dz)**2)-w; o=q if o is None else np.minimum(o,q)
            return o
        f=line(L,.026)
        for u,v_ in((-.52,-.17),(-.42,-.29),(-.32,-.41)): f=np.minimum(f,line([(u-.065,v_-.085),(u+.065,v_+.085)],.020))
        mesh(G_,g,np.maximum(np.maximum(f,np.abs(hd-.01)-.045),g.Y+.2),'black','scar')
    if v==16:  # a machine eye on a strap
        c=(-.33,-.88,.06); q=np.sqrt((g.X-c[0])**2+(g.Z-c[2])**2); mesh(G_,g,np.maximum(q-.25,np.abs(g.Y+.86)-.10),'leather','base'); mesh(G_,g,np.maximum(q-.185,np.abs(g.Y+1.03)-.12),'white','barrel'); mesh(G_,g,np.maximum(q-.115,np.abs(g.Y+1.14)-.04),'black','lens'); mesh(G_,g,ball(g,(-.37,-1.18,.10),.035),'glow','spark')
        d=np.abs((g.Z-.10)+.06*(g.X+.35))-.055; mesh(G_,g,np.maximum(np.maximum(np.abs(np.minimum(hd,skull(g,k,.0))-.03)-.035,d),np.maximum(g.X+.50,-g.Y*0-9)),'black','strap'); d=np.abs((g.Z-.14)-.42*(g.X+.33))-.045; mesh(G_,g,np.maximum(np.maximum(np.abs(np.minimum(hd,skull(g,k,.0))-.03)-.035,d),-.16-g.X),'black','strap2')
        mesh(G_,g,chain(g,[(-.52,-.84,.16),(-.62,-.80,.34),(-.70,-.50,.36)],(.030,.030,.030)),'black','wire')
# ------------------------------------------------------------------
LIFT=.24          # shoulders sit a little higher than they were sculpted
HG=BG=None
def bust(lk,hh=.026,bh=.029):
    global HG,BG
    if HG is None: HG=Grid(-1.35,1.35,-1.5,1.35,-2.05,2.15,hh); BG=Grid(-2.05,2.05,-1.10,1.4,-3.75,-.80,bh)
    g=G('bust'); k=lk['face']; hd=lips(HG,head(HG,k),k)
    f=hd
    for s in(-1,1): f=smin(f,ear(HG,k,s),.03)
    mesh(g,HG,f,'skin','head'); eyes(g,HG,k,lk['eyes']); hair(g,HG,k,lk['hair'])
    if lk['prop']!=3: mouth(g,HG,hd,k,lk['mouth'])
    if 1: beard(g,HG,hd,k,lk['beard'])
    n=len(g.o); coat(g,BG,lk['coat']); low=g.o[n:]; n=len(g.o); extra(g,HG,BG,hd,k,lk['prop'])
    if lk['prop'] in(5,14): low+=g.o[n:]
    for o in low: o.location.z+=LIFT
    return g
AZ,EL=-17,4
def view(name,size,az=AZ,el=EL,box=(-2.0,2.0,-2.92,1.98),**k):
    h=box[3]-box[2]; w=h; c=(box[0]+box[1])/2; return shoot('out/'+name,az,el,fit=(size,size),pad=0,bbox=(c-h/2,c+h/2,box[2],box[3]),light=(-.85,-.80,.72),**k)
D=dict(face=1,hair=1,eyes=1,mouth=1,beard=1,coat=1,prop=1)
def look(s): return dict(zip(('face','hair','beard','coat','prop','eyes','mouth'),s))
def render(lk,name,size=140):
    reset(); mats(); bust(lk); return view(name,size)

# ------------------------------------------------------------------ ink for faces
import ink as INK, cv2
def strands(d,t,div,ss,a,e,gap=None):
    """a beard in lines that run down the face and draw together at the tip: broken in the light, close and heavy in the shade"""
    H_,W_=d['z'].shape; gap=gap or (7.4 if W_/ss>=100 else 6.2); c=d['cam']; k=d['ppu']; X=((np.arange(W_)+.5-W_/2)/ss/k+c[0])[None,:]; Y=((H_/2-np.arange(H_)-.5)/ss/k+c[1])[:,None]; Z=c[2]-np.where(d['z']<1e3,d['z'],c[2])
    r=(math.cos(a),math.sin(a),0); b=(math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)); u=(-math.sin(a)*math.sin(e),math.cos(a)*math.sin(e),math.cos(e))
    P=[X*r[i]+Y*u[i]+Z*b[i] for i in range(3)]; P=[q[ss//2::ss,ss//2::ss] for q in P]
    th=np.arctan2(P[0],-(P[1]-.10)); low=np.clip(-.9-P[2],0,1.2); n=2.4*k*.80/gap
    ph=n*(th*(1-.12*low)+.075*np.sin(P[2]*6.5+th*1.5)+.03*np.sin(P[2]*14+th*5))
    f=np.floor(ph); g=np.maximum(np.abs(np.diff(ph,axis=1,append=ph[:,-1:])),1e-3)
    fr=ph-f; one=np.roll(f,-1,1)!=f; two=one|(np.roll(one,1,1)&(g<.42))
    q=np.sin(f*12.9898)*43758.5453; q=q-np.floor(q); dash=np.sin(P[2]*k*.42+q*6.28)                  # each strand has its own breaks
    o=np.ones(t.shape,np.uint8); o[one&(dash<.30)&(t>.80)]=0; o[one&(t<=.80)&(t>.40)]=0; o[(one&(dash<.2)|two&(dash>=.2))&(t<=.44)&(t>.20)]=0
    o[(t<=.20)&~(one&(dash>.35))]=0; o[div<-.40]=0
    return o
def ink_face(d,step=6,az=AZ,el=EL,ss=3,backdrop=True,grey=False,raw=False):
    """1 bit portrait. All hatching runs one way, against the backdrop. Skin gets shade, outlines and the
    edge of the nose, no creases. Hair is black in its grooves and shadows with paper white lights."""
    q=INK.prep(d); T=cv2.GaussianBlur(q['tone'].astype(np.float32),(0,0),.55); m=q['mask']; h,w=m.shape
    names=list(M); hm=np.where(d['a']>.5,np.rint(d['mat']),0).astype(int); hid=np.rint(d['id']).astype(int)
    cov=lambda *n: INK.down(np.isin(hm,[names.index(x)+1 for x in n]).astype(float),ss)
    y,x=np.mgrid[:h,:w]; ph=(x-y)%4
    alb={'skin':.80,'cloth':.80,'white':.82,'grey':.27,'hair':.24,'mid':.42}
    t=T/.80
    lo=np.where(cov('skin','stub')>.5,1,0)
    def tone(t,a,b,c):
        if grey: return np.where(t>a*.86,1,np.where(t>c*1.5,2,0)).astype(np.uint8)
        return np.where(t>a,1,np.where(t>b,ph!=0,np.where(t>c,ph>1,0))).astype(np.uint8)
    img=tone(t,.62,.30,.10)
    img=np.where(cov('skin','stub')>.5,tone(t,.56,.25,.10),img); img=np.where(cov('grey')>.5,tone(T/.27,1.12,.42,.16),img)
    k,lab,st,_=cv2.connectedComponentsWithStats((img==0).astype(np.uint8),connectivity=8); img[(st[lab,4]<=3)]=1
    a,e=math.radians(az),math.radians(el); n=q['n']; right=(math.cos(a),math.sin(a),0); up=(-math.sin(a)*math.sin(e),math.cos(a)*math.sin(e),math.cos(e))
    nx=sum(n[...,i]*right[i] for i in range(3)).astype(np.float32); nz=sum(n[...,i]*up[i] for i in range(3)).astype(np.float32)
    div=(np.roll(nx,-1,1)-np.roll(nx,1,1)-(np.roll(nz,-1,0)-np.roll(nz,1,0)))*(w/140)**.5
    inner=cv2.erode(m.astype(np.uint8),np.ones((3,3),np.uint8))>0
    H=(cov('hair','fur')>.5); th=T/.24
    hr=tone(th,.92,.45,.26); hr=np.where((div<-.16)&(th<1.25),0,hr); hr=np.where((div<-.34),0,hr); img=np.where(H,hr,img)
    B=(cov('beard','leather')>.5); img=np.where(B,((div>.50)&(T/.06>.45)&inner).astype(np.uint8),img)
    hp=div-cv2.GaussianBlur(div,(0,0),3.0*(w/140)**.5); bd=B&(cov('beard')>.5)&(img==0)&inner
    if grey: img[bd&(((hp>.14)&(T/.05>.80))|(hp>.30))]=2      # a sheen on the strands of a beard, on the shadow side too
    else:                                                      # white strands, thinner in the shadow
        st_=(bd&(((hp>.20)&(T/.05>.80))|(hp>.27))).astype(np.uint8); k,lab,st,_=cv2.connectedComponentsWithStats(st_,connectivity=8); img[(st_>0)&(st[lab,4]>=3)]=1
    N=(cov('band')>.5); tb=T/.30; img=np.where(N,np.where((tb>1.08)&(div>-.10),1,np.where((tb>.30)&(div>-.30),2 if grey else ph>1,0)),img) if N.any() else img
    g2=(cov('grey')>.5)&(div<-.40)&inner; img[g2]=0
    # lines: one thing in front of another, and folds of skin such as the side of the nose
    z=np.where(hid>0,d['z'],1e3); fold=np.zeros(z.shape,bool); sk=np.isin(hm,[names.index('skin')+1])
    bk=(math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)); face_=sum(d['n'][...,i]*bk[i] for i in range(3))
    for ax in(0,1):
        s1=[slice(None)]*2; s2=[slice(None)]*2; s1[ax]=slice(0,-1); s2[ax]=slice(1,None); s1,s2=tuple(s1),tuple(s2)
        far=np.where(z[s1]>z[s2],face_[s1],face_[s2]); j=sk[s1]&sk[s2]&(np.abs(z[s1]-z[s2])*d['ppu']>.9)&(far>.40); fold[s2]|=j
    lines=(q['occ']>=.30)|(INK.down(fold.astype(float),ss)>=.20)|((q['crease']>=.34)&(cov('cloth','grey','white')>.5)&~H)
    dk=(B|(cov('black')>.4)); lines&=~(cov('glow')>.34)
    img[lines&~dk]=0; img[lines&dk&(cov('black')<.4)]=1
    Cr=cov('crop')>.5; img[Cr&(y%2==0)&((x+y)%4==0)]=0; img[Cr&(y%2==0)&((x+y)%4==0)&(t<.2)]=1
    Sb=cov('stub')>.5; img[Sb&((x+2*y)%5==0)]=0
    F=cov('fur')>.5
    if F.any(): img=np.where(F,strands(d,T/.24,div,ss,a,e),img)
    if F.any():                                                # a line where a beard meets the skin
        sk1=cv2.dilate((cov('skin','stub')>.5).astype(np.uint8),np.array([[0,1,0],[1,1,1],[0,1,0]],np.uint8))>0; img[F&sk1]=0
    if not grey:                                               # a clear rim round eyes and mouth, or the hatching swallows them
        ft=cv2.dilate((cov('black')>.36).astype(np.uint8),np.ones((3,3),np.uint8))>0; img[ft&(cov('skin','stub')>.5)&~lines]=1
    img[cov('glow')>.42]=1; img[cov('white')>.6]=1; img[cov('black')>.36]=0
    img[(cov('beard')>.40)&~B]=0
    g=cv2.dilate(m.astype(np.uint8),np.array([[0,1,0],[1,1,1],[0,1,0]],np.uint8))>0
    if raw: return np.where(m,img,0).astype(np.uint8),m,g,hid,z
    bg=((x+y)%step!=0).astype(np.uint8) if backdrop else np.ones((h,w),np.uint8)
    o=np.where(m,img,np.where(g,0,bg)); return np.where(o==2,124,o*255).astype(np.uint8)

TIGHT=(-2.0,2.0,-2.16,1.96)       # closer crop for the small sizes
def shots(lk,name,sizes=(140,88)):
    reset(); mats(); bust(lk); return {s:view('%s_%d'%(name,s),s,**({} if s>=100 else dict(box=TIGHT))) for s in sizes}
