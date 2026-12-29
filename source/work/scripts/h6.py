# contact sheet: h6.py out "clip:frac,clip:frac.." yaw pitch tack
from hbuild import *
parts,rig,C,info,ec=pickle.load(open('/root/work/out/h5.pkl','rb')); out=sys.argv[1]; L=[x.split(':') for x in sys.argv[2].split(',')]; yaw,pit=float(sys.argv[3]),float(sys.argv[4]); show=sys.argv[5].split(',') if len(sys.argv)>5 else []
bpy.ops.wm.read_factory_settings(use_empty=True); cam=setup(6); vs=[]
CS.update(Coat='#9a5230',Hoof='#9a8064',EyeBlack='#080808',EyeWhite='#ffffff')
import hprev; hprev._m['Coat']=toon('Coat','#9a5230',masks=[(0,'#3a2622',.9)])
for i,(c,f) in enumerate(L):
    fr=C[c][min(int(round(float(f)*(len(C[c])-1))),len(C[c])-1)]
    for k in ['Horse']+show:
        P=parts[k]; o=obj(k,deform(P,rig,fr),P['F'],P['mat'],P['C']); o.location.x=i*20
    t=(i*20,-.1,.95); vs.append((t,yaw,pit,2.7))
g=bpy.data.meshes.new('g'); 
shoot(cam,vs,out,(400,360),min(5,len(vs)) if len(vs)!=8 else 4)
