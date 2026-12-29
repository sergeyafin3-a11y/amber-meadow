from hprev import *
from hhair import *
V_,F,M,names,W,gn,E,ec,er=sculpt(); import pickle
R=pickle.load(open('/root/work/out/horse.pkl','rb')); joint={b:warp(R['rest'][i,:3,3])[0] for i,b in enumerate(R['names'])}
print({k:v.round(3).tolist() for k,v in joint.items() if '.R' not in k})
S=Surf(V_,F,W,normals(V_,F)); bi={b:i for i,b in enumerate(gn)}
H,cr=hair(S,joint,bi,len(gn)); print('hair tris',sum(len(f)-2 for f in H['F'])); print(cr[::6].round(3))
for ob in list(bpy.data.objects): bpy.data.objects.remove(ob)
cam=setup(); obj('b',V_,F,[names[i] for i in M]); obj('h',H['V'],H['F'],H['mat'])
shoot(cam,VIEWS,'/root/work/out/h3.png',(480,460),4)
