from lib import *
# ---------------------------------------------------------------- shared modules, origin on their mount
def stovepipe(g,m,scale=1):
    # firebox + bell pointing -x; mount plane x=0 (ship side), extends to -x
    g.loft([(-4.2,2.1,-2.1,2.1,.6),(-.0,2.5,-2.5,2.5,.7)],'white','firebox')
    for k in range(3): g.loft([(-1.2-k*1.1,2.55-k*.1,-2.55+k*.1,2.55-k*.1,.75),(-.85-k*1.1,2.55-k*.1,-2.55+k*.1,2.55-k*.1,.75)],'mid','rib')
    g.lathe([(-4.0,1.5),(-4.8,1.6),(-6.0,2.2),(-7.4,3.0),(-8.0,3.2),(-8.0,2.85)],'x',(0,0,0),'white',30,'bell',cap=False)
    g.lathe([(-8.0,2.85),(-7.2,2.5),(-5.9,1.75),(-5.2,1.3),(-5.1,.01)],'x',(0,0,0),'dark',30,'liner',cap=False)
    g.lathe([(-5.5,.95),(-5.4,.01)],'x',(0,0,0),'glow',24,'fire')
    if m>=2:
        g.torus((-6.0,0,0),2.35,.24,'x','dark'); g.torus((-7.0,0,0),2.95,.24,'x','dark')
    n=1 if m<3 else 2
    for k in range(n):
        x=-1.4-k*1.9
        g.cyl((x,0,2),(x,0,5.0+.5*k),.52,'white',18); g.cyl((x,0,5.0+.5*k),(x,0,5.5+.5*k),.8,'mid',18); g.cyl((x,0,5.5+.5*k),(x,0,5.55+.5*k),.55,'black',18)
    if m>=3:
        for s in(-1,1): g.cyl((-.4,s*2.7,-.6),(-4.4,s*2.5,-.6),.5,'mid',12)
def ion(g,m):
    g.loft([(-3.6,2.0,-2.0,2.0,.8),(0,2.4,-2.4,2.4,.7)],'white','coilblock')
    for k in range(1+m): g.lathe([(-.5-k*.85,2.2),(-.5-k*.85,2.72),(-.95-k*.85,2.72),(-.95-k*.85,2.2)],'x',(0,0,0),'dark',28,'coil')
    g.cyl((-3.6,0,0),(-4.8,0,0),.9,'mid')
    g.torus((-5.4,0,0),2.55,.55,'x','white'); 
    for a in(45,135,225,315):
        t=math.radians(a); g.cyl((-4.0,math.cos(t)*.9,math.sin(t)*.9),(-5.4,math.cos(t)*2.4,math.sin(t)*2.4),.22,'mid',8)
    g.lathe([(-4.8,1.3),(-5.7,1.5),(-5.7,.7),(-5.0,.01)],'x',(0,0,0),'dark',24,'core'); g.ball((-5.55,0,0),.75,'glow')
    if m>=2: g.torus((-6.6,0,0),2.0,.34,'x','white')
    if m>=2:
        for a in(0,90,180,270):
            t=math.radians(a); g.cyl((-5.4,math.cos(t)*2.5,math.sin(t)*2.5),(-6.6,math.cos(t)*2.0,math.sin(t)*2.0),.16,'mid',6)
    if m>=3:
        for a in(45,135,225,315):
            t=math.radians(a); g.cyl((-3.2,math.cos(t)*3.3,math.sin(t)*3.3),(-7.4,math.cos(t)*3.3,math.sin(t)*3.3),.3,'white',10,.12)
def bare_engine(g):
    g.loft([(-2.6,1.7,-1.7,1.7,.5),(0,2.3,-2.3,2.3,.7)],'mid','block')
    for y in(-1.0,1.0):
        g.lathe([(-2.4,.5),(-3.2,.6),(-4.4,1.0),(-4.4,.85),(-3.0,.45)],'x',(0,y,0),'white',20,'thruster'); g.lathe([(-3.3,.5),(-3.2,.01)],'x',(0,y,0),'glow',16)
def pod(g,m,L=3.7,r=1.75):
    # hangs below z=0
    g.lathe([(-L/2,.7),(-L/2+.35,r*.85),(-L/2+.8,r),(L/2-.8,r),(L/2-.35,r*.85),(L/2,.7)],'x',(0,0,-r-.45),'white',24,'tank')
    for x in(-L/4,L/4): g.torus((x,0,-r-.45),r+.02,.13,'x','dark')
    g.box(-.5,.5,-.5,.5,-.6,.15,'mid')
    if m>=2:
        g.box(-L/2+.3,L/2-.3,-r-.14,-r+.1,-r-.75,-r-.2,'dark',0,'strap')
def pods(g,m,n,step=4.3,double=True):
    for k in range(n):
        for s in((-1,1) if double else (0,)): pod(g.sub(Tr(k*step,s*1.85,0)),m)
    if m>=3:
        for s in(-1,1):
            g.cyl((-1.6,s*3.75,-.55),((n-1)*step+1.6,s*3.75,-.55),.24,'white',10)
            for k in range(n): g.cyl((k*step,s*3.75,-.55),(k*step,s*3.2,-1.2),.2,'white',8)
def hold(g,m):
    L=9+3*m
    g.loft([(0,2.0,-.3,.2,.1),(2.0,2.7,-2.7,.2,.6),(L-2.0,2.7,-2.7,.2,.6),(L,2.0,-.3,.2,.1)],'white','belly')
    for x in(2.6,L/2,L-2.6): g.loft([(x-.18,2.82,-2.82,.1,.65),(x+.18,2.82,-2.82,.1,.65)],'mid','rib')
    for s in(-1,1): g.box(L*.30,L*.44,s*2.72-.06,s*2.72+.06,-2.0,-.7,'dark')
    if m>=2: g.cyl((L*.64,-2.65,-1.3),(L*.64,-3.05,-1.3),.62,'mid',18); g.cyl((L*.64,-3.05,-1.3),(L*.64,-3.12,-1.3),.3,'black',12)
    if m>=3: g.loft([(3.4,2.0,-3.5,-2.6,.25),(L-3.4,2.0,-3.5,-2.6,.25)],'dark','falsebottom')
def cannon(g,m,el=14,az=0):
    g.lathe([(0,1.75),(.55,1.6),(.7,1.35)],'z',(0,0,0),'mid',24,'ring')
    h=g.sub(Tr(0,0,.7,rz=az))
    h.lathe([(0,1.4),(.8,1.35),(1.5,1.0),(1.9,.5),(2.0,.01)],'z',(0,0,0),'white',24,'dome')
    b=h.sub(Tr(.3,0,.95,ry=-el))
    for y in ((0,) if m<3 else(-.6,.6)):
        b.cyl((0,y,0),(1.6,y,0),.52,'white',16); b.cyl((1.6,y,0),(5.4,y,0),.30,'white',14); b.cyl((5.4,y,0),(6.0,y,0),.46,'mid',14); b.cyl((6.0,y,0),(6.03,y,0),.28,'black',10)
        if m>=2:
            for x in(2.3,3.2,4.1): b.cyl((x,y,0),(x+.42,y,0),.56,'dark',16)
    if m>=3: h.box(-1.7,-.7,-.8,.8,.1,1.2,'mid',.12)
def rail(g,m,el=5,az=0):
    g.prism([(-2.0,0),(-1.6,.8),(1.6,.8),(2.0,0)],-1.5,1.5,'mid',.08,'mount')
    h=g.sub(Tr(0,0,.8,rz=az))
    h.prism([(-1.9,0),(-1.4,1.5),(1.0,1.5),(1.9,.35),(1.9,0)],-1.2,1.2,'white',.1,'housing')
    h.box(-1.0,.3,-1.26,-1.1,.35,.9,'black')
    b=h.sub(Tr(.8,0,.95,ry=-el)); L=4.6+1.3*m
    for y in(-.42,.42): b.box(0,L,y-.15,y+.15,-.38,.38,'white',0,'railbar')
    for k in range(1+m): x=L*(k+1)/(m+1.4); b.box(x-.2,x+.2,-.75,.75,-.55,.55,'dark')
    if m>=3:
        for k in range(3): h.cyl((-1.1+k*.95,0,1.4),(-1.1+k*.95,0,2.5),.38,'white',14); h.cyl((-1.1+k*.95,0,2.5),(-1.1+k*.95,0,2.75),.42,'dark',14)
def mesh(g,m):
    g.box(-.9,.9,-.9,.9,0,.7,'mid',.12); g.cyl((0,0,.5),(0,0,3.0),.28,'white',10)
    g.dish(Tr(0,0,3.0,rx=38,ry=32),2.5 if m<3 else 2.8,.95,'white',True)
    if m>=2:
        t=g.sub(Tr(0,0,3.0,rx=38,ry=32)); t.torus((0,0,2.0),.95,.13,'z','white')
        for a in(30,150,270):
            q=math.radians(a); t.cyl((math.cos(q)*2.1,math.sin(q)*2.1,.75),(math.cos(q)*.95,math.sin(q)*.95,2.0),.07,'white',6)
    if m>=3:
        t.torus((0,0,2.8),.6,.12,'z','white')
def mesh_ship(g,m):
    mesh(g,m)
    if m>=3: g.sub(Tr(-4.4,0,0,s=.62)).__class__; mesh(g.sub(Tr(-4.6,0,0,s=.6)),1)
def canopy(g,m):
    # glass dome, long in x, base z=0
    n=9; prof=[]
    g.loft([(-2.6,1.75,-.3,.25,.1),(2.8,1.45,-.3,.25,.1)],'mid','coaming')
    g.loft([(-2.4,1.5,.2,.6,.3),(-1.2,1.45,.2,2.1,.6),(.6,1.35,.2,2.0,.6),(2.6,1.0,.2,.55,.3)],'black','glass')
    fr=[-1.2,.6] if m<3 else [-1.2,-.3,.6,1.6]
    for x in fr:
        z=2.1 if x<0 else(2.0 if x<1 else 1.28); w=1.47 if x<0 else(1.37 if x<1 else 1.2)
        g.loft([(x-.13,w+.05,.2,z+.08,.6),(x+.13,w+.05,.2,z+.08,.6)],'white','frame')
    if m==1:
        g.box(-.2,.45,-1.5,-1.34,.55,1.25,'white',0,'patchhole'); g.box(-.08,.33,-1.56,-1.48,.67,1.13,'black',0,'hole')
        P=[(-.95,-1.52,.7),(-.5,-1.5,1.15),(-.62,-1.48,1.3),(-.1,-1.36,1.65),(.1,-1.05,2.02)]
        for a,b in zip(P,P[1:]): g.cyl(a,b,.13,'white',5)
        for a,b in [(P[1],(.05,-1.5,.95)),(P[3],(.35,-1.4,1.3))]: g.cyl(a,b,.11,'white',5)
    if m==2:
        for a,b in [((-1.0,-1.52,.6),(.35,-1.4,1.55)),((-1.0,-1.5,1.5),(.35,-1.46,.6))]: g.cyl(a,b,.17,'white',4)
        for a,b in [((-.9,-.7,2.12),(.4,.6,2.08)),((-.9,.7,2.12),(.4,-.6,2.08))]: g.cyl(a,b,.17,'white',4)
    if m>=3:
        g.box(-1.3,1.7,-.12,.12,1.95,2.2,'white'); g.cyl((-1.8,.7,.5),(-2.4,.7,4.4),.13,'white',8); g.cyl((-2.6,.7,3.2),(-1.6,.7,3.3),.1,'white',6); g.ball((-2.4,.7,4.4),.26)
def mast(g,h,r=.35):
    for sx,sy in((-r,-r),(r,-r),(-r,r),(r,r)): g.cyl((sx,sy,0),(sx*.5,sy*.5,h),.1,'white',6)
    k=0;z=0
    while z<h-.7:
        a=1-z/h*.5; b=1-(z+.9)/h*.5
        for s in(-1,1): g.cyl((-r*a*(1 if k%2 else -1),s*r*a,z),(r*b*(1 if k%2 else -1),s*r*b,min(h,z+.9)),.07,'white',5)
        z+=.9;k+=1
def array(g,m):
    g.box(-.8,.8,-.8,.8,-.2,.4,'mid',.1); mast(g,5.2)
    g.dish(Tr(0,0,5.2,rx=50,ry=30),1.7,.6)
    if m>=2: g.dish(Tr(.3,-.35,2.9,rx=62,ry=25),1.2,.45)
    if m>=3: q=g.sub(Tr(-2.6,0,0)); q.box(-.5,.5,-.5,.5,-.2,.3,'mid'); mast(q,3.6,.28); q.dish(Tr(0,0,3.6,rx=50,ry=-10),1.2,.45); g.cyl((0,0,5.2),(0,0,7.4),.09,'white',6); g.ball((0,0,7.4),.25,'glow')
def cabin(g,v,m):
    # quarters on the ship: deckhouse, x from 0, base z=0
    L=[5.2,6.8,8.4][m-1] if v==1 else 6.2
    H=2.0
    g.loft([(0,2.0,-.3,H-.6,.3),(.6,2.0,-.3,H,.45),(L-.6,2.0,-.3,H,.45),(L,2.0,-.3,H-.6,.3)],'white','deckhouse')
    if v==1:
        n=int((L-1)/1.15)
        for k in range(n):
            x=1.0+k*1.15
            for s in(-1,1): g.cyl((x,s*1.96,1.05),(x,s*2.08,1.05),.3,'black',14)
        if m>=2: g.box(.8,L-.8,-1.2,1.2,H,H+.25,'mid')
        if m>=3: g.box(1.2,L-1.2,-.9,.9,H+.2,H+.8,'white',.1)
    else:
        for k in range(3):
            x=.9+k*1.7
            for s in(-1,1): g.box(x,x+1.15,s*2.0-.06,s*2.0+.06,.6,1.45,'black')
        xs=[L-1.5]+([1.4] if m>=3 else [])
        for x in xs: g.cyl((x,0,H),(x,0,H+1.7),.36,'white',14); g.cyl((x,0,H+1.7),(x,0,H+1.95),.62,'dark',14)
        if m>=2: g.box(1.0,L-2.4,-1.3,1.3,H,H+.3,'mid')
def plates_on(g,x0,x1,w,z0,z1,m,zt=None):
    # patchwork on the hull flank, both sides
    import random; r=random.Random(5); n=2+2*m; W=(x1-x0)/8
    for s in(-1,1):
        for k in range(n):
            x=x0+(k%8)*W*1.0; row=k%2
            a=z0+.2+r.random()*.5+row*(z1-z0)*.36; b=a+(z1-z0)*(.42+.12*r.random()); L=W*(1.12+.2*r.random()); t=.16+.12*(k%2)
            p=g.sub(Tr(x+L/2,s*(w+t/2),(a+b)/2,ry=(r.random()-.5)*7))
            p.box(-L/2,L/2,-t/2,t/2,-(b-a)/2,(b-a)/2,'white' if k%3 else 'mid',.05,'plate')
            for i in(-1,1):
                for j in(-1,1): p.cyl((i*(L/2-.32),s*t/2,j*((b-a)/2-.3)),(i*(L/2-.32),s*(t/2+.1),j*((b-a)/2-.3)),.13,'dark',8)
# ---------------------------------------------------------------- close up only versions
def deck(g):
    g.prism([(-5.2,0),(-4.6,-.9),(4.6,-.9),(5.2,0)],-3.4,3.4,'mid',0,'deck')
    g.box(-5.2,5.2,-3.4,3.4,0,.18,'white')
    for k in range(4): g.cyl((-3.6+k*2.4,-3.45,-.42),(-3.6+k*2.4,-3.2,-.42),.2,'black',10)
def cu_empty(g):
    for s in(-1,1): g.prism([(s*3.2,.18),(s*3.2,3.4),(s*2.4,3.4),(s*2.0,1.0),(s*2.0,.18)],-1.6,1.6,'white',.06)
    g.box(-2.1,2.1,-1.6,1.6,.18,.8,'mid',.05)
    for x in(-1.2,0,1.2): g.cyl((x,-.6,.8),(x,-.6,.95),.35,'black',14)
def cu_plating(g,m):
    import random; r=random.Random(2)
    for k in range(m+1):
        p=g.sub(Tr((k-m/2)*.5,2.0-k*1.05,.2,rx=12,rz=(r.random()-.5)*8))
        w=4.4-k*.55; h=6.6-k*1.35
        p.box(-w,w,-.22,.22,0,h,'white' if k%2==0 else 'mid',.09,'plate')
        for i in(-1,-.33,.33,1):
            for z in(.55,h-.55): p.cyl((i*(w-.55),-.2,z),(i*(w-.55),-.4,z),.22,'dark',10)
        if k==m: p.cyl((-w*.5,-.26,h*.3),(w*.25,-.26,h*.62),.14,'dark',6); p.box(w*.3,w*.8,-.36,-.2,h*.35,h*.62,'dark',.04)
def cu_bunks(g,m):
    n=1+m; H=7.4; bh=(H-.6)/n
    g.box(-4.2,4.2,1.9,2.2,.18,H,'mid'); g.box(-4.2,-3.9,-2.2,2.2,.18,H,'white'); g.box(3.9,4.2,-2.2,2.2,.18,H,'white'); g.box(-4.3,4.3,-2.3,2.3,H,H+.3,'white')
    for k in range(n):
        z=.45+k*bh
        g.box(-3.9,3.9,-1.9,1.9,z,z+.28,'white'); g.box(-3.8,3.8,-1.75,1.8,z+.28,z+.68,'mid',.1)
        g.box(-3.7,-2.3,-1.3,1.3,z+.68,z+1.02,'white',.12); g.box(-.4,3.7,-1.85,1.85,z+.62,z+.86,'white',.06)
    for x in(2.6,3.3): g.cyl((x,-2.35,.2),(x,-2.35,H),.1,'white',6)
    z=1.0
    while z<H-.3: g.cyl((2.6,-2.35,z),(3.3,-2.35,z),.09,'white',6); z+=.85
    if m>=3: g.cyl((-3.2,-1.6,H),(-3.2,-1.6,H-.7),.07,'white',6); g.ball((-3.2,-1.6,H-.85),.28,'glow')
def cu_mess(g,m):
    g.box(1.9,4.6,-.4,2.4,.18,3.6,'white',.1); g.box(2.3,4.2,-.5,-.38,.9,2.6,'black'); 
    for x in(2.7,3.7): g.cyl((x,.5,3.6),(x,.5,3.8),.5,'dark',16)
    g.cyl((3.9,1.6,3.6),(3.9,1.6,8.2),.45,'white',14); g.cyl((3.9,1.6,8.2),(3.9,1.6,8.6),.7,'mid',14)
    g.box(-4.8,1.1,-1.4,1.4,2.5,2.85,'white',.05)
    for x in(-4.3,.6):
        for y in(-1.1,1.1): g.cyl((x,y,.18),(x,y,2.5),.17,'mid',8)
    for k in range(m+1):
        x=-4.0+k*1.25; y=-.6 if k%2 else .4
        g.lathe([(2.85,.42),(3.7,.42),(3.7,.33),(3.0,.3)],'z',(x,y,0),'white',16,'mug'); g.torus((x-.5,y,3.28),.24,.07,'y','white',n=14)
    if m>=2: g.box(-4.6,.9,-3.1,-2.1,1.3,1.6,'white',.04); [g.box(x-.12,x+.12,-2.9,-2.3,.18,1.3,'mid') for x in(-3.9,.2)]
    if m>=3: g.cyl((-1.9,0,8.8),(-1.9,0,6.9),.07,'white',6); g.lathe([(6.9,.2),(6.2,1.15),(6.15,1.05),(6.7,.1)],'z',(-1.9,0,0),'white',20,'shade'); g.ball((-1.9,0,6.2),.42,'glow')
def smug(t,m):
    # Mk I a plain belly hold, Mk II its flank open on a hidden bay, Mk III the false bottom let down with crates on it
    z=3.7 if m<3 else 5.2; q=t.sub(Tr(-4.7,0,z,s=.78)); L=12
    q.loft([(0,2.0,-.3,.2,.1),(2.0,3.0,-2.9,.2,.6),(L-2.0,3.0,-2.9,.2,.6),(L,2.0,-.3,.2,.1)],'white','belly')
    for x in(2.6,L/2,L-2.6): q.loft([(x-.18,3.12,-3.02,.1,.65),(x+.18,3.12,-3.02,.1,.65)],'mid','rib')
    if m==1: q.box(3.4,5.2,-3.07,-2.95,-2.0,-.8,'dark')
    else:
        q.box(2.95,5.7,-3.08,-2.9,-2.3,-.45,'black'); q.box(6.35,8.95,-3.08,-2.9,-2.3,-.45,'black')
        for x in(3.0,6.4): d=q.sub(Tr(x,-3.0,-2.35,rx=62)); d.box(0,2.6,-.1,.1,-1.9,0,'white',0,'flap')
        for x in(3.3,4.6,6.8): q.box(x,x+1.0,-3.12,-3.0,-2.25,-1.35,'white')
    if m>=3:
        q.box(1.8,L-1.8,-2.6,2.6,-5.0,-4.7,'white',0,'falsebottom')
        for x in(2.2,L-2.2):
            for y in(-2.3,2.3): q.cyl((x,y,-4.7),(x,y,-2.7),.14,'white',6)
        for x in(2.8,4.9,7.0): q.box(x,x+1.6,-2.2,-.7,-4.7,-3.4,'mid' if x==4.9 else 'white',.06,'crate')
    H=z-2.4*.78-(0 if m<3 else 1.7)
    for x in(-2.6,2.6): t.box(x-.3,x+.3,-1.6,1.6,0,max(.3,H),'mid')
def closeup(slot,v,m):
    g=G('m%d%d%d'%(slot,v,m)); deck(g); t=g.sub(Tr(0,0,.18))
    if v==0: cu_empty(g)
    elif slot==1:
        h=5.0 if v==1 else 4.4
        q=t.sub(Tr(3.4 if v==1 else 3.2,0,3.3)); (stovepipe if v==1 else ion)(q,m)
        for x in(-2.6,2.2): t.box(x-.35,x+.35,-1.7,1.7,0,1.3,'mid')
    elif slot==2 and v==1:
        n=1+m
        for k in range(n):
            q=t.sub(Tr((k-(n-1)/2)*(8.8/n),0,0)); r=min(1.75,4.1/n)
            q.lathe([(0,r*.7),(.5,r),(5.4,r),(6.0,r*.6),(6.3,r*.35)],'z',(0,0,0),'white',24,'tank')
            for z in((1.6,) if m<2 else(1.5,4.3)): q.torus((0,0,z),r+.02,.17,'z','dark')
            q.cyl((0,0,6.2),(0,0,6.9),.28,'mid',10)
        if m>=3: t.cyl((-4.0,0,6.9),(4.0,0,6.9),.32,'white',12)
    elif slot==2:
        smug(t,m)
    elif slot==3 and v==1: cannon(t.sub(Tr(-2.0,0,0,s=1.25)),m,18)
    elif slot==3: rail(t.sub(Tr(-2.2,0,0,s=1.1 if m<3 else .98)),m,7)
    elif slot==4 and v==1: cu_plating(t,m)
    elif slot==4: mesh(t.sub(Tr(-.4,0,0,s=1.25)),m)
    elif slot==5 and v==1: cu_bunks(g,m)
    elif slot==5: cu_mess(g,m)
    elif slot==6 and v==1:
        t.box(-4.4,4.4,-2.7,2.7,0,1.2,'white',.15); canopy(t.sub(Tr(-.1,0,1.45,s=1.55)),m)
    else: array(t.sub(Tr(.6,0,.2,s=1.18 if m<3 else 1.1)),m)
    return g
# ---------------------------------------------------------------- player hulls
H={1:dict(L=25.0,w=3.5,z1=5.6),2:dict(L=20.5,w=4.1,z1=6.3),3:dict(L=28.5,w=2.7,z1=4.7)}
def ship(shape,have):
    g=G('hull'); h=H[shape]; L,w,z1=h['L'],h['w'],h['z1']; zc=z1/2
    parts={}
    def grp(n,T=None):
        q=G(n,T); parts[n]=q; return q
    parts['hull']=g; c=1.0
    # spine
    if shape==1:
        g.loft([(0,w,0,z1,c),(L,w,0,z1,c)],'white','spine')
        for k in range(6): x=L*k/5; g.loft([(x-.32,w+.28,-.28,z1+.28,c+.1),(x+.32,w+.28,-.28,z1+.28,c+.1)],'white','frame')
        for s in(-1,1):
            for k in range(5):
                x=L*k/5; g.box(x+.9,x+4.1,s*(w+.02)-.07,s*(w+.02)+.07,.9,2.5,'mid',0,'cargodoor')
                g.box(x+1.6,x+3.4,s*(w+.02)-.05,s*(w+.02)+.05,3.6,4.35,'black',0,'window')
    elif shape==2:
        g.loft([(0,w-.5,.3,z1-.3,1.4),(1.6,w,0,z1,1.7),(L-2,w,0,z1,1.7),(L,w-.5,.3,z1-.3,1.4)],'white','spine')
        for k in range(4):
            x=1.2+k*(L-5.4)/3.2; g.loft([(x,w+.34,.9,z1-.5,1.5),(x+4.3,w+.34,.9,z1-.5,1.5)],'white','armorbelt')
        for s in(-1,1):
            for k in range(4): x=2.6+k*(L-5.4)/3.2; g.box(x,x+1.5,s*(w+.36)-.05,s*(w+.36)+.05,3.5,4.0,'black',0,'slit')
            g.loft([(3,1.1,-.2,2.1,.5),(L-4,1.1,-.2,2.1,.5)],'mid','skid').matrix_world=Tr(0,s*(w+.5),-.3)
    else:
        g.loft([(0,w,.2,z1-.2,1.2),(L*.6,w,.0,z1,1.2),(L,w-.5,.4,z1-.5,1.0)],'white','spine')
        for k in range(5): x=.4+(L-.8)*k/4; g.loft([(x-.22,w+.2-(.4 if k==4 else 0),-.15,z1+.15-(.4 if k==4 else 0),1.2),(x+.22,w+.2-(.4 if k==4 else 0),-.15,z1+.15-(.4 if k==4 else 0),1.2)],'mid','frame')
        for s in(-1,1):   # long tanks
            g.lathe([(2,.4),(3,1.15),(L-9,1.15),(L-7.5,.3)],'x',(0,s*(w+.95),1.5),'white',20,'longtank')
            for x in(5,10.5,16): g.torus((x,s*(w+.95),1.5),1.17,.14,'x','dark')
            for k in range(4): x=L*(k+.5)/4-1; g.box(x,x+1.7,s*(w-.02)-.09,s*(w-.02)+.09,3.0,3.55,'black',0,'window')
    # fin
    fh,ft={1:(3.6,.32),2:(4.6,.42),3:(3.0,.25)}[shape]
    sx=.3
    g.prism([(sx+.4,z1-.1),(sx-1.6,z1+fh),(sx+1.7,z1+fh),(sx+6.0,z1-.1)],-ft,ft,'white',0,'fin')
    g.prism([(sx-1.7,z1+fh-.1),(sx-1.9,z1+fh+.45),(sx+1.9,z1+fh+.45),(sx+1.8,z1+fh-.1)],-ft-.18,ft+.18,'dark',0,'fincap')
    # nose
    if shape==1: ns=[(L,w-.3,.2,z1-.2,1),(L+2.6,w-.7,.4,z1-1.2,1),(L+5.4,1.5,.9,2.9,.6),(L+5.9,1.1,1.2,2.5,.5)]
    elif shape==2: ns=[(L,w-.6,.4,z1-.5,1.4),(L+2.4,w-1.0,.5,z1-1.4,1.3),(L+4.2,2.2,.8,3.4,.9),(L+4.5,1.8,1.1,3.0,.7)]
    else: ns=[(L,w-.55,.5,z1-.6,1),(L+3.2,w-.9,.7,z1-1.3,.9),(L+7.4,.8,1.3,2.5,.4),(L+8.4,.25,1.7,2.1,.1)]
    g.loft(ns,'white','nose')
    a,b=ns[0],ns[1]
    def at(x):
        for p,q in zip(ns,ns[1:]):
            if p[0]<=x<=q[0]: t=(x-p[0])/(q[0]-p[0]); return [p[i]+(q[i]-p[i])*t for i in range(5)]
    for f0,f1 in((.9,1.9),):  # wraparound cockpit glass band
        p,q=at(L+f0+1.4),at(L+f1+1.9)
        g.loft([(p[0],p[1]+.05,p[3]-p[4]-.75,p[3]+.05,p[4]),(q[0],q[1]+.05,q[3]-q[4]-.55,q[3]+.05,q[4])],'black','glass')
    if shape==1: g.box(L+1.0,L+3.4,-.7,.7,-.35,.9,'mid',.1,'chin')
    g.cyl((ns[-1][0]-.2,0,ns[-1][2]+.4),(ns[-1][0]+1.8,0,ns[-1][2]+.4),.09,'white',6,name='probe')
    # belly pipe, deck hatch
    g.box(1,L-1,-.8,.8,z1,z1+.22,'mid',0,'spinewalk')
    # engine collar
    g.loft([(-1.0,2.6,zc-2.6,zc+2.6,.8),(0,w-.4,.4,z1-.4,1)],'mid','collar')
    ev,em=have.get(1,(0,1)); e=grp('engine',Tr(-1.0,0,zc,s=.98 if shape!=3 else .86))
    (stovepipe(e,em) if ev==1 else ion(e,em) if ev==2 else bare_engine(e))
    cv,cm=have.get(2,(0,1)); q=grp('cargo',Tr(2.6,0,-.1))
    if cv==1: n=min(2+cm,int((L-2)/4.3)); pods(q,cm,n)
    elif cv==2: hold(q.sub(Tr(-.6,0,0)),min(cm,3) if shape!=2 else min(cm,2))
    else:
        for k in range(3): q.box(k*5.2,k*5.2+3.4,-.9,.9,-.35,.1,'dark')
    wv,wm=have.get(3,(0,1)); q=grp('weapon',Tr(8.4 if shape!=2 else 7.8,0,z1+.2,s=1.0))
    if wv==1: cannon(q,wm,14,-10)
    elif wv==2: rail(q,wm,4,-6)
    sv,sm=have.get(4,(0,1)); q=grp('shield')
    if sv==1: plates_on(q,1.0,L-1.0,w+(.3 if shape==2 else .1 if shape==1 else .05) + (0 if shape!=3 else 0),.7,z1-.5,sm)
    elif sv==2: mesh_ship(q.sub(Tr(L-1.4,0,z1+.2,s=.82)),sm)
    qv,qm=have.get(5,(0,1)); q=grp('quarters',Tr({1:13.6,2:10.6,3:15.2}[shape],0,z1+.1,s=1 if shape!=2 else .85))
    if qv: cabin(q,qv,qm)
    bv,bm=have.get(6,(0,1)); q=grp('bridge',Tr(L+.9,0,at(L+.9)[3]-.1,ry=16 if shape!=3 else 9))
    if bv==1: canopy(q.sub(Tr(.3,0,0,s=.86)),bm)
    elif bv==2: array(q.sub(Tr(.3,0,0,ry=-16 if shape!=3 else -9,s=.95)),bm)
    return parts
# ---------------------------------------------------------------- enemies, nose +x
def vulture():
    g=G('vulture')
    g.loft([(0,2.0,-.6,2.6,.7),(7,2.4,-.9,3.0,.8),(11,1.7,-.4,2.6,.7)],'white','body')
    # hunched neck and beak
    g.loft([(11,1.4,.0,2.4,.6),(13.5,1.1,.9,3.1,.5),(16,1.3,.6,3.0,.6),(18.4,.8,.0,1.8,.4),(19.6,.2,-.7,-.1,.08)],'white','beak')
    for s in(-1,1): g.box(15.2,17.0,s*1.22-.12,s*1.22+.12,1.6,2.4,'black')
    def wing(s,k,drop,mat):  # ragged feathered wings
        for i in range(k):
            x=1.0+i*1.9; l=9.2-i*.95+(i%2)*.9
            g.add([(x,s*1.6,2.2),(x+2.1,s*1.6,2.2),(x-1.6-.3*i,s*l,drop+i*.3),(x-2.7-.3*i,s*(l-.2),drop+i*.3),(x,s*1.6,1.8),(x+2.1,s*1.6,1.8),(x-1.6-.3*i,s*l,drop-.3+i*.3),(x-2.7-.3*i,s*(l-.2),drop-.3+i*.3)],
              [(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],mat if i%2 else 'white',name='feather')
    wing(-1,4,-2.4,'mid'); wing(1,3,6.4,'mid')
    for y,r in((-1.1,1.0),(1.2,1.25)):
        g.lathe([(0,r*.8),(-1.2,r),(-2.6,r*1.3),(-2.6,r*1.1),(-1.0,r*.6)],'x',(0,y,1.0),'white',18,'eng'); g.lathe([(-1.3,r*.7),(-1.2,.01)],'x',(0,y,1.0),'glow',16)
    p=g.sub(Tr()); 
    for x,a,b in((2.2,.2,1.7),(5.0,.6,2.2),(8.0,.1,1.6)): p.sub(Tr(x,-2.3,a,rx=-3,ry=6*(-1)**int(x))).box(0,2.1,-.22,.1,0,b-a,'mid',.05)
    for s in(-1,1): g.cyl((10.5,s*1.9,-.5),(17.2,s*1.9,-.9),.22,'white',10); g.box(9.4,12,s*1.9-.45,s*1.9+.45,-.95,.0,'mid',.1)
    g.cyl((4,0,2.9),(3.0,.6,6.0),.1,'white',6)
    return g
def cutter():
    g=G('cutter')
    g.loft([(0,2.2,0,3.2,.9),(4,2.7,-.2,3.6,1.0),(14,2.4,-.1,3.3,1.0),(20,1.2,.3,2.0,.6),(23,.25,.7,1.2,.1)],'white','body')
    g.loft([(5.0,1.6,3.3,4.9,.5),(9.2,1.5,3.2,4.7,.5),(11.4,1.1,3.0,3.5,.2)],'white','bridge'); g.loft([(9.0,1.56,3.9,4.5,.1),(10.4,1.36,3.6,3.95,.1)],'black','glass')
    for s in(-1,1):
        g.add([(1,s*2.4,1.4),(8,s*2.4,1.4),(3.2,s*7.6,.2),(.4,s*7.6,.2),(1,s*2.4,1.9),(8,s*2.4,1.9),(3.2,s*7.6,.5),(.4,s*7.6,.5)],[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],'white',name='wing')
        g.lathe([(-1.6,.3),(-1.2,.75),(3.6,.75),(4.6,.2)],'x',(0.2,s*7.7,.35),'white',16,'tip')
        g.box(5.5,15.5,s*2.62-.1,s*2.62+.1,1.55,2.05,'black',0,'stripe')
        # sheriff star on the flank
        st=[]
        for k in range(10): a=math.pi/2+k*math.pi/5; r=1.15 if k%2==0 else .48; st.append((.75+math.cos(a)*r,5.05+math.sin(a)*r))
        g.prism(st,s*.2-.06,s*.2+.06,'black',0,'star')
        g.lathe([(0,.9),(-1.2,1.0),(-2.2,1.25),(-2.2,1.05),(-1,.6)],'x',(0,s*1.15,1.6),'white',18,'eng'); g.lathe([(-1.3,.7),(-1.2,.01)],'x',(0,s*1.15,1.6),'glow',16)
    g.prism([(-.4,3.2),(-1.6,6.9),(1.8,6.9),(5.0,3.4)],-.2,.2,'white',0,'fin')
    cannon(g.sub(Tr(14.6,0,3.1,s=.62)),2,3)
    g.cyl((7,0,4.9),(7,0,5.5),.45,'glow',14)
    return g
def reaver():
    g=G('reaver')
    g.loft([(0,2.8,-1.2,3.6,.9),(5,3.4,-1.6,4.4,1.2),(12,3.0,-1.2,3.8,1.2),(16,1.9,-.4,2.6,.8),(18.5,1.2,.0,1.8,.5)],'mid','body')
    for k in range(5): x=1.4+k*2.5; q=4.5-.12*k*k*.5; g.add([(x-.2,-.35,q-.6),(x+1.7,-.35,q-.6),(x-1.6,0,q+3.0-.35*k),(x-.2,.35,q-.6),(x+1.7,.35,q-.6)],[(0,1,2),(3,2,4),(0,2,3),(1,4,2),(0,3,4,1)],'white',name='spike')
    for s in(-1,1):
        # tusks
        P=[(13.5,s*2.3,-.2),(17.0,s*3.3,-.9),(20.2,s*2.9,-.7),(22.6,s*1.6,.5)]
        for i,(a,b) in enumerate(zip(P,P[1:])): g.cyl(a,b,.62-.18*i,'white',12,.62-.18*(i+1),'tusk')
        for k in range(3): x=(.8,3.0,11.0)[k]; g.add([(x,s*3.0,1.8),(x+1.9,s*3.0,1.8),(x+.2,s*(6.4-.6*k),2.4),(x,s*3.0,.7),(x+1.9,s*3.0,.7)],[(0,1,2),(3,2,4),(0,2,3),(1,4,2),(0,3,4,1)],'white',name='barb')
        g.box(15.2,17.3,s*1.75-.35,s*1.75+.2,1.3,1.9,'glow')
        # sigil
        g.prism([(8.0,3.2),(9.5,1.5),(8.0,-.2),(6.5,1.5)],s*3.25-.18,s*3.25+.18,'white',0,'sigil'); g.prism([(8.0,2.2),(8.6,1.5),(8.0,.8),(7.4,1.5)],s*3.4-.12,s*3.4+.12,'black',0,'sigil2')
        g.lathe([(0,1.1),(-1.4,1.3),(-2.8,1.6),(-2.8,1.35),(-1.2,.8)],'x',(0,s*1.5,1.0),'white',18,'eng'); g.lathe([(-1.5,.9),(-1.4,.01)],'x',(0,s*1.5,1.0),'glow',16)
    return g
def enforcer():
    g=G('enforcer')
    g.loft([(0,3.6,-1.6,3.4,1.0),(1.4,4.0,-2.0,3.8,1.2),(16.5,4.0,-2.0,3.8,1.2),(20.5,2.6,-1.0,2.2,.8)],'white','slab')
    for k in range(4): x=2.6+k*4.1; g.loft([(x-.25,4.2,-2.2,4.0,1.2),(x+.25,4.2,-2.2,4.0,1.2)],'mid','band')
    for s in(-1,1):
        for k in range(3): x=3.5+k*4.1; g.box(x,x+2.5,s*4.02-.1,s*4.02+.1,-.8,.9,'mid',.05,'panel'); g.box(x+.3,x+2.2,s*4.02-.08,s*4.02+.08,1.6,2.1,'black',0,'slit')
        g.loft([(1,.9,-1.2,1.0,.4),(9,.9,-1.2,1.0,.4),(10.4,.5,-.7,.5,.2)],'white','sponson').matrix_world=Tr(0,s*5.0,-1.3)
        for y in(-1.9,1.9): pass
        g.box(-1.4,.2,s*2.0-1.3,s*2.0+1.3,-.4,2.2,'mid',.1); g.box(-1.5,-1.38,s*2.0-1.0,s*2.0+1.0,-.1,1.9,'glow')
    g.loft([(17.8,3.62,.5,1.5,.1),(19.6,2.98,.35,1.2,.1)],'black','visor'); g.box(20.45,20.56,-1.9,1.9,.3,1.15,'black'); [g.box(20.45,20.56,-1.7,1.7,-.75+k*.4,-.58+k*.4,'dark') for k in range(2)]
    t=g.sub(Tr(8.5,0,3.8)); t.loft([(-2.6,2.0,0,1.9,.5),(1.6,2.0,0,1.9,.5),(2.8,1.4,0,1.1,.3)],'white','turret')
    for y in(-.7,.7): t.cyl((2,y,.9),(8.0,y,1.1),.36,'white',12); t.cyl((7.4,y,1.08),(8.4,y,1.11),.52,'dark',12)
    g.loft([(1.6,1.4,3.7,6.0,.3),(4.4,1.4,3.7,5.6,.3)],'white','tower'); g.box(3.4,4.5,-1.44,1.44,4.7,5.2,'black'); g.cyl((2.2,.8,6),(2.2,.8,8),.09,'white',6); g.cyl((2.8,-.6,6),(2.8,-.6,7.2),.09,'white',6)
    return g
ENEMY=[vulture,cutter,reaver,enforcer]
