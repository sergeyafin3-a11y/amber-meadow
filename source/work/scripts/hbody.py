# build smoothed horse body -> numpy arrays (verts, faces, mats, weights) + rest joints
import bpy,bmesh,math,pickle
import numpy as np
S=.435
def zmap(z):  # shorten the legs a little
    k=.91; return np.where(z<.78,z*k,z-.78*(1-k))
def warp(P):
    P=np.array(P,float).reshape(-1,3).copy(); P*=S
    P[:,2]=zmap(P[:,2]); return P
def sm(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath='/root/dl/qs/public/glb/animals_pack/Horse.glb')
    o=bpy.data.objects['Horse']; mw=o.matrix_world.copy(); me=o.data; gn=[g.name for g in o.vertex_groups]
    names=[m.name for m in me.materials]
    bm=bmesh.new(); bm.from_mesh(me); bm.transform(mw); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-3)
    for v in bm.verts: v.co=warp(v.co)[0]
    H=names.index('Hair')
    # cut the tail off, close the hole
    tail=[f for f in bm.faces if f.material_index==H and f.calc_center_median().y>.55]
    rim=set(e for f in tail for e in f.edges if any(g not in set(tail) for g in e.link_faces))
    bmesh.ops.delete(bm,geom=tail,context='FACES')
    rim=[e for e in bm.edges if e.is_boundary]
    r=bmesh.ops.holes_fill(bm,edges=rim,sides=0)
    for f in r['faces']: f.material_index=names.index('Main')
    bmesh.ops.triangulate(bm,faces=r['faces'])
    # flatten old mane ridge: pull hair verts toward neighbours
    hv=set(v for f in bm.faces if f.material_index==H for v in f.verts)
    for it in range(3):
        new={}
        for v in hv:
            nb=[e.other_vert(v).co for e in v.link_edges]; new[v]=v.co.lerp(sum(nb,nb[0]*0)/len(nb),.5)
        for v,c in new.items(): v.co=c
    for f in bm.faces:
        if f.material_index==H: f.material_index=names.index('Main')
    bmesh.ops.join_triangles(bm,faces=bm.faces,angle_face_threshold=.9,angle_shape_threshold=1.2,cmp_materials=True)
    m=bpy.data.meshes.new('b'); bm.to_mesh(m); h=bpy.data.objects.new('b',m); bpy.context.scene.collection.objects.link(h)
    for g in gn: h.vertex_groups.new(name=g)
    s=h.modifiers.new('s','SUBSURF'); s.levels=s.render_levels=1; s.boundary_smooth='ALL'
    dg=bpy.context.evaluated_depsgraph_get(); e=h.evaluated_get(dg); m2=bpy.data.meshes.new_from_object(e,preserve_all_data_layers=True,depsgraph=dg)
    V=np.array([v.co for v in m2.vertices]); F=[list(p.vertices) for p in m2.polygons]; M=np.array([p.material_index for p in m2.polygons])
    W=np.zeros((len(V),len(gn)))
    for i,v in enumerate(m2.vertices):
        for g in v.groups: W[i,g.group]=g.weight
    E=np.array([e.vertices[:] for e in m2.edges])
    return V,F,M,names,W,gn,E
def nbavg(X,E,n):
    A=np.zeros_like(X); c=np.zeros(n); np.add.at(A,E[:,0],X[E[:,1]]); np.add.at(A,E[:,1],X[E[:,0]]); np.add.at(c,E[:,0],1); np.add.at(c,E[:,1],1)
    return A/c[:,None]
def normals(V,F):
    N=np.zeros_like(V)
    for f in F:
        f=list(f); p=V[f]; n=np.cross(p[2]-p[0],p[-1]-p[1]) if len(f)>3 else np.cross(p[1]-p[0],p[2]-p[0]); N[f]+=n
    return N/np.maximum(np.linalg.norm(N,axis=1),1e-9)[:,None]
if __name__=='__main__':
    V,F,M,names,W,gn,E=build(); print(len(V),len(F))
    for sx in(1,):
      for lab,sel in(('fore',(V[:,1]<0)),('hind',(V[:,1]>0.2))):
        for z in np.arange(.02,.9,.04):
            q=V[sel&(V[:,0]*sx>.02)&(abs(V[:,2]-z)<.022)]
            if len(q): print(lab,round(z,2),len(q),q.mean(0).round(3),'dx',np.ptp(q[:,0]).round(3),'dy',np.ptp(q[:,1]).round(3))
    for y in np.arange(-.7,.75,.1):
        q=V[abs(V[:,1]-y)<.03]; print('trunk y',round(y,2),'top',q[:,2].max().round(3),'bot',q[q[:,2]>.6][:,2].min().round(3),'w',np.ptp(q[q[:,2]>.7][:,0]).round(3))
    eye=np.unique(sum([f for f,m in zip(F,M) if names[m].startswith('Eye')],[])); q=V[eye]; q=q[q[:,0]>0]; print('eye',q.mean(0),np.ptp(q,0))
    print('bbox',V.min(0),V.max(0))
