# painterly toon previews in Cycles
import bpy,math,mathutils,os
from PIL import Image
V=mathutils.Vector
SUN=V((-0.45,-0.55,0.75)).normalized()   # blender coords, char faces -Y
def srgb(h):
    if isinstance(h,str):
        h=h.lstrip('#'); h=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(c/12.92 if c<=0.04045 else ((c+0.055)/1.055)**2.4 for c in h)
def setup(samples=8):
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=samples; sc.cycles.use_denoising=False
    sc.cycles.max_bounces=1; sc.cycles.transparent_max_bounces=12; sc.view_settings.view_transform='Standard'
    sc.render.threads_mode='FIXED'; sc.render.threads=3
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
    w.node_tree.nodes['Background'].inputs[0].default_value=(*srgb('#d9b878'),1)
    c=bpy.data.cameras.new('cam'); o=bpy.data.objects.new('cam',c); sc.collection.objects.link(o); sc.camera=o
    return o
def toon(name,color,masks=None,noise=1.0,emis=0.0):
    """masks: list of (attribute channel 0..2, color, amount)"""
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear()
    N=nt.nodes.new; L=nt.links.new
    geo=N('ShaderNodeNewGeometry'); dot=N('ShaderNodeVectorMath'); dot.operation='DOT_PRODUCT'
    L(geo.outputs['Normal'],dot.inputs[0]); dot.inputs[1].default_value=SUN
    tc=N('ShaderNodeTexCoord'); no=N('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=7; no.inputs['Detail'].default_value=3
    L(tc.outputs['Object'],no.inputs['Vector'])
    a=N('ShaderNodeMath'); a.operation='MULTIPLY_ADD'; L(no.outputs['Fac'],a.inputs[0]); a.inputs[1].default_value=.35*noise; a.inputs[2].default_value=-.175*noise
    b=N('ShaderNodeMath'); b.operation='ADD'; L(a.outputs[0],b.inputs[0]); L(dot.outputs['Value'],b.inputs[1])
    r=N('ShaderNodeValToRGB'); L(b.outputs[0],r.inputs[0]); e=r.color_ramp.elements
    e[0].position=0.0; e[0].color=(.30,.30,.42,1); e[1].position=.22; e[1].color=(1.0,.94,.80,1)
    x=e.new(.75); x.color=(1.05,1,.88,1); x=e.new(.95); x.color=(1.35,1.25,1.05,1)
    col=N('ShaderNodeRGB'); col.outputs[0].default_value=(*srgb(color),1); src=col.outputs[0]
    if masks:
        at=N('ShaderNodeVertexColor'); at.layer_name='Color'; sp=N('ShaderNodeSeparateColor'); L(at.outputs[0],sp.inputs[0])
        for ch,c2,amt in masks:
            mx=N('ShaderNodeMix'); mx.data_type='RGBA'; mu=N('ShaderNodeMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=amt; L(sp.outputs[ch],mu.inputs[0])
            L(mu.outputs[0],mx.inputs['Factor']); L(src,mx.inputs[6]); mx.inputs[7].default_value=(*srgb(c2),1); src=mx.outputs[2]
    mul=N('ShaderNodeVectorMath'); mul.operation='MULTIPLY'; L(src,mul.inputs[0]); L(r.outputs[0],mul.inputs[1])
    em=N('ShaderNodeEmission'); L(mul.outputs[0],em.inputs[0]); out=N('ShaderNodeOutputMaterial'); L(em.outputs[0],out.inputs[0])
    return m
def outline_mat():
    m=bpy.data.materials.get('_outline')
    if m: return m
    m=bpy.data.materials.new('_outline'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); N=nt.nodes.new; L=nt.links.new
    g=N('ShaderNodeNewGeometry'); t=N('ShaderNodeBsdfTransparent'); e=N('ShaderNodeEmission'); e.inputs[0].default_value=(*srgb('#2a1a18'),1)
    mx=N('ShaderNodeMixShader'); L(g.outputs['Backfacing'],mx.inputs[0]); L(e.outputs[0],mx.inputs[1]); L(t.outputs[0],mx.inputs[2]); o=N('ShaderNodeOutputMaterial'); L(mx.outputs[0],o.inputs[0]); return m
def outline(o,th=0.006):
    n=len(o.data.materials); o.data.materials.append(outline_mat())
    s=o.modifiers.new('ol','SOLIDIFY'); s.thickness=-th; s.offset=-1; s.use_flip_normals=True; s.use_rim=False; s.material_offset=99
def shoot(cam,views,out,res=(420,360),cols=4):
    """views: list of (target,yaw,pitch,ortho[,frame,pre-callable]); yaw 0=front(looking at face), 90 = its left side"""
    sc=bpy.context.scene; ims=[]
    for i,v in enumerate(views):
        t,yaw,pit,sz=v[:4]
        if len(v)>4 and v[4] is not None:
            if callable(v[4]): v[4]()
            else: sc.frame_set(int(v[4]))
        y=math.radians(yaw);p=math.radians(pit); d=V((math.sin(y)*math.cos(p),-math.cos(y)*math.cos(p),math.sin(p)))
        cam.data.type='ORTHO'; cam.data.clip_end=17; cam.data.ortho_scale=sz; cam.location=V(t)+d*12; cam.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
        sc.render.resolution_x,sc.render.resolution_y=res; f='/tmp/_s%d_%d.png'%(os.getpid(),i); sc.render.filepath=f; bpy.ops.render.render(write_still=True); ims.append(Image.open(f).convert('RGB'))
    rows=(len(ims)+cols-1)//cols; S=Image.new('RGB',(res[0]*min(cols,len(ims)),res[1]*rows))
    for i,im in enumerate(ims): S.paste(im,(i%cols*res[0],i//cols*res[1]))
    S.save(out)
