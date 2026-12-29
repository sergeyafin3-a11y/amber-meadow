from hprev import *
import people, importlib
from people import *
CS.update(COL); import hprev; hprev._m['Skin']=None
def show(who,out,cols=5):
    CS.update(CHAR[who]);     parts,J,S=getattr(people,who)(); print({k:sum(len(f)-2 for f in p['F']) for k,p in parts.items()})
    bpy.ops.wm.read_factory_settings(use_empty=True); hprev._m.clear(); cam=setup(8); hprev._m['Skin']=toon('Skin',CS['Skin'],masks=[(0,'#e8896a',.75)])
    top=max(v[2] for p in parts.values() for v in p['V']); n=0
    for k,p in parts.items(): obj(k,p['V'],p['F'],p['mat'],p['C'])
    for k,p in parts.items():
        if k!='Hat': o=obj(k,p['V'],p['F'],p['mat'],p['C']); o.location.x=20
    hz=top-.16
    shoot(cam,[((0,-.1,top/2),-30,15,top*1.12),((0,0,top/2),150,30,top*1.12),((20,-.05,hz),-25,5,.5),((20,-.05,hz),0,5,.5),((0,-.05,hz),-30,40,.55),((20,0,hz),180,10,.55),((20,0,hz),90,5,.55),((0,-.05,hz),20,8,.55)],out,(480,480),4)
if __name__=='__main__': show(sys.argv[1],'/root/work/out/%s.png'%sys.argv[1])
