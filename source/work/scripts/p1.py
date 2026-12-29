from hprev import *
def load(f,parts=None):
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f); return [o for o in bpy.data.objects if o not in before and o.type=='MESH' and 'Ico' not in o.name]
bpy.ops.wm.read_factory_settings(use_empty=True); vs=[]; L=['women/Casual','women/Worker','women/Adventurer','women/Suit','women/Witch','women/Formal','men/Farmer','men/Casual','men/Casual2','men/Worker','men/Adventurer','men/Suit']
D='/root/dl/qs/public/glb/modular_'; k=0; cam=setup(6)
for f in L:
    os_=load(D+f+'.glb')
    for o in os_:
        mw=o.matrix_world.copy(); bm=bmesh.new(); bm.from_mesh(o.data); bm.transform(mw); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4); names=[m.name.split('.')[0] for m in o.data.materials]; cols=[tuple(m.node_tree.nodes['Principled BSDF'].inputs[0].default_value)[:3] for m in o.data.materials]
        for n,c in zip(names,cols):
            CS[n]='#%02x%02x%02x'%tuple(int(255*min(1,max(0,(x*12.92 if x<.0031 else 1.055*x**(1/2.4)-.055)))) for x in c)
        F=[[v.index for v in fc.verts] for fc in bm.faces]; bm.verts.ensure_lookup_table(); V=np.array([v.co for v in bm.verts]); mt=[names[fc.material_index] for fc in bm.faces]; print(f,o.name,len(V),len(F),names, 'nonman',sum(not e.is_manifold for e in bm.edges))
        h=obj(o.name,V,F,mt); h.location.x=k*20
        if 'Head' in o.name: print('   z',V[:,2].min().round(3),V[:,2].max().round(3))
    vs.append(((k*20,-.1,1.68),-25,8,.62)); k+=1
for ob in list(bpy.data.objects):
    if ob.type in('ARMATURE',) or 'Ico' in ob.name or (ob.type=='MESH' and not any(m.type=='SOLIDIFY' for m in ob.modifiers)): ob.hide_render=True
shoot(cam,vs,'/root/work/out/p1.png',(330,330),6)
