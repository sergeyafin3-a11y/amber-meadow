import sys,bpy; sys.path.insert(0,'/root/work/scripts')
from human import *
for p,k in (('women/Casual','Body'),('men/Casual2','Body')):
    o,J=loadq(p,[k]); print(p); print({b:J[b].round(3).tolist() for b in KEEP if not b.endswith('.R')})
    V,F,M,W=o[k]; h=V[:,0]>J['Hand.L'][0]-.03; f=[g for g in F if all(h[i] for i in g)]; print('hand verts',h.sum(),'tris',sum(len(g)-2 for g in f),V[h].min(0).round(3),V[h].max(0).round(3), len(F), len(V))
    for z in np.arange(1.0,1.6,.05):
        s=(abs(V[:,2]-z)<.03)&(abs(V[:,0])<.2); 
        if s.any(): print(round(z,2),V[s].min(0).round(3)[:2],V[s].max(0).round(3)[:2])
