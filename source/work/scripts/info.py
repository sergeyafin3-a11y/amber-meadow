import bpy,sys
bpy.ops.wm.read_factory_settings(use_empty=True)
f=sys.argv[1]
(bpy.ops.import_scene.gltf if f.endswith('glb') else bpy.ops.import_scene.fbx)(filepath=f)
for o in bpy.data.objects:
    print(o.name,o.type,o.parent and o.parent.name,[round(x,3) for x in o.scale],[round(x,2) for x in o.rotation_euler],[round(x,2) for x in o.location])
    if o.type=='MESH': print('  ',len(o.data.vertices),len(o.data.polygons),[m.name for m in o.data.materials],[round(x,3) for x in o.dimensions],[g.name for g in o.vertex_groups][:5])
    if o.type=='ARMATURE':
        for b in o.data.bones: print('  ',b.name,b.parent and b.parent.name,[round(x,3) for x in o.matrix_world@b.head_local],[round(x,3) for x in o.matrix_world@b.tail_local])
for a in bpy.data.actions: print(a.name,[round(x,1) for x in a.frame_range], len(getattr(a,'layers',[])), [ (s.identifier) for s in a.slots][:2])
print(bpy.context.scene.render.fps)
