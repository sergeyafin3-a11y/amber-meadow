# generic numpy FK + leg solver + blender/glTF writer
import numpy as np, math
def RX(a): c,s=np.cos(a),np.sin(a); return np.array(((1,0,0),(0,c,-s),(0,s,c)))
def RY(a): c,s=np.cos(a),np.sin(a); return np.array(((c,0,s),(0,1,0),(-s,0,c)))
def RZ(a): c,s=np.cos(a),np.sin(a); return np.array(((c,-s,0),(s,c,0),(0,0,1)))
def ortho(M): u,_,v=np.linalg.svd(M); R=u@v; return R if np.linalg.det(R)>0 else u@np.diag((1,1,-1))@v
def arc(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); c=np.dot(a,b); K=np.array(((0,-v[2],v[1]),(v[2],0,-v[0]),(-v[1],v[0],0))); return np.eye(3)+K+K@K/(1+c+1e-9)
def slerpM(A,B,t):
    R=A.T@B; a=math.acos(max(-1,min(1,(np.trace(R)-1)/2))); 
    if a<1e-6: return A
    w=np.array((R[2,1]-R[1,2],R[0,2]-R[2,0],R[1,0]-R[0,1]))/(2*math.sin(a)); w=w*a*t; th=np.linalg.norm(w); k=w/max(th,1e-12); K=np.array(((0,-k[2],k[1]),(k[2],0,-k[0]),(-k[1],k[0],0))); return A@(np.eye(3)+np.sin(th)*K+(1-np.cos(th))*K@K)
class Rig:
    def __init__(s,names,parent,rest): s.names=names; s.parent=parent; s.rest={b:np.array(rest[b],float) for b in names}
    def fk(s,D,off,upto=None):
        """D: world rotation delta per bone (missing -> parent's); off: world offsets"""
        P={};Q={}
        for b in s.names:
            p=s.parent[b]
            Q[b]=D[b] if b in D else (Q[p] if p else np.eye(3))
            P[b]=(P[p]+Q[p]@(s.rest[b]-s.rest[p]) if p else s.rest[b].copy())+(off.get(b,0) if off else 0)
        return P,Q
def solve_leg(rest3,H,T,kap,sign,lim=(-6,150)):
    """rest3: [a,b,(c)] rest vectors in yz; returns world rotation deltas, deficit"""
    L=np.linalg.norm(T-H); segs=[np.array(v,float) for v in rest3]
    def vec(th):
        t=np.radians(th)*sign
        if len(segs)==2: return segs[0]+RX(t)@segs[1]
        return segs[0]+RX(t)@segs[1]+RX(t*(1-kap))@segs[2]
    lo,hi=lim; dlo=np.linalg.norm(vec(lo))
    if L>=dlo: th=lo; de=L-dlo
    else:
        de=0
        for _ in range(30):
            m=(lo+hi)/2
            if np.linalg.norm(vec(m))>L: lo=m
            else: hi=m
        th=(lo+hi)/2
    v=vec(th); d=T-H; a=math.atan2(d[2],d[1])-math.atan2(v[2],v[1]); A=RX(a); R=arc(A@v,d)@A; t=np.radians(th)*sign
    out=[R,R@RX(t)]
    if len(segs)==3: out.append(R@RX(t*(1-kap)))
    return out,de
def write_glb(path,rig,tails,meshes,clips,fps,mats,anim_scale=1):
    """meshes: dict name->dict(V,F,mat,W(n x len(names)),C,blink(optional dict name->V)); clips: name->(list of (D,off)),loop"""
    import bpy,mathutils
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.fps=fps
    arm=bpy.data.armatures.new('Rig'); A=bpy.data.objects.new('Rig',arm); sc.collection.objects.link(A); bpy.context.view_layer.objects.active=A
    bpy.ops.object.mode_set(mode='EDIT')
    for b in rig.names:
        e=arm.edit_bones.new(b); h=rig.rest[b]; t=np.array(tails[b],float); 
        if np.linalg.norm(t-h)<.01: t=h+np.array((0,0,.05))
        e.head=h; e.tail=t; e.roll=0
        if rig.parent[b]: e.parent=arm.edit_bones[rig.parent[b]]
    bpy.ops.object.mode_set(mode='OBJECT')
    rest={b:np.array(arm.bones[b].matrix_local) for b in rig.names}
    for n,(col,rough) in mats.items():
        m=bpy.data.materials.new(n); m.use_nodes=True; p=m.node_tree.nodes['Principled BSDF']; p.inputs['Base Color'].default_value=(*col,1); p.inputs['Roughness'].default_value=rough; m.use_backface_culling=True
    for mn,P in meshes.items():
        V=np.asarray(P['V'],float); me=bpy.data.meshes.new(mn); me.from_pydata(V.tolist(),[],[list(map(int,f)) for f in P['F']]); o=bpy.data.objects.new(mn,me); sc.collection.objects.link(o)
        un=list(dict.fromkeys(P['mat']))
        for n in un: me.materials.append(bpy.data.materials[n])
        me.polygons.foreach_set('material_index',[un.index(k) for k in P['mat']]); me.polygons.foreach_set('use_smooth',[True]*len(P['F']))
        R=np.asarray(P.get('R',V)); li=np.zeros(len(me.loops),int); me.loops.foreach_get('vertex_index',li); q=R[li]
        for nm,uv in (('UVMap',np.c_[-q[:,1],1-q[:,2]]),('UV2',np.c_[q[:,0],np.ones(len(q))])):
            l=me.uv_layers.new(name=nm); l.data.foreach_set('uv',uv.astype(np.float32).ravel())
        if P.get('C') is not None and len(P['C']):
            c=me.color_attributes.new('Color','FLOAT_COLOR','POINT'); c.data.foreach_set('color',np.asarray(P['C'],np.float32).ravel()); me.color_attributes.active_color=c
        W=np.asarray(P['W'],float).copy(); 
        if (W>0).sum(1).max()>4:
            th=np.sort(W,1)[:,-4][:,None]; W=np.where(W>=th,W,0)
        W/=W.sum(1)[:,None]
        for j,b in enumerate(rig.names):
            ix=np.nonzero(W[:,j]>1e-3)[0]
            if len(ix):
                g=o.vertex_groups.new(name=b)
                for i in ix: g.add([int(i)],float(W[i,j]),'REPLACE')
        for kn,KV in (P.get('keys') or {}).items():
            if not me.shape_keys: o.shape_key_add(name='Basis')
            k=o.shape_key_add(name=kn); k.data.foreach_set('co',np.asarray(KV,np.float32).ravel()); k.value=0
        if P.get('N') is not None: me.normals_split_custom_set_from_vertices(np.asarray(P['N'],float).tolist())
        o.parent=A; md=o.modifiers.new('Armature','ARMATURE'); md.object=A
    A.animation_data_create()
    for b in A.pose.bones: b.rotation_mode='QUATERNION'
    for cn,frames in clips.items():
        ac=bpy.data.actions.new(cn); ac.use_fake_user=True; A.animation_data.action=ac; n=len(frames); BQ={b:[] for b in rig.names}; BL={b:[] for b in rig.names}
        for D,off in frames:
            P,Q=rig.fk(D,off); M={}
            for b in rig.names:
                X=np.eye(4); X[:3,:3]=Q[b]@rest[b][:3,:3]; X[:3,3]=P[b]; M[b]=X; p=rig.parent[b]
                loc=np.linalg.inv(rest[b])@X if not p else np.linalg.inv(np.linalg.inv(rest[p])@rest[b])@(np.linalg.inv(M[p])@X)
                q=mathutils.Matrix(loc[:3,:3].tolist()).to_quaternion(); 
                if BQ[b] and BQ[b][-1].dot(q)<0: q=-q
                BQ[b].append(q); BL[b].append(loc[:3,3])
        fr=np.arange(n,dtype=np.float32)
        def fc(path,i,vals):
            f=ac.fcurve_ensure_for_datablock(A,path,index=i); f.keyframe_points.add(n); f.keyframe_points.foreach_set('co',np.c_[fr,np.asarray(vals,np.float32)].ravel()); f.keyframe_points.foreach_set('interpolation',[1]*n); f.update()
        for b in rig.names:
            q=np.array([tuple(x) for x in BQ[b]]); l=np.array(BL[b])
            for i in range(4): fc('pose.bones["%s"].rotation_quaternion'%b,i,q[:,i])
            if np.abs(l).max()>2e-4:
                for i in range(3): fc('pose.bones["%s"].location'%b,i,l[:,i])
    A.animation_data.action=None
    for b in A.pose.bones: b.rotation_quaternion=(1,0,0,0); b.location=(0,0,0)
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',export_yup=True,export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_frame_step=1,export_optimize_animation_size=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_active_vertex_color_when_no_material=True,export_tangents=False,export_morph=True,export_morph_normal=False,export_materials='EXPORT',export_image_format='NONE',export_skins=True,export_def_bones=False,export_anim_slide_to_zero=True,export_reset_pose_bones=True)
