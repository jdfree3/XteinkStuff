"""3D dioramas for the ports and scenes. Same camera as the ships (az 32, el 20, orthographic), so the
player's ship, stacked from layers on the device, sits on the pad. Units: a ship is about 34 long.
P(u, v, z, r): u to the right, v away from the viewer, z up."""
from models import *; from shoot import shoot
import random, sys
AZ,EL,PPU=32,20,4.9
SH_U,SH_V,SH_Z=9.0,15.5,5.2        # where the ship stands; layers2.py and the game use the same spot
ROOT=Matrix.Rotation(math.radians(AZ),4,'Z')
SPACEV=[False]                     # in space scenes z is height on screen, whatever the distance
def P(g,u,v,z=0,r=0,s=1): return g.sub(ROOT@Tr(u,v,z-(v*math.tan(math.radians(EL)) if SPACEV[0] else 0),rz=r,s=s))
W,Hh=456,180
def view(name,**k): return shoot('out/'+name,AZ,EL,fit=(W,Hh),pad=0,bbox=(-W/2/PPU,W/2/PPU,-34/PPU,(Hh-34)/PPU),spp=40,**k)
def caster(shape=1,pads=True,g=None):
    """an unseen hull so the ship throws a shadow, and landing legs it stands on"""
    old=set(bpy.context.scene.objects); ship(shape,{1:(1,1)})
    for o in set(bpy.context.scene.objects)-old: o.matrix_world=ROOT@Tr(SH_U,SH_V,SH_Z,rz=-AZ)@o.matrix_world; o.visible_camera=False
    if pads:
        q=g.sub(ROOT@Tr(SH_U,SH_V,0,rz=-AZ))
        for x in(3,21):
            for y in(-2.6,2.6): q.cyl((x,y,0),(x,y*.8,SH_Z),.45,'white',10); q.cyl((x,y,0),(x,y,.35),1.1,'mid',14)
# ------------------------------------------------------------- props
def ground(g,v1=62,mat='mid',lump=0,seed=1,v0=-30,u=60):
    r=random.Random(seed); n=30; m=18; vv=[];f=[]
    ph=[(r.random()*6,r.random()*6,.05+r.random()*.12,.05+r.random()*.1) for _ in range(5)]
    for j in range(m+1):
        for i in range(n+1):
            a=-u+2*u*i/n; b=v0+(v1-v0)*j/m
            z=sum(math.sin(a*p[2]+p[0])*math.sin(b*p[3]+p[1]) for p in ph)*lump
            edge=max(0,(b-v1+10)/10); z+=edge*edge*(2.2+lump*2)*(.6+.4*math.sin(a*.23+seed)+.35*math.sin(a*.61+2*seed))
            d=min(1,(abs(a-SH_U-10)/22)**2+((b-SH_V)/14)**2); z*=d if b<v1-12 else 1
            vv.append((a,b,z))
    for j in range(m):
        for i in range(n): k=j*(n+1)+i; f.append((k,k+1,k+n+2,k+n+1))
    q=P(g,0,0); return q.add(vv,f,mat,True,0,'ground')
def pad(g,round_=True):
    q=g.sub(ROOT@Tr(SH_U,SH_V,0,rz=-AZ))
    if round_:
        q.lathe([(0,18.5),(.5,18.5),(.7,18)],'z',(11,0,0),'white',48,'pad'); q.torus((11,0,.72),15.5,.22,'z','dark',n=48)
    else: q.box(-7,30,-9,9,0,.6,'white',.1,'pad'); [q.box(x,x+1.6,-8.6,-8.0,.6,.68,'dark') for x in range(-6,30,4)]; [q.box(x,x+1.6,8.0,8.6,.6,.68,'dark') for x in range(-6,30,4)]
    for k in range(6):
        a=math.pi*2*k/6+.3; r=17.4 if round_ else 0
        if round_: q.cyl((11+math.cos(a)*r,math.sin(a)*r,.7),(11+math.cos(a)*r,math.sin(a)*r,1.6),.3,'white',8); q.ball((11+math.cos(a)*r,math.sin(a)*r,1.8),.38,'glow')
def win(g,x0,x1,y,z0,z1,n,rows=1,mat='black',h=.8,w=.7):
    for j in range(rows):
        for k in range(n):
            x=x0+(x1-x0)*(k+.5)/n; z=z0+(z1-z0)*(j+.5)/rows; g.box(x-w/2,x+w/2,y-.07,y+.07,z-h/2,z+h/2,mat,0,'window')
def block(g,w,d,h,rows=2,n=4,roof=True,mat='white'):
    g.box(-w/2,w/2,-d/2,d/2,0,h,mat,.08,'block'); win(g,-w/2+.4,w/2-.4,-d/2,.7,h-.3,n,rows)
    for j in range(rows):
        for k in range(max(1,int(d/2))):
            y=-d/2+d*(k+.5)/max(1,int(d/2)); z=.7+(h-1)*(j+.5)/rows; g.box(w/2-.07,w/2+.07,y-.35,y+.35,z-.4,z+.4,'black',0,'window')
    if roof: g.box(-w/2-.25,w/2+.25,-d/2-.25,d/2+.25,h,h+.4,'mid',.05,'cornice')
def house(g,w=5,d=4,h=2.8,rh=2.2,chim=True):
    g.box(-w/2,w/2,-d/2,d/2,0,h,'white',0,'walls')
    e=.45; g.add([(-w/2-e,-d/2-e,h-.2),(w/2+e,-d/2-e,h-.2),(w/2+e,d/2+e,h-.2),(-w/2-e,d/2+e,h-.2),(-w/2-e,0,h+rh),(w/2+e,0,h+rh)],[(0,1,5,4),(2,3,4,5),(0,4,3),(1,2,5),(0,3,2,1)],'mid',name='roof')
    g.box(-.45,.45,-d/2-.06,-d/2+.06,0,1.7,'black',0,'door'); g.box(w/2-1.5,w/2-.6,-d/2-.06,-d/2+.06,1.0,1.8,'black',0,'window'); g.box(-w/2+.6,-w/2+1.5,-d/2-.06,-d/2+.06,1.0,1.8,'black',0,'window')
    if chim: g.box(w/2-1.4,w/2-.7,.4,1.1,h,h+rh+.8,'white',0,'chimney')
def dome(g,r,sq=.8,rib=6,door=True):
    g.lathe([(0,r*1.04),(.5,r*1.04),(.5,r)]+[(.5+r*sq*math.sin(math.pi/2*k/9),max(.02,r*math.cos(math.pi/2*k/9))) for k in range(1,10)],'z',(0,0,0),'white',36,'dome')
    for k in range(rib):
        a=math.pi*k/rib; Q=[(math.cos(a)*r*1.012*math.cos(t),math.sin(a)*r*1.012*math.cos(t),.5+r*sq*1.012*math.sin(t)) for t in [math.pi*j/12 for j in range(13)]]
        for p,q in zip(Q,Q[1:]): g.cyl(p,q,.10,'dark',5,name='rib')
    if door: g.box(-1.1,1.1,-r*1.18,-r*.8,0,2.3,'white',.1,'lock'); g.box(-.6,.6,-r*1.18-.06,-r*1.18+.05,.1,1.9,'black',0,'door')
    g.cyl((0,0,.5+r*sq),(0,0,.5+r*sq+1.8),.12,'white',6)
def tank(g,r,h,strap=2):
    g.lathe([(0,r),(h,r),(h+.5,r*.8),(h+.8,r*.3)],'z',(0,0,0),'white',28,'tank')
    for k in range(strap): g.torus((0,0,h*(k+1)/(strap+1)),r+.02,.12,'z','dark')
def lattice(g,w,h,top=.4,n=5,t=.16):
    c=[(-1,-1),(1,-1),(1,1),(-1,1)]; W_=lambda k: w*(1-(1-top)*k/n)
    for k in range(n):
        a,b=W_(k),W_(k+1); z0,z1=h*k/n,h*(k+1)/n
        for i in range(4):
            p,q=c[i],c[(i+1)%4]; g.cyl((p[0]*a,p[1]*a,z0),(p[0]*b,p[1]*b,z1),t,'white',6); g.cyl((p[0]*a,p[1]*a,z0),(q[0]*b,q[1]*b,z1),t*.6,'white',5); g.cyl((p[0]*b,p[1]*b,z1),(q[0]*b,q[1]*b,z1),t*.7,'white',5)
def watertower(g):
    lattice(g,2.2,8,.7,3,.2); g.lathe([(8,.5),(8.6,2.7),(12,2.7),(13.6,.1)],'z',(0,0,0),'white',24,'watertank'); g.torus((0,0,9.3),2.74,.13,'z','dark'); g.torus((0,0,11.3),2.74,.13,'z','dark')
def windmill(g,h=13):
    lattice(g,1.7,h,.25,5,.16); g.box(-.5,1.3,-.5,.5,h,h+.9,'white')
    q=g.sub(Tr(-.6,-.0,h+.5,rz=20))
    for k in range(10):
        a=2*math.pi*k/10; b=a+.36; r0,r1=.7,3.6
        q.add([(-.1,math.cos(a)*r0,math.sin(a)*r0),(-.1,math.cos(a)*r1,math.sin(a)*r1),(-.35,math.cos(b)*r1,math.sin(b)*r1),(-.35,math.cos(b)*r0,math.sin(b)*r0)],[(0,1,2,3)],'white',name='vane')
    q.torus((-.2,0,0),2.4,.09,'x','dark')
    g.prism([(1.2,h+.3),(4.2,h-.6),(4.2,h+1.7),(1.2,h+.7)],-.08,.08,'white')
def silo(g,r=2,h=8): g.lathe([(0,r),(h,r),(h+1.2,r*.75),(h+1.8,.05)],'z',(0,0,0),'white',24,'silo'); [g.torus((0,0,1.4+k*1.6),r+.02,.09,'z','dark') for k in range(int(h/1.6))]
def crate(g,w=2.4,d=2.4,h=2.2,mat='white'):
    g.box(-w/2,w/2,-d/2,d/2,0,h,mat,.06,'crate')
    for x in(-w/2+.25,w/2-.25): g.box(x-.13,x+.13,-d/2-.07,-d/2+.02,0,h,'dark',0,'batten')
def container(g,L=8,w=3,h=3,mat='white'):
    g.box(0,L,-w/2,w/2,0,h,mat,.05,'container')
    for k in range(int(L/1.0)): g.box(.4+k*1.0,.62+k*1.0,-w/2-.1,-w/2+.02,.3,h-.3,'dark' if mat=='white' else 'black',0,'rib')
def flag(g,h=7,w=3.4,mat='white',cut=False):
    g.cyl((0,0,0),(0,0,h),.13,'white',6); g.ball((0,0,h),.25)
    z=h-.3; n=6; v=[];f=[]
    for k in range(n+1): x=.1+w*k/n; y=.35*math.sin(k*1.2); v+=[(x,y,z-(0 if not cut else .15*k)),(x,y,z-1.9+(0 if not cut else .15*k))]
    for k in range(n): f.append((2*k,2*k+1,2*k+3,2*k+2))
    g.add(v,f,mat,name='flag')
def bunting(g,p,q,n=9,sag=1.6):
    p,q=Vector(p),Vector(q); L=[p.lerp(q,k/n)-Vector((0,0,sag*4*(k/n)*(1-k/n))) for k in range(n+1)]
    for a,b in zip(L,L[1:]): g.cyl(a,b,.06,'white',4)
    for k in range(n): m=(L[k]+L[k+1])/2; d=(L[k+1]-L[k]).normalized()*.55; g.add([m-d,m+d,m-Vector((0,0,1.5))],[(0,1,2)],'white' if k%2 else 'mid',name='pennant')
def tent(g,w=6,d=5,h=3,p=2.6,mat='white'):
    for x in(-w/2,w/2):
        for y in(-d/2,d/2): g.cyl((x,y,0),(x,y,h),.12,'white',6)
    n=6; e=.5
    for k in range(n):
        x0,x1=-w/2-e+(w+2*e)*k/n,-w/2-e+(w+2*e)*(k+1)/n; m='white' if k%2==0 else 'dark'
        g.add([(x0,-d/2-e,h),(x1,-d/2-e,h),(x1,0,h+p),(x0,0,h+p)],[(0,1,2,3)],m,name='awning'); g.add([(x0,d/2+e,h),(x1,d/2+e,h),(x1,0,h+p),(x0,0,h+p)],[(3,2,1,0)],m,name='awning')
        g.add([(x0,-d/2-e,h),(x1,-d/2-e,h),((x0+x1)/2,-d/2-e,h-.8)],[(0,1,2)],m,name='scallop')
    g.box(-w/2+.4,w/2-.4,-d/2+.2,-d/2+1.2,0,1.3,'white',0,'stall')
def folk(g,hat=True,s=1.0,mat='white'):
    g.lathe([(0,.62),(.9,.52),(1.7,.42),(1.95,.18)],'z',(0,0,0),mat,12,'body'); g.ball((0,0,2.3),.36)
    if hat: g.lathe([(2.42,.72),(2.5,.72),(2.52,.34),(2.95,.3),(2.97,.01)],'z',(0,0,0),'dark',14,'hat')
def lamp(g,h=5): g.cyl((0,0,0),(0,0,h),.12,'white',6); g.cyl((0,0,h),(.9,0,h+.2),.1,'white',5); g.ball((1.0,0,h),.36,'glow')
def dishbig(g,r=3,h=4): g.cyl((0,0,0),(0,0,h),.5,'white',12); g.dish(Tr(0,0,h,rx=48,ry=-28),r,r*.38,'white',True)
def crane(g,h=14,L=13,load=True,hang=6):
    lattice(g,1.0,h,1,6,.16); g.box(-1.3,1.3,-1.3,1.3,h,h+1.6,'white',.1)
    q=g.sub(Tr(0,0,h+1.2)); 
    for k in range(7):
        x=1+k*(L-1)/7; x1=1+(k+1)*(L-1)/7; q.cyl((x,-.5,0),(x1,-.5,0),.13,'white',5); q.cyl((x,.5,0),(x1,.5,0),.13,'white',5); q.cyl((x,0,1.1),(x1,0,1.1),.13,'white',5); q.cyl((x,-.5,0),(x1,0,1.1),.08,'white',4); q.cyl((x1,.5,0),(x,0,1.1),.08,'white',4)
    q.box(-4,-1.6,-.9,.9,-.8,.9,'mid',.1)
    if load: q.cyl((L-1,0,0),(L-1,0,-hang),.07,'white',4); container(q.sub(Tr(L-3.6,0,-hang-2.4)),5,2.2,2.2)
def rockball(g,r,seed,mat='white',sq=(1,1,1),amp=.22,n=20):
    R_=random.Random(seed); K=[(Vector((R_.gauss(0,1),R_.gauss(0,1),R_.gauss(0,1))).normalized(),1.5+R_.random()*3,R_.random()*6) for _ in range(9)]
    v=[];f=[];m=n//2
    for j in range(m+1):
        for i in range(n):
            t=math.pi*j/m; a=2*math.pi*i/n; d=Vector((math.sin(t)*math.cos(a),math.sin(t)*math.sin(a),math.cos(t))); q=1+amp*sum(math.sin(d.dot(k[0])*k[1]*1.6+k[2]) for k in K)/3
            v.append((d.x*r*q*sq[0],d.y*r*q*sq[1],d.z*r*q*sq[2]))
    for j in range(m):
        for i in range(n): f.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    return g.add(v,f,mat,False,0,'rock')
def crater(g,r): g.lathe([(0,r*1.25),(.35*r**.5,r),(.15,r*.8),(-.2*r**.5+.15,r*.5),(-.2,.01)],'z',(0,0,.05),'mid',24,'crater',cap=False)
def planet(g,u,v,z,r,ring=False,mat='white'):
    q=g.sub(ROOT@Tr(u,v,z-v*math.tan(math.radians(EL)))); q.lathe([(-r*math.cos(math.pi*k/24),max(.01,r*math.sin(math.pi*k/24))) for k in range(25)],'z',(0,0,0),mat,48,'planet')
    if ring: t=q.sub(Tr(0,0,0,rx=24,ry=-14)); t.lathe([(-.1,r*1.4),(.1,r*1.4),(.1,r*1.85),(-.1,r*1.85)],'z',(0,0,0),'mid',60,'ring',True,True)
def pipe(g,pts,r=.35,mat='white'):
    for a,b in zip(pts,pts[1:]): g.cyl(a,b,r,mat,10)
    for a in pts[1:-1]: g.ball(a,r*1.25)
# ------------------------------------------------------------- hubs (in space)
def spokewheel(g,R_,tube,n=8,rim='white',tilt=(62,0,-20)):
    q=g.sub(Tr(0,0,0,rx=tilt[0],ry=tilt[1],rz=tilt[2]))
    q.torus((0,0,0),R_,tube,'z',rim,n=64)
    for k in range(n):
        a=2*math.pi*k/n; q.cyl((math.cos(a)*2,math.sin(a)*2,0),(math.cos(a)*(R_-tube*.5),math.sin(a)*(R_-tube*.5),0),.55,'white',10)
    q.lathe([(-3.2,1.2),(-2.4,2.6),(2.4,2.6),(3.4,1.6),(6,1.0),(6.2,.05)],'z',(0,0,0),'white',28,'core')
    for k in range(n*3):
        a=2*math.pi*(k+.5)/(n*3); t=q.sub(Tr(0,0,0,rz=math.degrees(a))); t.box(R_+tube*.72,R_+tube*1.06,-.62,.62,-.4,.4,'black',0,'port'); t.box(R_-.55,R_+.55,-.5,.5,tube*.86,tube*1.03,'black',0,'port')
    for k in range(n):
        t=q.sub(Tr(0,0,0,rz=360*(k+.5)/n)); t.loft([(R_-tube*1.1,.0,-tube*1.12,tube*1.12,.01),(R_+tube*1.1,.0,-tube*1.12,tube*1.12,.01)],'mid','x') if 0 else None
    return q
def arm(g,x1,z=0): # docking arm towards the ship
    for y in(-.8,.8): g.cyl((0,y,z),(x1,y,z),.3,'white',8)
    for k in range(int(x1/2)): g.cyl((k*2,-.8,z),(k*2+2,.8,z),.16,'white',5)
    g.box(x1-1.2,x1+.8,-1.6,1.6,z-1.6,z+1.6,'white',.2,'collar'); g.box(x1+.8,x1+1.3,-1.1,1.1,z-1.1,z+1.1,'dark',0,'seal')
def hub_1(g): # Ariati: a clean spire of stacked discs
    q=P(g,-22,34,12)
    q.lathe([(-16,.3),(-9,1.3),(-8,3.2),(-6,3.4),(-5,2.0),(0,2.2),(0.2,2.2),(12,1.8),(13,1.0),(22,.35),(27,.08)],'z',(0,0,0),'white',36,'spire')
    for z,r,h in((-1,11,1.9),(4.4,8.2,1.6),(8.8,5.6,1.4)):
        q.lathe([(z,r*.86),(z+h*.3,r),(z+h*.7,r),(z+h,r*.86),(z+h+.5,r*.3)],'z',(0,0,0),'white',56,'disc'); q.lathe([(z-1.2,r*.3),(z,r*.86)],'z',(0,0,0),'mid',56,'under',cap=False)
        n=int(r*3.2)
        for k in range(n): a=360*k/n; t=q.sub(Tr(0,0,z+h*.5,rz=a)); t.box(r-.05,r+.1,-.42,.42,-.28,.28,'black',0,'win')
    for a in(200,320,80): t=q.sub(Tr(0,0,-.2,rz=a)); t.box(10.5,17,-.7,.7,-.5,.5,'white',.1,'pier'); t.box(15.5,18,-1.6,1.6,-1.2,1.2,'mid',.2)
    t=P(g,-12.5,31,13,-14); arm(t,13)
    planet(g,38,300,29,9,False)
def hub_2(g): # League: a great patched wheel
    q=P(g,-23,46,13.5); w=spokewheel(q,14.5,2.0,8)
    r=random.Random(4)
    for k in range(9): a=360*k/9+r.random()*14; t=w.sub(Tr(0,0,0,rz=a)); t.box(12.7,16.3,-1.2-r.random(),1.4,1.75,2.25,'mid' if k%2 else 'white',.05,'patch')
    for k in range(4): a=360*k/4+22; t=w.sub(Tr(0,0,0,rz=a)); t.box(16,20,-1.1,1.1,-1,1,'white',.15,'pod'); t.box(20,20.3,-.7,.7,-.6,.6,'black')
    lattice(w.sub(Tr(0,0,6)),.7,5,.3,4,.12)
    t=P(g,-8.5,34,12,-12); arm(t,9)
    planet(g,36,300,28,5,True)
def hub_3(g): # Free Traders: containers and booms, hung with banners
    r=random.Random(9); q=P(g,-24,34,10,-18)
    q.cyl((0,0,-15),(0,0,20),1.5,'white',18); q.lathe([(19,1.5),(20,3.2),(22.5,3.2),(24,1.2),(27,.1)],'z',(0,0,0),'white',24,'lantern'); 
    for k in range(10): t=q.sub(Tr(0,0,21.2,rz=36*k)); t.box(3.1,3.3,-.55,.55,-.7,.7,'black')
    for j,z in enumerate((-12,-7.2,-2.4,2.4,7.2,12)):
        for k in range(4):
            if r.random()<.86:
                t=q.sub(Tr(0,0,z,rz=90*k+j*22)); L=6+r.random()*5; container(t.sub(Tr(1.6,0,0)),L,3.2,3.2,'white' if r.random()<.6 else 'mid')
    for z,a,L in((16,-10,15),(6,10,17),(-9,-24,14)):
        t=q.sub(Tr(0,0,z,rz=a)); arm(t,L)
    for z,a in((16.2,200),(6,170)): t=q.sub(Tr(0,0,z,rz=a)); t.cyl((0,0,0),(13,0,0),.25,'white',8); bunting(t,(3,0,0),(13,0,0),7,.6)
    bunting(q,(3,-1,19),(14,-3,16.5),9,1.2)
    t=P(g,-14,30,12,-8); arm(t,14)
    planet(g,40,300,28,5,False)
# ------------------------------------------------------------- towns
def town_1(g):
    ground(g,60,'mid',.15,3); pad(g); 
    for u,v,w,d,h,rw in((-38,40,8,7,9,4),(-28,46,7,7,14,6),(-18,42,9,7,7,3),(-37,24,9,7,5,2),(-6,50,10,6,6,2),(8,54,9,6,9,4),(22,54,10,6,5,2)): block(P(g,u,v,0,-AZ+6),w,d,h,rw,int(w/1.7))
    q=P(g,-24,28,0); dome(q,6.2,.8,6)
    t=P(g,-28,46,14,-AZ); t.cyl((0,0,0),(0,0,8),.25,'white',8); t.box(-2.2,2.2,-.3,.3,2,4.6,'white',.05,'sign'); t.box(-1.6,1.6,-.38,-.28,2.6,4.0,'black',0,'sign2')
    for k in range(7): lamp(P(g,-42+k*5.2,12,0,-AZ),4.4)
    f=P(g,0,8,0); [f.cyl((-44+k*2.4,0,0),(-44+k*2.4,0,1.7),.12,'white',5) for k in range(14)]; f.cyl((-44,0,1.6),(-12.8,0,1.6),.1,'white',5); f.cyl((-44,0,.9),(-12.8,0,.9),.1,'white',5)
    for u,v in((-14,14),(-16,15.5),(-33,16)): folk(P(g,u,v))
    planet(g,-6,300,28,3.2,True)
def town_2(g):
    ground(g,58,'mid',.35,7); pad(g)
    for u,v,r,w in((-39,34,-20,6),(-30,44,-40,5),(-20,36,-26,6.5),(-33,20,-30,5.5),(-10,48,-20,5),(4,52,-46,6),(26,54,-20,5)): house(P(g,u,v,0,r),w,4.4,2.8,2.4)
    watertower(P(g,-24,54)); windmill(P(g,-42,50,0,-10),12); 
    t=P(g,-12,34,0,-AZ); t.box(-3.4,3.4,-3,3,0,4.2,'white',0,'barn'); t.add([(-3.8,-3.4,4),(3.8,-3.4,4),(3.8,3.4,4),(-3.8,3.4,4),(-3.8,-1.9,6.2),(3.8,-1.9,6.2),(-3.8,1.9,6.2),(3.8,1.9,6.2),(-3.8,0,7.2),(3.8,0,7.2)],[(0,1,5,4),(4,5,9,8),(8,9,7,6),(6,7,2,3),(0,4,8,6,3),(1,2,7,9,5)],'mid',name='barnroof'); t.box(-1.3,1.3,-3.08,-2.95,0,2.9,'black'); silo(P(g,-5.5,38),1.7,7)
    t=P(g,14,56,0,-AZ); t.box(-1.4,1.4,-1.4,1.4,0,6,'white'); t.add([(-1.7,-1.7,6),(1.7,-1.7,6),(1.7,1.7,6),(-1.7,1.7,6),(0,0,10)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(3,2,1,0)],'mid',name='steeple'); t.box(-.5,.5,-1.46,-1.35,3.6,5.2,'black')
    for k in range(9): 
        q=P(g,-44+k*2.8,10,0); q.box(-.14,.14,-.14,.14,0,1.5,'white'); 
        if k<8: q.box(0,2.8,-.07,.07,1.0,1.22,'white'); q.box(0,2.8,-.07,.07,.45,.65,'white')
    for u,v in((-16,20),(-18,21.5),(-25,14)): folk(P(g,u,v))
    crate(P(g,-13,12,0,-10)); crate(P(g,-10.2,11,0,-30),2,2,1.8)
    planet(g,-3,300,27.5,3,False)
def town_3(g):
    ground(g,58,'mid',.25,11); pad(g)
    for u,v,w,m in((-38,20,7,0),(-28,17,6,0),(-34,32,7,0),(-22,28,6.5,0),(-12,40,6,0),(-28,42,6,0)): tent(P(g,u,v,0,-AZ+10),w,5,3.0,2.4)
    for u,v,z,L,m in((-44,48,0,9,'white'),(-43,48,3,9,'mid'),(-33,52,0,9,'mid'),(-31,52,3,8,'white'),(-30,52,6,7,'white'),(-20,54,0,9,'white'),(-8,56,0,9,'mid'),(-7,56,3,8,'white'),(6,57,0,9,'white'),(20,58,0,9,'mid')): container(P(g,u,v,z,-6),L,3.2,3,m)
    for u,v,h in((-42,26,11),(-17,22,10),(-23,46,14),(-3,46,11)): flag(P(g,u,v,0,-10),h,3.6,'white',True)
    q=P(g,0,0); bunting(q,(-42,26,10.5),(-23,46,13),10,1.6); bunting(q,(-23,46,13),(-17,22,9.6),8,1.4); bunting(q,(-23,46,13),(-3,46,10.5),9,1.6)
    crane(P(g,-1,54,0,150),13,12,False)
    for u,v in((-31,12),(-29.5,13),(-24,11.5),(-19,14),(-36,13.5),(-15,17)): folk(P(g,u,v))
    crate(P(g,-12,10,0,-8)); crate(P(g,-9.4,11,0,12),2,2,2)
    planet(g,36,300,24,8,False)
# ------------------------------------------------------------- rock and dock
def rockbase(g,seed):
    ground(g,50,'mid',.8,seed); r=random.Random(seed)
    for u,v,s in((-40,4,2.4),(-22,2,1.6),(38,2,2.0),(-8,42,2.2),(-31,34,1.8)): crater(P(g,u,v,.3),s)
    for k in range(9): rockball(P(g,-44+r.random()*30,-6+r.random()*48,.2),.8+r.random()*1.5,seed*7+k,'white',(1,1,.7),.3,10)
    for k in range(6): rockball(P(g,-46+k*18+r.random()*6,54,0),4+r.random()*4,seed*3+k,'mid',(1.4,1,.7),.3,14)
    pad(g,False)
def rock_1(g): # Ariati refinery
    rockbase(g,5)
    tank(P(g,-38,30),3.6,8); tank(P(g,-30,34),3.6,8); tank(P(g,-22,38),3.6,8)
    q=P(g,-34,18,0,-AZ+8); block(q,10,6,5,2,5); q.cyl((-3,1,5),(-3,1,15),.9,'white',16); q.cyl((-3,1,14.4),(-3,1,15.2),1.1,'dark',16); q.cyl((0,1.4,5),(0,1.4,12),.7,'white',14); q.cyl((0,1.4,11.5),(0,1.4,12.2),.9,'dark',14)
    pipe(P(g,0,0),[(-38,25.5,2),(-30,29.5,2),(-22,33.5,2),(-14,30,2),(-10,24,2)],.4); pipe(P(g,0,0),[(-38,25.5,3.2),(-30,29.5,3.2),(-22,33.5,3.2),(-14,30,3.2),(-10,24,3.2)],.3)
    lattice(P(g,-13,38),1.8,15,.4,6,.17); q=P(g,-13,38,15); q.cyl((0,0,0),(0,0,2.5),.35,'white',8); q.ball((0,0,3),.6,'glow')
    for u,v in((-20,18),(-22,17)): folk(P(g,u,v),False)
    planet(g,-4,300,27,3.6,True)
def rock_2(g): # League diggings: a derrick, a shack, an ore cart on rails
    rockbase(g,8)
    q=P(g,-28,30,0,-AZ); lattice(q,4.2,20,.18,6,.24); q.box(-1.2,1.2,-1.2,1.2,20,21,'white'); q.cyl((0,0,20),(0,0,1),.18,'dark',6); q.lathe([(0,2),(1.2,2),(1.2,1.4)],'z',(0,0,0),'mid',18)
    house(P(g,-40,22,0,-24),6,4.4,2.8,1.8); tank(P(g,-17,38),2.4,5)
    t=P(g,-40,13,0,-6)
    for y in(-.8,.8): t.box(0,28,y-.13,y+.13,.25,.5,'white',0,'rail')
    for k in range(14): t.box(k*2,k*2+.5,-1.5,1.5,.05,.25,'dark',0,'tie')
    for x in(6,11.5):
        c=t.sub(Tr(x,0,.5)); c.add([(-1.6,-1.1,.6),(1.6,-1.1,.6),(1.6,1.1,.6),(-1.6,1.1,.6),(-2.1,-1.5,2.5),(2.1,-1.5,2.5),(2.1,1.5,2.5),(-2.1,1.5,2.5)],[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(3,2,1,0),(4,5,6,7)],'white',name='cart')
        for a in(-1,1): c.cyl((a,-1.2,.35),(a,1.2,.35),.45,'dark',14)
        for k in range(5): rockball(c.sub(Tr(-1.3+k*.65,(k%2)*.6-.3,2.7)),.7,40+k,'white',(1,1,1),.3,8)
    for u,v in((-22,18),(-34,19)): folk(P(g,u,v))
    planet(g,-2,300,24,7,False)
def rock_3(g): # Traders: a breakers yard round a dead hull
    rockbase(g,13)
    q=P(g,-42,30,-.6,-6)
    for k in range(7): x=k*3.6; q.sub(Tr(x,0,0)).torus((0,0,1.2),5.6-abs(k-3)*.35,.34,'x','white','rib2',30)
    for a in(20,60,120,160): t=math.radians(a); q.cyl((0,math.cos(t)*4.8,1.2+math.sin(t)*4.8),(21.6,math.cos(t)*4.8,1.2+math.sin(t)*4.8),.26,'white',6)
    q.box(3.4,11,-5.9,-5.6,1,4.6,'white',.05,'plate'); q.box(14.4,18.4,-5.6,-5.3,.4,3.2,'mid',.05,'plate')
    q.loft([(21.6,4.4,-2.6,5.4,1.6),(26,3,-1.2,3.8,1.2),(28,1.4,.2,2.6,.5)],'white','deadnose'); q.loft([(23.0,4.0,2.8,4.4,.3),(25.2,3.35,2.5,3.6,.3)],'black','deadglass')
    crane(P(g,-16,40,0,196),15,14,True,5)
    for u,v,z in((-20,14,0),(-17,13,0),(-18.5,13.5,2.2),(-38,14,0)): crate(P(g,u,v,z,-20+u))
    flag(P(g,-31,16,0),10,3.6,'white',True); flag(P(g,-6,40,0),9,3.2,'white',True)
    for u,v in((-24,13),(-26,14.5)): folk(P(g,u,v))
    planet(g,6,300,27,3.4,False)
# ------------------------------------------------------------- special places
def gate(g):
    q=P(g,-20,50,13.5); t=q.sub(Tr(0,0,0,rz=22)); R_=15.5; n=18
    for k in range(n):
        if k in(3,4,11): continue
        a0,a1=2*math.pi*k/n+.03,2*math.pi*(k+1)/n-.03; v=[];f=[]
        for a in(a0,(a0+a1)/2,a1):
            for r_,y in((R_-2.2,-1.5),(R_+1.6,-1.9),(R_+1.6,1.9),(R_-2.2,1.5)): v.append((math.cos(a)*r_,y,math.sin(a)*r_))
        for j in(0,1):
            for i in range(4): f.append((j*4+i,j*4+(i+1)%4,j*4+4+(i+1)%4,j*4+4+i))
        f+=[(0,1,2,3),(8,9,10,11)]; t.add(v,f,'white' if k%3 else 'mid',name='gateblock')
        am=(a0+a1)/2; c=t.sub(Tr(math.cos(am)*R_,-1.8,math.sin(am)*R_,ry=-math.degrees(am))); c.box(-1.0,.9,-.22,.0,-.7,.7,'black',0,'glyph') if k%2==0 else c.torus((0,0,0),.75,.16,'y','dark',n=16)
    for k,(u,v,z,s) in enumerate(((-2,36,22,1.8),(1,40,26,1.2),(-38,36,3,1.6),(-42,38,24,1.1),(0,46,9,1.0),(-30,34,-2,.8))): rockball(P(g,u,v,z),s,60+k,'white',(1.3,1,1),.35,10)
    q=P(g,-20,50,13.5); q.ball((0,0,0),1.0,'glow'); planet(g,37,300,27,5,False)
def settlement(g):
    ground(g,50,'mid',.4,17)
    for k,(u,v,r_) in enumerate(((-48,44,7),(-37,50,6),(-24,51,5),(-9,52,5.5),(7,52,5),(23,52,6),(42,50,7))): rockball(P(g,u,v,0),r_,80+k,'white' if k%2 else 'mid',(1.3,.7,.95),.28,18)
    pad(g); dome(P(g,-36,30),5.8); dome(P(g,-23,38),4.6); dome(P(g,-24,20),3.8); 
    for a,b in(((-31,31),(-27,36)),((-32,26),(-27,21.5))): P(g,0,0).cyl((a[0],a[1],1.2),(b[0],b[1],1.2),1.2,'white',14)
    dishbig(P(g,-12,44),2.8,4); lamp(P(g,-14,11),4); 
    for k in range(5): q=P(g,-43+k*2.6,12-k*.2); [q.ball((0,j*1.3,.45),.5,'white') for j in range(4)]
    for u,v in((-18,24),(-16.6,23)): folk(P(g,u,v))
    planet(g,4,300,27,3.4,False)
def cache(g):
    q=P(g,-22,38,11.5); rockball(q,11.5,33,'white',(1.35,1,.92),.24,30)
    t=P(g,-23,26.5,10.5,-14); t.cyl((0,0,0),(0,-1.4,0),3.4,'white',28); t.cyl((0,-1.4,0),(0,-1.9,0),2.7,'mid',28); t.torus((0,-1.95,0),1.7,.24,'y','dark',n=24)
    for k in range(4): a=math.pi*k/4; t.cyl((math.cos(a)*1.7,-1.95,math.sin(a)*1.7),(-math.cos(a)*1.7,-1.95,-math.sin(a)*1.7),.16,'dark',6)
    for k in range(8): a=2*math.pi*k/8; t.cyl((math.cos(a)*3.0,-1.3,math.sin(a)*3.0),(math.cos(a)*3.0,-1.7,math.sin(a)*3.0),.3,'black',8)
    m=P(g,-14,36,19.5); lattice(m,.8,7,.3,4,.13); m.ball((0,0,7.4),.6,'glow'); m.torus((0,0,7.4),1.6,.1,'z','white'); 
    for k,(u,v,z,s) in enumerate(((-43,30,24,1.6),(-3,30,25,1.3),(-42,30,1,1.4),(0,40,1,1.8),(40,40,28,1.2))): rockball(P(g,u,v,z),s,20+k,'white',(1.3,1,1),.3,10)
    crate(P(g,-36,20,2,20),2.2,2.2,2)
def wreck(g):
    a=P(g,13,30,12,-24); q=a.sub(Tr(0,0,0,ry=14,rx=12))
    q.loft([(0,3.4,0,5.4,1),(11,3.4,0,5.4,1)],'white','half'); [q.loft([(x-.3,3.7,-.3,5.7,1.1),(x+.3,3.7,-.3,5.7,1.1)],'mid','frame') for x in(.2,3.7,7.3,10.6)]
    q.loft([(10.9,2.9,.5,4.9,.8),(11.1,2.9,.5,4.9,.8)],'black','tear'); [q.cyl((10.5,-2.6+k*1.3,1+(k%3)*1.5),(13+k%2*1.6,-3+k*1.5,.6+(k%3)*1.8),.16,'white',5) for k in range(5)]
    q.box(4.4,6.4,-3.5,-3.36,2.8,3.7,'black'); q.box(1.2,3.0,-3.5,-3.36,2.8,3.7,'black'); q.box(1,3.4,-3.55,-3.4,.7,2.2,'mid')
    q.lathe([(0,1.6),(-3,2.2),(-5,3.2),(-5,2.9),(-3,1.8)],'x',(0,0,2.7),'white',24,'bell2',cap=False); q.lathe([(-3.2,1.8),(-3,.01)],'x',(0,0,2.7),'dark',20)
    b=P(g,34,34,17,-60); w=b.sub(Tr(0,0,0,ry=-30,rx=-18)); w.loft([(0,3.0,.2,5,1),(3,2.6,.5,4.2,1),(6.4,1.2,1.2,2.8,.5)],'white','nosehalf'); w.loft([(-.2,2.6,.6,4.6,.8),(.02,2.6,.6,4.6,.8)],'black'); w.loft([(3.4,2.5,2.7,4.0,.3),(5,1.95,2.2,3.3,.3)],'black','g')
    r=random.Random(3)
    for k in range(13): c=P(g,8+r.random()*36,24+r.random()*16,4+r.random()*21,r.random()*360).sub(Tr(0,0,0,rx=r.random()*180,ry=r.random()*180)); s=.5+r.random(); c.box(-s,s,-s*.6,s*.6,-.12,.12,'white' if k%2 else 'mid')
def storm(g):
    r=random.Random(6)
    for k in range(95):
        t=r.random(); u=-2+t*50+r.gauss(0,2); d=r.gauss(0,1); s=.35+abs(r.gauss(0,.9))*(1.2 if abs(d)<.7 else .5)
        rockball(P(g,u+4,40+r.random()*20,14-(t-.5)*10+d*3.2+3*math.sin(t*5)),s,100+k,'white' if k%4 else 'mid',(1.4,1,.8),.35,8)
    planet(g,30,300,13,8,True)
def cantina(g):
    # a bar seen across the room
    q=P(g,0,0); q.box(-52,52,30,31,0,34,'mid',0,'wall'); q.box(-52,52,-20,31,-.6,0,'mid',0,'floor')
    for k in range(17): q.box(-50+k*6.2,-49.7+k*6.2,29.8,30,0,34,'dark',0,'plank')
    q.box(-34,14,27,30,9.6,10.2,'white',.05,'shelf'); q.box(-34,14,27,30,15.2,15.8,'white',.05,'shelf2'); q.box(-35,15,27.4,30,21.2,22,'white',.05,'top')
    for x in(-35,-10.4,14.2): q.box(x,x+.9,27.2,30,4,22,'white',0,'post')
    r=random.Random(5)
    for z in(10.2,15.8):
        x=-33
        while x<13:
            if not -11.6<x<-8.6:
                h=2+r.random()*1.9; w=.5+r.random()*.35; m=r.choice(['white','white','dark','mid']); q.lathe([(0,w),(h*.6,w),(h*.75,w*.4),(h,w*.35),(h,.01)],'z',(x,28.4,z),m,12,'bottle')
            x+=1.55+r.random()*.5
    q.box(-38,18,14,18,0,6.6,'white',.1,'counter'); q.box(-39,19,13,18.6,6.6,7.4,'white',.12,'countertop')
    for k in range(9): q.box(-36.4+k*6,-32+k*6,13.86,14.02,1.2,5.4,'mid',0,'panel')
    q.cyl((-38,12.6,1.0),(18,12.6,1.0),.22,'white',8)
    for u in(-32,-24,-16,-2,6,13): s=P(g,u,9); s.lathe([(0,1.2),(.3,1.2),(.4,.25),(4.2,.25),(4.3,1.5),(5.0,1.5),(5.1,.01)],'z',(0,0,0),'white',18,'stool')
    def sitter(u,v,z,s,hat=True,rz=0):
        p=P(g,u,v,z,rz,s); p.lathe([(0,1.5),(1.2,1.5),(3.4,1.75),(4.2,1.3),(4.5,.5)],'z',(0,0,0),'white',18,'torso'); p.ball((0,0,5.5),.95); 
        if hat: p.lathe([(5.9,2.0),(6.05,2.0),(6.1,1.0),(7.3,.85),(7.4,.01)],'z',(0,0,0),'dark',22,'hat')
        for a in(-1,1): p.cyl((a*1.7,0,3.6),(a*1.5,1.9,2.4),.42,'white',8)
    sitter(-24,9,5,1.0); sitter(-2,9,5,1.0,False); sitter(6,9,5,.95)
    b=P(g,-10,22,1.6); b.lathe([(0,1.7),(5,1.9),(6.6,1.4),(7,.6)],'z',(0,0,0),'white',18,'keeper'); b.ball((0,0,8.1),1.05); b.box(-1.2,1.2,-1.95,-1.7,1,5,'mid')
    for u in(-20,2.4,9.6): t=P(g,u,14.6,7.4); t.lathe([(0,.6),(1.5,.6),(1.5,.48),(.2,.4)],'z',(0,0,0),'white',14,'mug')
    for u in(-30,-10,10): t=P(g,u,16,18); t.cyl((0,0,2),(0,0,16),.1,'white',6); t.lathe([(2.2,.4),(.4,2.4),(.3,2.3),(1.9,.2)],'z',(0,0,0),'white',24,'shade'); t.ball((0,0,.5),.8,'glow')
    t=P(g,34,12,0); t.lathe([(0,2.6),(.4,2.6),(.6,.5),(5.2,.5),(5.3,5.4),(6,5.4),(6,.01)],'z',(0,0,0),'white',36,'table'); 
    for k in range(5): c=t.sub(Tr(-1.6+k*.8,-1+(k%2)*.7,6.02,rz=k*31)); c.box(-.55,.55,-.8,.8,0,.08,'white' if k%2 else 'dark')
    sitter(29.5,17,3.4,1.05,True); sitter(40,16,3.4,1.05,True)
    t.lathe([(0,.6),(1.5,.6),(1.5,.48),(.2,.4)],'z',(2.6,-1.2,6),'white',14,'mug')
    d=P(g,31,29.7,0); d.box(-5,5,-.3,.3,0,17,'white',.1,'door'); d.box(-4,-.3,-.5,.0,3,12,'mid',0,'leaf'); d.box(.3,4,-.5,.0,3,12,'mid',0,'leaf'); d.box(-4,4,-.38,-.2,12,16.4,'black')
SPACE={'hub_1':hub_1,'hub_2':hub_2,'hub_3':hub_3,'gate':gate,'cache':cache,'wreck':wreck,'storm':storm}
LAND={'town_1':town_1,'town_2':town_2,'town_3':town_3,'rock_1':rock_1,'rock_2':rock_2,'rock_3':rock_3,'settlement':settlement}
if __name__=='__main__':
    only=sys.argv[1:] 
    for n,f in {**SPACE,**LAND,'cantina':cantina}.items():
        if only and not any(o in n for o in only): continue
        reset(); g=G(n); SPACEV[0]=n in SPACE; f(g)
        if n in LAND: caster(1,True,g)
        view('loc_'+n)
