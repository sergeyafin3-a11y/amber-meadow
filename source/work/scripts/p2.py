from hprev import *
bpy.ops.wm.read_factory_settings(use_empty=True); vs=[]; D='/root/dl/qs/public/glb/modular_'; cam=setup(6); k=0
for f,ms in (('women/Casual',None),('women/Worker',None),('women/Adventurer',None),('women/Medieval',None),('women/Formal',None),('men/Farmer',None),('men/Casual2',None),('men/Worker',None)):
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=D+f+'.glb'); os_=[o for o in bpy.data.objects if o not in before and o.type=='MESH' and 'Ico' not in o.name]
    for o in os_:
        mw=o.matrix_world.copy(); bm=bmesh.new(); bm.from_mesh(o.data); bm.transform(mw); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4); names=[m.name.split('.')[0]+f for m in o.data.materials]; cols=[tuple(m.node_tree.nodes['Principled BSDF'].inputs[0].default_value)[:3] for m in o.data.materials]
        for n,c in zip(names,cols): CS[n]='#%02x%02x%02x'%tuple(int(255*min(1,max(0,(x*12.92 if x<.0031 else 1.055*x**(1/2.4)-.055)))) for x in c)
        F=[[v.index for v in fc.verts] for fc in bm.faces]; V=np.array([v.co for v in bm.verts]); mt=[names[fc.material_index] for fc in bm.faces]
        h=obj(o.name,V,F,mt); h.location.x=k*20
    vs.append(((k*20,-.1,.93),-30,20,1.95)); k+=1
for ob in list(bpy.data.objects):
    if 'Ico' in ob.name or (ob.type=='MESH' and not any(m.type=='SOLIDIFY' for m in ob.modifiers)): ob.hide_render=True
shoot(cam,vs,'/root/work/out/p2.png',(480,480),4)
