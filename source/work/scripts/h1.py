import sys; sys.path.insert(0,'/root/work/scripts')
import bpy,bmesh,math
from prev import *
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/root/dl/qs/public/glb/animals_pack/Horse.glb')
o=bpy.data.objects['Horse']; mw=o.matrix_world.copy(); me=o.data
bm=bmesh.new(); bm.from_mesh(me); bm.transform(mathutils.Matrix.Scale(.457,4)@mw)
bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5)
names=[m.name for m in me.materials]
cam=setup()
def mk(bm,x,sub):
    b=bm.copy(); 
    if sub:
        bmesh.ops.join_triangles(b,faces=b.faces,angle_face_threshold=.9,angle_shape_threshold=1.2,cmp_materials=True)
        print('faces',len(b.faces),sum(len(f.verts)==4 for f in b.faces))
    m=bpy.data.meshes.new('h'); b.to_mesh(m); h=bpy.data.objects.new('h',m); bpy.context.scene.collection.objects.link(h); h.location.x=x
    cs={'Main':'#8a4a2a','Hair':'#2a3038','Main_Dark':'#5a3020','Muzzle':'#3a2a28','Hooves':'#8a7058','Main_Light':'#a86438','Eye_Black':'#080808','Eye_White':'#ffffff'}
    for n in names: m.materials.append(toon(n,cs[n]))
    if sub:
        s=h.modifiers.new('s','SUBSURF'); s.levels=s.render_levels=1
        for p in m.polygons:p.use_smooth=True
    outline(h); return h
for ob in list(bpy.data.objects):
    if ob.type!='CAMERA': bpy.data.objects.remove(ob)
a=mk(bm,0,False); b=mk(bm,20,True)
shoot(cam,[((x,-.2,1.05),90,5,2.9) for x in(0,20)]+[((x,-.2,1.05),-35,45,2.9) for x in(0,20)]+[((x,-1.35,1.85),y,5,.9) for x in(20,) for y in (90,35)]+[((20,-.2,1.05),0,5,2.6),((20,-.2,1.05),180,20,2.6)],'/root/work/out/h1.png',(480,420),4)
