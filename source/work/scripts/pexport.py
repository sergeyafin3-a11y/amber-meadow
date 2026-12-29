import sys; sys.path.insert(0,'/root/work/scripts')
from hprev import *
import people, pickle
from p4 import make
from people import *
from rig import *; from prev import srgb
def export(who,fn=None):
    parts,rig,C,info=make(who); s=np.linalg.norm(rig.rest['LowerArm.R']-rig.rest['UpperArm.R'])/.217
    h=rig.rest['Hand.R']; rig.names.append('Tool.R'); rig.parent['Tool.R']='Hand.R'; rig.rest['Tool.R']=h+np.array((-.085,0,-.032))*s
    mp={b:b.replace('.','_') for b in rig.names}
    names=[mp[b] for b in rig.names]; par={mp[b]:(mp[p] if p else None) for b,p in rig.parent.items()}; rest={mp[b]:v for b,v in rig.rest.items()}
    # foot speed while planted
    for c in('walk',):
        if c in C:
            v=[]; Z=[];Y=[]
            for D,off in C[c][:-1]:
                P,Q=rig.fk(D,off); f=rig.rest['Foot.L']; z=P['Foot.L']+Q['Foot.L']@np.array((0,-.09*s,-f[2])); Z.append(P['Foot.L'][2]+0*z[2]); Y.append(z[1])
            Z=np.array(Z);Y=np.array(Y); dv=(np.roll(Y,-1)-Y)*30; st=(Z<Z.min()+.035)&(dv>0); info[c]['speed']=round(float(np.median(dv[st])),2)
    C={k:[({mp[b]:m for b,m in D.items()},{mp[b]:o for b,o in off.items()}) for D,off in f] for k,f in C.items()}
    R=Rig(names,par,rest); tails={}
    for b in names:
        k=[c for c in names if par[c]==b and c!='Tool_R']; tails[b]=rest[k[0]] if k else rest[b]+(np.array((0,-.12,0)) if 'Foot' in b else np.array(((.08 if b.endswith('L') else -.08),0,0)) if 'Hand' in b else np.array((0,-.08,0)) if 'Tool' in b else np.array((0,0,.12)))
    tails['Hips']=rest['Abdomen']; tails['Chest']=rest['Neck']
    for p in parts.values(): p['W']=np.c_[np.array(p['W']),np.zeros(len(p['W']))]
    cl=dict(COL); cl.update(CHAR[who]); used=set(m for p in parts.values() for m in p['mat']); mats={k:(srgb(cl[k]),.9) for k in used}
    write_glb('/root/game/art/models/%s.glb'%who,R,tails,parts,C,30,mats); print(who,sum(len(f)-2 for p in parts.values() for f in p['F']),info); print('  mats',{k:cl[k] for k in used})
for w in sys.argv[1:]: export(w)
