# запись героя: скелет, клипы, сетки; своё поверх rig.write_glb (нормали, 16-битный цвет)
import geo
from geo import *
import rig as RG, os, json, struct
def export(path,J,parts,cols,clips):
    from rig import Rig,write_glb
    from prev import srgb
    names=KEEP+['Tool.R']; par=dict(PAR); par['Tool.R']='Hand.R'; rest={k:np.array(v) for k,v in J.items()}; s=.222/.217; rest['Tool.R']=rest['Hand.R']+np.array((-.085,0,-.032))*s
    mp={b:b.replace('.','_') for b in names}; nn=[mp[b] for b in names]; R=Rig(nn,{mp[b]:(mp[p] if p else None) for b,p in par.items()},{mp[b]:rest[b] for b in names}); tails={}; rest=R.rest
    for b in nn:
        k=[c for c in nn if R.parent[c]==b and c!='Tool_R']; tails[b]=rest[k[0]] if k else rest[b]+(np.array((0,-.12,0)) if 'Foot' in b else np.array(((.08 if b.endswith('L') else -.08),0,0)) if 'Hand' in b else np.array((0,-.08,0)) if 'Tool' in b else np.array((0,0,.12)))
    tails['Hips']=rest['Abdomen']; tails['Chest']=rest['Neck']
    C={k:[({mp[b]:m for b,m in D.items()},{mp[b]:o for b,o in off.items()}) for D,off in f] for k,f in clips.items()}
    for p in parts.values(): p['W']=np.c_[np.array(p['W']),np.zeros(len(p['W']))] if np.array(p['W']).shape[1]==20 else p['W']
    used=dict.fromkeys(m for p in parts.values() for m in p['mat']); write_glb(path,R,tails,parts,C,30,{k:(srgb(cols.get(k,'#ff00ff')),.9) for k in used})
