from models import *
import locales as LOC
import os
reset(); A={i:(1,2) for i in range(1,7)}; B={1:(2,3),2:(2,2),3:(2,3),4:(2,3),5:(2,2),6:(2,3)}
sc=bpy.context.scene; seen=set()
def put(name,f,x,y):
    f(); new=[o for o in sc.objects if o.name not in seen]; c=bpy.data.collections.new(name); sc.collection.children.link(c); bpy.context.view_layer.update()
    for o in new: o.matrix_world=Matrix.Translation((x,y,0))@o.matrix_world; c.objects.link(o); sc.collection.objects.unlink(o); seen.add(o.name)
for i,n in enumerate(('Hauler','Bulwark','Runner')):
    for j,(k,l) in enumerate((('bare',{}),('loadout A',A),('loadout B',B))): put(n+' '+k,lambda:ship(i+1,l),j*50,-i*25)
for i,(n,e) in enumerate(zip(('Raider Vulture','Patrol Cutter','Reaver Gunship','Ariati Enforcer'),ENEMY)): put(n,e,i*40,-80)
N=[('Stovepipe Drive','Ion Drive'),('Tank pods','Smuggler hold'),('Ion Cannon','Rail Gun'),('Patchwork Plating','Deflector Mesh'),('Six bunks','Mess hall'),('Cracked canopy','Long range array')]
for s in range(6):
    for v in(0,1):
        for m in(1,2,3): put(N[s][v]+' Mk '+'I'*m,lambda:closeup(s+1,v+1,m),(v*3+m-1)*16,-105-s*14)
for i,(n,f) in enumerate({**LOC.SPACE,**LOC.LAND,'cantina':LOC.cantina}.items()):
    def go():
        g=G(n); LOC.SPACEV[0]=n in LOC.SPACE; f(g)
        for o in g.o: o.matrix_world=LOC.ROOT.inverted()@o.matrix_world
    put('Place '+n,go,(i%4)*140,-280-(i//4)*140)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)),'Rim Runner models.blend'),compress=True)
