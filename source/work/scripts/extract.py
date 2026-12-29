# dump rest + per-frame world matrices of every bone (blender world metres, unscaled source) for all clips
import bpy,sys,numpy as np,pickle
f,out=sys.argv[1:3]
bpy.ops.wm.read_factory_settings(use_empty=True)
(bpy.ops.import_scene.gltf if f.lower().endswith('glb') else bpy.ops.import_scene.fbx)(filepath=f)
A=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; sc=bpy.context.scene
R={'names':[b.name for b in A.data.bones],'parent':[b.parent.name if b.parent else None for b in A.data.bones],
 'rest':np.array([np.array(A.matrix_world@b.matrix_local) for b in A.data.bones]),'tail':np.array([np.array(A.matrix_world@b.tail_local) for b in A.data.bones]),'clips':{},'fps':sc.render.fps}
only=sys.argv[3].split(',') if len(sys.argv)>3 else None
if not A.animation_data: A.animation_data_create()
for a in list(bpy.data.actions):
    n=a.name.split('|')[-1]
    if only and n not in only: continue
    for pb in A.pose.bones: pb.matrix_basis.identity()
    A.animation_data.action=a
    if a.slots: A.animation_data.action_slot=a.slots[0]
    s,e=[int(round(x)) for x in a.frame_range]; F=[]
    for fr in range(s,e+1):
        sc.frame_set(fr); mw=A.matrix_world
        F.append([np.array(mw@A.pose.bones[b].matrix) for b in R['names']])
    R['clips'][n]=np.array(F); print(n,len(F))
pickle.dump(R,open(out,'wb'))
