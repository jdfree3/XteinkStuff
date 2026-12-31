import bpy, bmesh, math, numpy as np
from mathutils import Vector, Matrix
M={}
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    M.clear()
    for n,a,e in [('white',.82,0),('mid',.42,0),('dark',.10,0),('black',.012,0),('glow',1,2.2)]:
        m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear()
        o=nt.nodes.new('ShaderNodeOutputMaterial')
        if e: s=nt.nodes.new('ShaderNodeEmission'); s.inputs[0].default_value=(1,1,1,1); s.inputs[1].default_value=e
        else: s=nt.nodes.new('ShaderNodeBsdfDiffuse'); s.inputs[0].default_value=(a,a,a,1)
        nt.links.new(s.outputs[0],o.inputs[0]); M[n]=m
class G:
    """a group: objects parented under one empty transform, with one origin"""
    def __init__(s,name='g',T=None): s.name=name; s.T=T or Matrix.Identity(4); s.o=[]; s.k=0
    def add(s,verts,faces,mat='white',smooth=False,bevel=0,name='part'):
        me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts],[],faces); me.validate()
        bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        if bevel: bmesh.ops.bevel(bm,geom=[e for e in bm.edges if e.is_manifold and e.calc_face_angle(0)>.5],offset=bevel,segments=1,affect='EDGES')
        bm.to_mesh(me); bm.free()
        if smooth:
            for p in me.polygons: p.use_smooth=True
            me.set_sharp_from_angle(angle=math.radians(38))
        me.materials.append(M[mat])
        ob=bpy.data.objects.new(s.name+'.'+name,me); bpy.context.scene.collection.objects.link(ob)
        ob.matrix_world=s.T; s.o.append(ob); return ob
    def sub(s,T): g=G(s.name,s.T@T); g.o=s.o; return g
    # primitives
    def box(s,x0,x1,y0,y1,z0,z1,mat='white',bevel=0,name='box'):
        v=[(x,y,z) for x in(x0,x1) for y in(y0,y1) for z in(z0,z1)]
        return s.add(v,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],mat,False,bevel,name)
    def loft(s,secs,mat='white',name='loft',smooth=False,bevel=0):
        """secs: (x, halfwidth, z0, z1, chamfer[, topscale]) chamfered rectangles lofted along x"""
        v=[];f=[]
        for q in secs:
            x,w,a,b,c=q[:5]; t=q[5] if len(q)>5 else 1
            c=min(c,w*.98,(b-a)*.49)
            for y,z in [(-w,a+c),(-w*t,b-c),(-(w*t-c),b),(w*t-c,b),(w*t,b-c),(w,a+c),(w-c,a),(-(w-c),a)]: v.append((x,y,z))
        n=8
        for i in range(len(secs)-1):
            for k in range(n): f.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
        f.append(tuple(range(n))); f.append(tuple((len(secs)-1)*n+k for k in range(n)))
        return s.add(v,f,mat,smooth,bevel,name)
    def lathe(s,prof,axis='x',c=(0,0,0),mat='white',n=28,name='lathe',smooth=True,close=False,cap=True):
        """prof: (along, radius) revolved round an axis through c"""
        v=[];f=[]
        for a,r in prof:
            for k in range(n):
                t=2*math.pi*k/n; p=(math.cos(t)*r,math.sin(t)*r)
                q={'x':(a,p[0],p[1]),'y':(p[0],a,p[1]),'z':(p[0],p[1],a)}[axis]
                v.append((q[0]+c[0],q[1]+c[1],q[2]+c[2]))
        m=len(prof)
        for i in range(m-1 if not close else m):
            j=(i+1)%m
            for k in range(n): f.append((i*n+k,i*n+(k+1)%n,j*n+(k+1)%n,j*n+k))
        if not close and cap: f.append(tuple(range(n))); f.append(tuple((m-1)*n+k for k in range(n)))
        return s.add(v,f,mat,smooth,0,name)
    def cyl(s,p,q,r,mat='white',n=20,r2=None,name='cyl'):
        p=Vector(p);q=Vector(q);d=(q-p); L=d.length; R=d.to_track_quat('Z','Y').to_matrix()
        r2=r if r2 is None else r2; v=[]
        for a,rr in((0,r),(L,r2)):
            for k in range(n):
                t=2*math.pi*(k+.5)/n; v.append(p+R@Vector((math.cos(t)*rr,math.sin(t)*rr,a)))
        f=[(k,(k+1)%n,n+(k+1)%n,n+k) for k in range(n)]+[tuple(range(n)),tuple(range(n,2*n))]
        return s.add(v,f,mat,n>8,0,name)
    def torus(s,c,R,r,axis='x',mat='white',name='torus',n=40):
        return s.lathe([(r*math.sin(2*math.pi*k/10),R+r*math.cos(2*math.pi*k/10)) for k in range(10)],axis,c,mat,n,name,True,True)
    def ball(s,c,r,mat='white',name='ball',sz=1):
        return s.lathe([(-r*math.cos(math.pi*k/12)*sz,max(.001,r*math.sin(math.pi*k/12))) for k in range(13)],'z',c,mat,24,name)
    def dish(s,T,r,d,mat='white',mesh=False):
        """paraboloid opening toward local +z"""
        g=s.sub(T); n=7
        o=[(d*(k/n)**2,max(.01,r*k/n)) for k in range(n+1)]; i=[(a+.12*r/2,max(.005,q-.04*r)) for a,q in reversed(o)]
        g.lathe(o+i[:],'z',(0,0,0),mat,30,'dish')
        g.cyl((0,0,0),(0,0,d*1.7),r*.05,'dark',6); g.ball((0,0,d*1.8),r*.13,'white','feed')
        if mesh:
            g.torus((0,0,d*.27+.13),r*.52,r*.035,'z','dark'); 
            for k in range(3):
                a=math.pi*k/3; c,s_=math.cos(a)*r*.93,math.sin(a)*r*.93
    def prism(s,pts,y0,y1,mat='white',bevel=0,name='prism',axis='y'):
        """polygon in xz extruded in y (or xy extruded in z)"""
        n=len(pts)
        if axis=='y': v=[(x,y0,z) for x,z in pts]+[(x,y1,z) for x,z in pts]
        else: v=[(x,y,y0) for x,y in pts]+[(x,y,y1) for x,y in pts]
        f=[tuple(range(n)),tuple(range(n,2*n))]+[(k,(k+1)%n,n+(k+1)%n,n+k) for k in range(n)]
        return s.add(v,f,mat,False,bevel,name)
def Tr(x=0,y=0,z=0,rx=0,ry=0,rz=0,s=1):
    return Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(rz),4,'Z')@Matrix.Rotation(math.radians(ry),4,'Y')@Matrix.Rotation(math.radians(rx),4,'X')@Matrix.Scale(s,4)
