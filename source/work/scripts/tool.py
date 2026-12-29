from hprev import *
from parts import *
import hprev,pickle; from hbuild import deform; import people; from rig import *
parts,rig,C,info=pickle.load(open('/root/work/out/heroine.pkl','rb')); CS.update(people.COL); CS['Wood']='#a87a48'; CS['Iron']='#8090a0'
bpy.ops.wm.read_factory_settings(use_empty=True); hprev._m.clear(); cam=setup(6); vs=[]
L=[('hoe',0),('hoe',.2),('hoe',.38),('hoe',.5),('hoe',.6),('hoe',.75),('water',0),('water',.25),('water',.75),('hoe',.38),('hoe',.6),('water',.25)]
for i,(c,f) in enumerate(L):
    fr=C[c][int(f*(len(C[c])-1))]; P,Q=rig.fk(*fr)
    for k,p in parts.items(): o=obj(k,deform(dict(V=np.array(p['V']),W=np.array(p['W'])),rig,fr),p['F'],p['mat'],p['C']); o.location.x=i*20
    h=P['Hand.R']+Q['Hand.R']@np.array((-.085,0,-.032))*.9; y=Q['Hand.R']@np.array((0,-1.,0)); dn=Q['Hand.R']@np.array((-1.,0,0)); T=part(); W=[np.zeros(1)]*9
    if c=='hoe': tube(T,[h-y*.25,h+y*.95],.014,'Wood',W[:2],n=6); tube(T,[h+y*.95,h+y*.93+dn*.16],[.02,.05],'Iron',W[:2],n=4)
    else: tube(T,[h-y*.08,h+y*.08],.012,'Iron',W[:2]); tube(T,[h+dn*.08,h+dn*.30],.10,'Iron',W[:2],n=10,side=[y,y]); tube(T,[h+dn*.22+y*.1,h+dn*.08+y*.36],[.02,.03],'Iron',W[:2])
    o=obj('t',T['V'],T['F'],T['mat']); o.location.x=i*20; vs.append(((i*20,-.25,.8),-65 if i<9 else -30,8 if i<9 else 40,2.0))
shoot(cam,vs,'/root/work/out/tool.png',(330,330),6)
