from models import *; from shoot import shoot
import ink, pickle, itertools
FR=(32,20)
def extent(az,el):
    a,e=math.radians(az),math.radians(el); back=Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e))); right=Vector((math.cos(a),math.sin(a),0)); up=back.cross(right)
    bpy.context.view_layer.update(); P=[]
    for o in bpy.context.scene.objects:
        if o.type=='MESH':
            m=np.array(o.matrix_world); c=np.array([v.co[:] for v in o.data.vertices]); P.append(c@m[:3,:3].T+m[:3,3])
    P=np.concatenate(P); X=P@np.array(right); Y=P@np.array(up); return X.min(),X.max(),Y.min(),Y.max()
KEY={1:'engine',2:'cargo',3:'weapon',4:'shield',5:'quarters',6:'bridge'}
def only(slot,v,m,hull=1):
    """hull plus one slot; slot 0 is the hull alone"""
    reset(); p=ship(hull,{slot:(v,m)} if v else {})
    keep=set(o.name for o in p['hull'].o); mod=set(o.name for o in p[KEY[slot]].o) if slot else set()
    for q in p.values():
        for o in list(q.o):
            if o.name not in keep and o.name not in mod: bpy.data.objects.remove(o)
        q.o=[]
    return mod
VARS=[(s,v,m) for s in range(1,7) for v in(1,2) for m in(1,2,3)]+[(1,0,1),(2,0,1)]
def shot(t,fit,bbox,hull):
    mod=only(*t,hull); d=shoot('lay/tmp%d'%hull,*FR,fit=fit,pad=0,bbox=bbox,spp=36)
    idx=[o.pass_index for o in bpy.context.scene.objects if o.type=='MESH' and o.name in mod]
    q=ink.prep(d); im,m=ink.engrave(q); b=ink.down((np.isin(np.rint(d['id']),idx)&(d['a']>.5)).astype(float),3)>.45
    return im>0,m,b
CROSS=np.array([[0,1,0],[1,1,1],[0,1,0]],np.uint8)
grow=lambda B: ink.cv2.dilate(B.astype(np.uint8),CROSS)>0
# S: one scale for every hull and for the places (4.9 px a unit), ship origin at pixel 56, 66.
# L: each hull as large as 300 by 146 allows.
SPPU,SORG,SFIT=4.9,(56,66),(240,120)
def main(hull):
    out={}
    bb=[]
    for t in [(0,0,0)]+VARS: only(*t,hull); bb.append(extent(*FR))
    bb=np.array(bb); B4=(bb[:,0].min(),bb[:,1].max(),bb[:,2].min(),bb[:,3].max()); out['bbox']=B4
    pp=min(292/(B4[1]-B4[0]),138/(B4[3]-B4[2])); cx,cy=(B4[0]+B4[1])/2,(B4[2]+B4[3])/2
    boxes={'L':((300,146),(cx-150/pp,cx+150/pp,cy-73/pp,cy+73/pp)),
           'S':(SFIT,(-SORG[0]/SPPU,(SFIT[0]-SORG[0])/SPPU,-(SFIT[1]-SORG[1])/SPPU,SORG[1]/SPPU))}
    for name,(fit,bbox) in boxes.items():
        I0,M0,_=shot((0,0,0),fit,bbox,hull); out[name,0]=(I0,grow(M0))      # one black pixel round the hull, so it reads on white ground
        for t in VARS:
            I,M_,B=shot(t,fit,bbox,hull); B&=M_; near=grow(B); halo=near&~B&~M0
            delta=M_&~B&(M0|~near)&((I!=I0)|(M_!=M0)); line=delta&near&~I
            out[name,1,t]=(I,delta); out[name,2,t]=(I&~halo,B|line|halo)
        print(hull,name,fit,bbox)
    pickle.dump(out,open('lay/hull%d.pkl'%hull,'wb'))
if __name__=='__main__':
    import sys; main(int(sys.argv[1]))
