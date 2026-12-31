import sys, os, OpenEXR
from lib import *
def shoot(path,az,el,ppu=None,fit=None,pad=6,ss=3,spp=48,light=(-.35,-.75,1.0),hide=(),bbox=None,save=True):
    """orthographic render. az: degrees the camera swings toward +x from square on starboard. Returns dict of arrays."""
    sc=bpy.context.scene
    for o in [o for o in sc.objects if o.type in('CAMERA','LIGHT')]: bpy.data.objects.remove(o)
    a,e=math.radians(az),math.radians(el)
    back=Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))
    right=Vector((math.cos(a),math.sin(a),0)); up=back.cross(right)
    P=[]; bpy.context.view_layer.update()
    for o in sc.objects:
        if o.type=='MESH' and o not in hide:
            n=len(o.data.vertices); c=np.empty(n*3); o.data.vertices.foreach_get('co',c); mw=np.array(o.matrix_world); P.append(c.reshape(-1,3)@mw[:3,:3].T+mw[:3,3])
    P=np.concatenate(P); X=P@np.array(right); Y=P@np.array(up); Z=P@np.array(back)
    x0,x1,y0,y1=bbox or (X.min(),X.max(),Y.min(),Y.max())
    if fit: ppu=min((fit[0]-2*pad)/(x1-x0),(fit[1]-2*pad)/(y1-y0)); W,Hh=fit
    else: W=int(math.ceil((x1-x0)*ppu+2*pad)); Hh=int(math.ceil((y1-y0)*ppu+2*pad))
    cam=bpy.data.cameras.new('cam'); cam.type='ORTHO'; cam.ortho_scale=max(W,Hh)/ppu; cam.clip_end=1000
    co=bpy.data.objects.new('cam',cam); sc.collection.objects.link(co)
    ctr=right*((x0+x1)/2)+up*((y0+y1)/2)+back*(Z.max()+20)
    R=Matrix((right,up,back)).transposed().to_4x4(); co.matrix_world=Matrix.Translation(ctr)@R; sc.camera=co
    L=(right*light[0]+up*light[2]*.8+back*(-light[1])).normalized()
    su=bpy.data.lights.new('sun','SUN'); su.energy=3.1; su.angle=.05; so=bpy.data.objects.new('sun',su); sc.collection.objects.link(so)
    so.matrix_world=L.to_track_quat('Z','Y').to_matrix().to_4x4()
    w=bpy.data.worlds.get('w') or bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
    bg=[n for n in w.node_tree.nodes if n.type=='BACKGROUND']
    if not bg:
        b=w.node_tree.nodes.new('ShaderNodeBackground'); o=w.node_tree.nodes.new('ShaderNodeOutputWorld'); w.node_tree.links.new(b.outputs[0],o.inputs[0]); bg=[b]
    bg[0].inputs[0].default_value=(1,1,1,1); bg[0].inputs[1].default_value=.28
    r=sc.render; r.engine='CYCLES'; sc.cycles.samples=spp; sc.cycles.use_denoising=True; sc.cycles.max_bounces=3; sc.cycles.device='CPU'
    r.film_transparent=True; r.resolution_x=W*ss; r.resolution_y=Hh*ss; r.resolution_percentage=100
    vl=sc.view_layers[0]; vl.use_pass_normal=True; vl.use_pass_object_index=True; vl.use_pass_z=True; vl.use_pass_material_index=True
    for i,o in enumerate([o for o in sc.objects if o.type=='MESH']): o.pass_index=i+1
    for i,n in enumerate(M): M[n].pass_index=i+1
    r.image_settings.media_type='MULTI_LAYER_IMAGE'; r.image_settings.file_format='OPEN_EXR_MULTILAYER'; r.image_settings.color_depth='32'
    r.filepath=path+'.exr'; bpy.ops.render.render(write_still=True)
    ch={k:v for p in OpenEXR.File(path+'.exr',separate_channels=True).parts for k,v in p.channels.items() if 'Noisy' not in k}
    g=lambda s:[v.pixels for k,v in ch.items() if k.endswith(s)]
    d={'rgb':g('Combined.R')[0],'a':g('Combined.A')[0],'n':np.stack([g('Normal.'+c)[0] for c in 'XYZ'],-1),'z':g('Depth.Z')[0] if g('Depth.Z') else g('Depth.V')[0],
       'id':(g('Object Index.X') or g('Object Index.V') or g('IndexOB.X'))[0],'mat':(g('Material Index.X') or g('Material Index.V') or g('IndexMA.X'))[0]}
    os.remove(path+'.exr')
    d['ppu']=ppu; d['cam']=np.array([(x0+x1)/2,(y0+y1)/2,Z.max()+20])
    if save: np.savez_compressed(path,**d)
    return d
