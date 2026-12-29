# clip check: tack vertices vs deformed body
from hbuild import *
parts,rig,C,info,ec=pickle.load(open('/root/work/out/h5.pkl','rb')); B=parts['Horse']; nb=[i for i,f in enumerate(B['F']) if B['mat'][i]!='Hair']; F=[B['F'][i] for i in nb]
used=sorted(set(sum((list(f) for f in F),[]))); n=max(used)+1
from mathutils.bvhtree import BVHTree
def sd(V,b,N,F2,pts):
    o=[]
    for p in pts:
        q,nn,i,d=b.find_nearest(tuple(p)); o.append(np.dot(p-np.array(q),np.array(nn)))
    return np.array(o)
rest=dict((k,None) for k in parts if k!='Horse')
def run(fr):
    V=deform(dict(V=B['V'][:n],W=B['W'][:n]),rig,fr); b=BVHTree.FromPolygons([tuple(v) for v in V],F); return {k:sd(V,b,None,F,deform(parts[k],rig,fr)) for k in rest}
r0=run(({},{}))
for c in('idle','walk','trot','gallop','eat','jump','nuzzle'):
    fr=C[c]; res={}
    for i in np.linspace(0,len(fr)-1,8).astype(int):
        r=run(fr[i]); 
        for k in r:
            ok=r0[k]>.003; bad=(r[k]<-.002)&ok; res[k]=(max(res.get(k,(0,0))[0],int(bad.sum())),round(min(res.get(k,(0,9))[1],float(r[k][ok].min())),3))
    print(c,res)
