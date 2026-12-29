from hbuild import *
parts,rig,C,info=pickle.load(open('/root/work/out/heroine.pkl','rb')); B=parts['Heroine']; B=dict(V=np.array(B['V']),W=np.array(B['W'])); ix=[i for i,v in enumerate(B['V']) if v[2]<.05 and v[0]>0]; B={k:v[ix] for k,v in B.items()}
for c in('walk','run'):
    F=[deform(B,rig,f) for f in C[c][:-1]]; n=len(F); z=np.array([f[:,2].min() for f in F]); o=[]
    for i in range(n):
        a,b=F[i],F[(i+1)%n]; k=np.argsort(a[:,2])[:8]; o.append(((b[k]-a[k])[:,1].mean()*30))
    print(c,'minz',z.round(2).tolist()); print('  v',np.round(o,1).tolist())
