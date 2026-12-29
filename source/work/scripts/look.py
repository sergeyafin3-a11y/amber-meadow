import bpy,sys,math,mathutils
files=sys.argv[1].split(','); out=sys.argv[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
x=0
for f in files:
    before=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f)
    new=[o for o in bpy.data.objects if o not in before]
    arm=[o for o in new if o.type=='ARMATURE']
    print(f.split('/')[-1],'anims',[a.name for a in bpy.data.actions][:40])
    for o in new:
        if o.type=='MESH': print('  mesh',o.name,len(o.data.polygons),[m.name for m in o.data.materials if m],'uv',len(o.data.uv_layers),'dim',[round(d,2) for d in o.dimensions])
    for a in arm: print('  bones',len(a.data.bones),[b.name for b in a.data.bones])
    dg=bpy.context.evaluated_depsgraph_get()
    pts=[]
    for o in new:
        if o.type=='MESH' and 'Icosphere' not in o.name:
            e=o.evaluated_get(dg); pts+= [e.matrix_world@v.co for v in e.data.vertices]
    mn=[min(p[i] for p in pts) for i in range(3)]; mx=[max(p[i] for p in pts) for i in range(3)]
    print('  bbox',[round(v,2) for v in mn],[round(v,2) for v in mx])
    s=2/max(mx[i]-mn[i] for i in range(3))
    root=bpy.data.objects.new('r',None); bpy.context.scene.collection.objects.link(root)
    for o in new:
        if o.parent is None: o.parent=root
        if 'Icosphere' in o.name: o.hide_render=True
    root.scale=(s,)*3; root.rotation_euler=(0,0,math.radians(-50)); root.location=(x,0,-mn[2]*s); x+=2.3
n=len(files); sc=bpy.context.scene
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
cam.type='ORTHO'; cam.ortho_scale=2.35*n; cx=(n-1)*1.15
co.location=(cx,-10,5.5); co.rotation_euler=(math.radians(65),0,0)
l=bpy.data.lights.new('s','SUN'); l.energy=4; lo=bpy.data.objects.new('s',l); lo.rotation_euler=(math.radians(45),0,math.radians(40)); sc.collection.objects.link(lo)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.8,.85,.9,1); w.node_tree.nodes['Background'].inputs[1].default_value=.6
sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.render.resolution_x=min(1600,500*n); sc.render.resolution_y=int(sc.render.resolution_x/n*1.05)
sc.view_settings.view_transform='Standard'; sc.render.filepath=out; bpy.ops.render.render(write_still=True)
