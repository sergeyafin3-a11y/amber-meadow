from hprev import *
from htack import *
V_,F,M,names,W,gn,E,ec,er=sculpt(); import pickle
R=pickle.load(open('/root/work/out/horse.pkl','rb')); joint={b:warp(R['rest'][i,:3,3])[0] for i,b in enumerate(R['names'])}
S=Surf(V_,F,W,normals(V_,F)); bi={b:i for i,b in enumerate(gn)}; nb=len(gn)
H,cr=hair(S,joint,bi,nb); T,_,_,stir,hit=tack(S,bi,nb,H); T['Bridle']=bridle(S,bi,nb,cr,FACE); T['FlowersMane']=flowers(H,S,cr,bi,nb)
tri=lambda P:sum(len(f)-2 for f in P['F']); print('hair',tri(H),{k:tri(p) for k,p in T.items()},'stirrup foot',stir,'seat',hit(-.09,0,.055))
CS['LeafGreen']='#6a8a3c'
for ob in list(bpy.data.objects): bpy.data.objects.remove(ob)
cam=setup(); obj('b',V_,F,[names[i] for i in M]); obj('h',H['V'],H['F'],H['mat'])
for k,p in T.items(): obj(k,p['V'],p['F'],p['mat'],p['C'])
v=list(VIEWS); v[3]=((0,-.1,1.3),-60,35,1.1); v[7]=((0,-.1,1.3),90,10,1.2)
shoot(cam,v,'/root/work/out/h4.png',(480,460),4)
