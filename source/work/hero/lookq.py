import sys; sys.path.insert(0,'/root/work/scripts')
from hprev import *
import mathutils
bpy.ops.wm.read_factory_settings(use_empty=True); cam=setup(4); vs=[]
L=sys.argv[2:]
for i,p in enumerate(L):
    pre=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath='/root/dl/qs/public/glb/modular_%s.glb'%p); new=[o for o in bpy.data.objects if o not in pre]
    arm=[o for o in new if o.type=='ARMATURE'][0]
    if arm.animation_data: arm.animation_data_clear()
    for b in arm.pose.bones: b.matrix_basis.identity()
    bpy.context.view_layer.update()
    s=''
    for o in new:
        if o.type=='MESH':
            if 'Ico' in o.name: o.hide_render=True; continue
            s+=' %s:%d%s'%(o.name,sum(len(f.vertices)-2 for f in o.data.polygons),[m.name.split('.')[0] for m in o.data.materials])
            for j,m in enumerate(o.data.materials):
                c=m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value; o.data.materials[j]=toon(m.name+'t',tuple(int(255*x**.45) for x in c[:3]) and '#%02x%02x%02x'%tuple(int(255*min(1,x**.45)) for x in c[:3]))
            outline(o,.004) if False else None
    print(p,s)
    arm.location.x+=i*20
    vs+=[((i*20,0,.95),-25,10,2.1),((i*20,0,.95),180,10,2.1)]
shoot(cam,vs,sys.argv[1],(300,300),6)
