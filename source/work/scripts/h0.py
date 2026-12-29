import bpy,sys,math,bmesh
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/root/dl/qs/public/glb/animals_pack/Horse.glb')
o=bpy.data.objects['Horse']; arm=bpy.data.objects['AnimalArmature']
bm=bmesh.new(); bm.from_mesh(o.data)
mw=o.matrix_world.copy(); print('mw',mw)
n0=len(bm.verts); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-6)
print(n0,len(bm.verts),len(bm.faces))
print('boundary',sum(e.is_boundary for e in bm.edges),'nonman',sum(not e.is_manifold for e in bm.edges))
# islands
seen=set();isl=[]
for v in bm.verts:
    if v in seen: continue
    st=[v];seen.add(v);c=[]
    while st:
        a=st.pop();c.append(a)
        for e in a.link_edges:
            b=e.other_vert(a)
            if b not in seen: seen.add(b);st.append(b)
    isl.append(c)
for c in isl:
    P=np.array([mw@v.co for v in c]); ms=set(o.data.materials[f.material_index].name for v in c for f in v.link_faces)
    print(len(c),P.min(0).round(2),P.max(0).round(2),ms)
from collections import Counter
print(Counter(len(f.verts) for f in bm.faces))
W=Counter()
for v in o.data.vertices:
    for g in v.groups:
        if g.weight>0.01: W[o.vertex_groups[g.group].name]+=1
print(W)
for m in o.data.materials: print(m.name,[round(x,3) for x in m.node_tree.nodes['Principled BSDF'].inputs[0].default_value])
