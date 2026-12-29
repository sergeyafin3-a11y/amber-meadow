import sys; sys.path.insert(0,'/root/work/scripts')
from hsculpt import *
from prev import *
CS={'Main':'#9a5230','Hair':'#2c333c','Main_Dark':'#8a4a2c','Muzzle':'#4a3230','Hooves':'#9a8064','Main_Light':'#a05834','Eye_Black':'#080808','Eye_White':'#ffffff','SaddleLeather':'#8a4f28','SaddleTrim':'#5a3018','Blanket':'#b8452e','Leather':'#6a3c20','Petal':'#fff4e0','Leaf':'#e8b030','Metal':'#b0a890'}
_m={}
def mat(n):
    if n not in _m: _m[n]=toon(n,CS.get(n,'#cccccc'),masks=[(0,'#f0dcb0',1)] if n=='Blanket' else None)
    return _m[n]
def obj(name,V,F,mats,C=None,ol=True):
    m=bpy.data.meshes.new(name); m.from_pydata([tuple(v) for v in V],[],F); h=bpy.data.objects.new(name,m); bpy.context.scene.collection.objects.link(h)
    un=list(dict.fromkeys(mats)); 
    for n in un: m.materials.append(mat(n))
    for p,k in zip(m.polygons,mats): p.material_index=un.index(k); p.use_smooth=True
    if C is not None:
        a=m.color_attributes.new('Color','FLOAT_COLOR','POINT')
        for i,c in enumerate(C): a.data[i].color=c
    if ol: outline(h,.005)
    return h
VIEWS=[((0,-.15,.95),-90,5,2.6),((0,-.15,.95),-40,45,2.7),((0,-.1,1),-145,30,2.7),((0,-.15,.95),90,5,2.6),((0,-1.0,1.65),-90,5,1.1),((0,-1.1,1.7),-35,20,1.0),((0,-1.1,1.7),0,15,1.0),((0,.75,.95),-150,15,1.4)]
