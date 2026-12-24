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
    for n,a in(('skin',.80),('hair',.24),('beard',.05),('cloth',.80),('grey',.27),('leather',.07),('band',.30),('fur',.24)):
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
    if v!=3 and v!=2: pass
    mesh(G_,g,f,'hair','hair')
# ------------------------------------------------------------------ beards
def beard(G_,g,hd,k,v):
    """2 mustache, 3 goatee, 4 short beard, 5 mutton chops, 6 full beard"""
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
    if v in(4,6):
        line=np.interp(ax_[:,0,0],[0,.2,.45,.62,.8],[z+.17,z+.15,z+.02,-.06,.12])[:,None,None]
        reg=np.maximum(g.Z-line,g.Y-.12); d={4:.075,6:.13}[v]; f=smax(smax(hd-d,reg,.04),-hole,.02)
    if v==4:
        for i in range(46):    # locks, following the jaw down
            t=(i+.5)/46*2-1; a=t*78; x=math.sin(math.radians(a)); y=-math.cos(math.radians(a)); j=jw+.05
            p0=(x*j*.98,-.16+y*.60,(cz+.42-.34*(1-abs(t)))+.16*(i%2)+abs(t)*.32); L=.14*(1-.45*abs(t)); p1=(p0[0]*.90,p0[1]+.04,p0[2]-L*.6); p2=(p0[0]*.72,p0[1]+.10,p0[2]-L-.10-.08*r.random())
            f=smin(f,chain(g,[p0,p1,p2],(.085,.095,.014)),.02)
        f=smin(f,stache(.33,.20,.06),.025)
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
    mesh(G_,g,f,'fur' if v>3 else 'leather','beard')        # beards have the colour of the hair; mustache and goatee are black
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
# ------------------------------------------------------------------
LIFT=.24          # shoulders sit a little higher than they were sculpted
HG=BG=None
def bust(lk,hh=.026,bh=.029):
    global HG,BG
    if HG is None: HG=Grid(-1.35,1.35,-1.5,1.35,-2.05,2.15,hh); BG=Grid(-2.05,2.05,-.75,1.4,-3.75,-.80,bh)
    g=G('bust'); k=lk['face']; hd=lips(HG,head(HG,k),k)
    f=hd
    for s in(-1,1): f=smin(f,ear(HG,k,s),.03)
    mesh(g,HG,f,'skin','head'); eyes(g,HG,k,lk['eyes']); hair(g,HG,k,lk['hair'])
    if lk['prop']!=3: mouth(g,HG,hd,k,lk['mouth'])
    if 1: beard(g,HG,hd,k,lk['beard'])
    n=len(g.o); coat(g,BG,lk['coat']); low=g.o[n:]; n=len(g.o); extra(g,HG,BG,hd,k,lk['prop'])
    if lk['prop']==5: low+=g.o[n:]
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
    lo=np.where(cov('skin')>.5,1,0)
    def tone(t,a,b,c):
        if grey: return np.where(t>a*.86,1,np.where(t>c*1.5,2,0)).astype(np.uint8)
        return np.where(t>a,1,np.where(t>b,ph!=0,np.where(t>c,ph>1,0))).astype(np.uint8)
    img=tone(t,.62,.30,.10)
    img=np.where(cov('skin')>.5,tone(t,.56,.25,.10),img); img=np.where(cov('grey')>.5,tone(T/.27,1.12,.42,.16),img)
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
    F=cov('fur')>.5
    if F.any(): img=np.where(F,strands(d,T/.24,div,ss,a,e),img)
    if F.any():                                                # a line where a beard meets the skin
        sk1=cv2.dilate((cov('skin')>.5).astype(np.uint8),np.array([[0,1,0],[1,1,1],[0,1,0]],np.uint8))>0; img[F&sk1]=0
    if not grey:                                               # a clear rim round eyes and mouth, or the hatching swallows them
        ft=cv2.dilate((cov('black')>.36).astype(np.uint8),np.ones((3,3),np.uint8))>0; img[ft&(cov('skin')>.5)&~lines]=1
    img[cov('glow')>.42]=1; img[cov('white')>.6]=1; img[cov('black')>.36]=0
    img[(cov('beard')>.40)&~B]=0
    g=cv2.dilate(m.astype(np.uint8),np.array([[0,1,0],[1,1,1],[0,1,0]],np.uint8))>0
    if raw: return np.where(m,img,0).astype(np.uint8),m,g,hid,z
    bg=((x+y)%step!=0).astype(np.uint8) if backdrop else np.ones((h,w),np.uint8)
    o=np.where(m,img,np.where(g,0,bg)); return np.where(o==2,124,o*255).astype(np.uint8)

TIGHT=(-2.0,2.0,-2.16,1.96)       # closer crop for the small sizes
def shots(lk,name,sizes=(140,88)):
    reset(); mats(); bust(lk); return {s:view('%s_%d'%(name,s),s,**({} if s>=100 else dict(box=TIGHT))) for s in sizes}
