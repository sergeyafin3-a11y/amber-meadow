import sys; sys.path.insert(0,'/root/work/scripts')
from hsculpt import *
from prev import *
V_,F,M,names,W,gn,E,ec,er=sculpt()
for ob in list(bpy.data.objects): bpy.data.objects.remove(ob)
cam=setup(); m=bpy.data.meshes.new('h'); m.from_pydata(V_.tolist(),[],F); h=bpy.data.objects.new('h',m); bpy.context.scene.collection.objects.link(h)
cs={'Main':'#9a5230','Hair':'#2a3038','Main_Dark':'#8a4a2c','Muzzle':'#4a3230','Hooves':'#9a8064','Main_Light':'#a05834','Eye_Black':'#080808','Eye_White':'#ffffff'}
for n in names: m.materials.append(toon(n,cs[n]))
for p,mi in zip(m.polygons,M): p.material_index=int(mi); p.use_smooth=True
outline(h)
shoot(cam,[((0,-.15,.95),-90,5,2.5),((0,-.15,.95),-40,45,2.7),((0,-.1,1),-145,30,2.6),((0,0,.95),0,5,2.4),((0,-1.2,1.75),-90,5,.8),((0,-1.2,1.75),-35,15,.8),((0,-.6,.35),-75,10,.95),((0,.7,.35),-75,10,.95)],'/root/work/out/h2.png',(480,460),4)
