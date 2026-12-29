# duo.py out "hclip:rclip:f,..." yaw pitch who
from hprev import *
from rig import *
import hprev, pickle; from hbuild import deform; import people
hp=pickle.load(open('/root/work/out/h5.pkl','rb')); who=sys.argv[5]; pp=pickle.load(open('/root/work/out/%s.pkl'%who,'rb'))
CS.update(people.COL); CS.update(Coat='#9a5230',Hoof='#9a8064'); hh=dict(CS); 
bpy.ops.wm.read_factory_settings(use_empty=True); cam=setup(6); vs=[]; hprev._m['Skin']=toon('Skin',CS['Skin'],masks=[(0,'#e8896a',.75)]); hprev._m['Coat']=toon('Coat','#a5562f',masks=[(0,'#3a2622',.9)]); hprev._m['HHair']=toon('HHair','#2c333c')
yaw,pit=map(float,sys.argv[3:5]); sz=float(sys.argv[6]) if len(sys.argv)>6 else 2.9
for i,x in enumerate(sys.argv[2].split(',')):
    hc,rc,f=x.split(':'); f=float(f); A=hp[2][hc]; B=pp[2][rc]; fa=A[int(round(f*(len(A)-1)))]; fb=B[int(round(f*(len(B)-1)))]
    P,Q=hp[1].fk(*fa); M=Q['SaddlePoint']; o=P['SaddlePoint']; ride=rc.startswith('ride')
    if not ride: M=RZ(np.pi) if False else np.eye(3); 
    for k in('Horse','Blanket','Saddle','Bridle'): 
        p=hp[0][k]; ob=obj(k,deform(p,hp[1],fa),p['F'],['HHair' if m=='Hair' else m for m in p['mat']],p['C']); ob.location.x=20*i
    for k,p in pp[0].items():
        V=deform(dict(V=np.array(p['V']),W=np.array(p['W'])),pp[1],fb); 
        V=V@M.T+o if ride else V@np.array(((-1.,0,0),(0,-1,0),(0,0,1)))+np.array((float(sys.argv[7]) if len(sys.argv)>7 else 0.0,-1.95,0)); ob=obj(k,V,p['F'],p['mat'],p['C']); ob.location.x=20*i
    vs.append(((20*i,-.2 if ride else -.7,1.2 if ride else .95),yaw,pit,sz))
shoot(cam,vs,sys.argv[2-1],(480,480),4)
