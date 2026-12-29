# p4.py who out "clip:f,..." yaw pitch  -> contact sheet; saves pickle
from hprev import *
import hprev, people, pickle
from people import *; from pclips import *; from hbuild import deform
CS.update(COL)
WANT=dict(heroine='idle walk run ride_idle ride_walk ride_trot ride_gallop pet feed water hoe plant pickup wave sit'.split(),maya='idle walk run wave ride_idle ride_walk ride_trot ride_gallop'.split())
def make(who):
    parts,J,S=getattr(people,who)(); rig=Rig(KEEP,PAR,J); rig.soft={'vera':-.06}.get(who,.10); C,info=build(rig,WANT.get(who,'idle walk wave sit'.split())); return parts,rig,C,info
if __name__=='__main__':
    who,out=sys.argv[1:3]
    if len(sys.argv)>6: parts,rig,C,info=pickle.load(open('/root/work/out/%s.pkl'%who,'rb'))
    else: parts,rig,C,info=make(who); pickle.dump((parts,rig,C,info),open('/root/work/out/%s.pkl'%who,'wb')); print(info)
    CS.update(CHAR[who]);     L=[x.split(':') for x in sys.argv[3].split(',')]; yaw,pit=map(float,sys.argv[4:6])
    bpy.ops.wm.read_factory_settings(use_empty=True); hprev._m.clear(); cam=setup(6); hprev._m['Skin']=toon('Skin',CS['Skin'],masks=[(0,'#e8896a',.75)]); vs=[]; top=max(v[2] for p in parts.values() for v in p['V'])
    for i,(c,f) in enumerate(L):
        fr=C[c][int(round(float(f)*(len(C[c])-1)))]
        for k,p in parts.items(): o=obj(k,deform(dict(V=np.array(p['V']),W=np.array(p['W'])),rig,fr),p['F'],p['mat'],p['C']); o.location.x=i*20
        vs.append(((i*20,-.1,top/2 if 'ride' not in c else .15),yaw,pit,top*1.25))
    shoot(cam,vs,out,(330,330),6)
